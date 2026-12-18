//! Authenticated encryption for the private vault.
//!
//! - Small payloads (thumbnails) use single-shot AES-256-GCM with a random
//!   96-bit nonce.
//! - Media files use chunked AES-256-GCM (`EncryptorBE32`) so multi-gigabyte
//!   videos stream in bounded memory. The 32-byte key never touches disk here;
//!   it is generated in Rust, wrapped by the Android Keystore on the Dart side.
//! - PIN verification uses PBKDF2-HMAC-SHA256 with a per-vault random salt.

use std::fs::File;
use std::io::{BufReader, BufWriter, Read, Write};
use std::path::Path;

use aes_gcm::aead::generic_array::GenericArray;
use aes_gcm::aead::rand_core::RngCore;
use aes_gcm::aead::stream::{DecryptorBE32, EncryptorBE32};
use aes_gcm::aead::{Aead, KeyInit, OsRng};
use aes_gcm::{Aes256Gcm, Nonce};
use hmac::{Hmac, Mac};
use sha2::Sha256;
use zeroize::Zeroizing;

const MAGIC: &[u8; 8] = b"LUMAV1\0\0";
const CHUNK: usize = 64 * 1024;
const TAG: usize = 16;
const PREFIX: usize = 7;

type HmacSha256 = Hmac<Sha256>;

#[derive(Debug, Clone)]
pub struct StreamOutcome {
    pub plain_size: i64,
    pub plain_hash: String,
}

fn cipher(key: &[u8]) -> Result<Aes256Gcm, String> {
    if key.len() != 32 {
        return Err("Vault key must be 32 bytes".to_owned());
    }
    Aes256Gcm::new_from_slice(key).map_err(|_| "Invalid vault key".to_owned())
}

pub fn generate_key() -> Vec<u8> {
    let mut key = vec![0u8; 32];
    OsRng.fill_bytes(&mut key);
    key
}

pub fn random_bytes(len: usize) -> Vec<u8> {
    let mut out = vec![0u8; len];
    OsRng.fill_bytes(&mut out);
    out
}

pub fn to_hex(bytes: &[u8]) -> String {
    const HEX: &[u8; 16] = b"0123456789abcdef";
    let mut out = String::with_capacity(bytes.len() * 2);
    for byte in bytes {
        out.push(HEX[(byte >> 4) as usize] as char);
        out.push(HEX[(byte & 0x0f) as usize] as char);
    }
    out
}

pub fn from_hex(text: &str) -> Result<Vec<u8>, String> {
    if text.len() % 2 != 0 {
        return Err("Hex string has odd length".to_owned());
    }
    let bytes = text.as_bytes();
    let mut out = Vec::with_capacity(bytes.len() / 2);
    let nibble = |c: u8| -> Result<u8, String> {
        match c {
            b'0'..=b'9' => Ok(c - b'0'),
            b'a'..=b'f' => Ok(c - b'a' + 10),
            b'A'..=b'F' => Ok(c - b'A' + 10),
            _ => Err("Invalid hex character".to_owned()),
        }
    };
    let mut i = 0;
    while i < bytes.len() {
        out.push((nibble(bytes[i])? << 4) | nibble(bytes[i + 1])?);
        i += 2;
    }
    Ok(out)
}

/// Single-shot encryption: nonce (12 bytes) || ciphertext || tag.
pub fn encrypt_bytes(plain: &[u8], key: &[u8]) -> Result<Vec<u8>, String> {
    let key = Zeroizing::new(key.to_vec());
    let cipher = cipher(&key)?;
    let mut nonce = [0u8; 12];
    OsRng.fill_bytes(&mut nonce);
    let ciphertext = cipher
        .encrypt(Nonce::from_slice(&nonce), plain)
        .map_err(|_| "Encryption failed".to_owned())?;
    let mut out = Vec::with_capacity(12 + ciphertext.len());
    out.extend_from_slice(&nonce);
    out.extend_from_slice(&ciphertext);
    Ok(out)
}

pub fn decrypt_bytes(encrypted: &[u8], key: &[u8]) -> Result<Vec<u8>, String> {
    let key = Zeroizing::new(key.to_vec());
    if encrypted.len() < 12 + TAG {
        return Err("Encrypted payload is truncated".to_owned());
    }
    let cipher = cipher(&key)?;
    let (nonce, ciphertext) = encrypted.split_at(12);
    cipher
        .decrypt(Nonce::from_slice(nonce), ciphertext)
        .map_err(|_| "Decryption failed: wrong key or corrupted data".to_owned())
}

fn read_header(reader: &mut BufReader<File>) -> Result<([u8; PREFIX], u64), String> {
    let mut magic = [0u8; 8];
    reader
        .read_exact(&mut magic)
        .map_err(|_| "Encrypted file is truncated".to_owned())?;
    if &magic != MAGIC {
        return Err("Not a Luma vault file".to_owned());
    }
    let mut prefix = [0u8; PREFIX];
    reader
        .read_exact(&mut prefix)
        .map_err(|_| "Encrypted file is truncated".to_owned())?;
    let mut size_bytes = [0u8; 8];
    reader
        .read_exact(&mut size_bytes)
        .map_err(|_| "Encrypted file is truncated".to_owned())?;
    Ok((prefix, u64::from_le_bytes(size_bytes)))
}

fn write_header(
    writer: &mut BufWriter<File>,
    prefix: &[u8; PREFIX],
    plain_size: u64,
) -> Result<(), String> {
    writer
        .write_all(MAGIC)
        .and_then(|_| writer.write_all(prefix))
        .and_then(|_| writer.write_all(&plain_size.to_le_bytes()))
        .map_err(|e| format!("Could not write vault header: {e}"))
}

/// Streams `src` into an authenticated encrypted file at `dst`.
pub fn encrypt_file(src: &Path, dst: &Path, key: &[u8]) -> Result<StreamOutcome, String> {
    let key = Zeroizing::new(key.to_vec());
    let cipher = cipher(&key)?;
    let source = File::open(src).map_err(|e| format!("Could not open source: {e}"))?;
    let plain_size = source
        .metadata()
        .map_err(|e| format!("Could not stat source: {e}"))?
        .len();
    let mut reader = BufReader::with_capacity(CHUNK, source);
    let mut writer = BufWriter::new(
        File::create(dst).map_err(|e| format!("Could not create vault file: {e}"))?,
    );

    let mut prefix = [0u8; PREFIX];
    OsRng.fill_bytes(&mut prefix);
    write_header(&mut writer, &prefix, plain_size)?;

    let mut sealer = Some(EncryptorBE32::from_aead(cipher, GenericArray::from_slice(&prefix)));
    let mut hasher = blake3::Hasher::new();
    let mut remaining = plain_size;
    let mut buffer = vec![0u8; CHUNK];

    if remaining == 0 {
        let last = sealer
            .take()
            .expect("sealer available")
            .encrypt_last(&[][..])
            .map_err(|_| "Encryption failed".to_owned())?;
        writer
            .write_all(&(last.len() as u32).to_le_bytes())
            .and_then(|_| writer.write_all(&last))
            .map_err(|e| format!("Could not write vault file: {e}"))?;
    }

    while remaining > 0 {
        let take = remaining.min(CHUNK as u64) as usize;
        reader
            .read_exact(&mut buffer[..take])
            .map_err(|e| format!("Could not read source: {e}"))?;
        hasher.update(&buffer[..take]);
        remaining -= take as u64;
        let is_last = remaining == 0;
        let sealed = if is_last {
            sealer
                .take()
                .expect("sealer available")
                .encrypt_last(&buffer[..take])
        } else {
            sealer
                .as_mut()
                .expect("sealer available")
                .encrypt_next(&buffer[..take])
        }
        .map_err(|_| "Encryption failed".to_owned())?;
        writer
            .write_all(&(sealed.len() as u32).to_le_bytes())
            .and_then(|_| writer.write_all(&sealed))
            .map_err(|e| format!("Could not write vault file: {e}"))?;
    }

    writer
        .flush()
        .map_err(|e| format!("Could not flush vault file: {e}"))?;
    Ok(StreamOutcome {
        plain_size: plain_size as i64,
        plain_hash: hasher.finalize().to_hex().to_string(),
    })
}

fn decrypt_stream(
    src: &Path,
    mut sink: Option<&mut BufWriter<File>>,
    key: &[u8],
) -> Result<StreamOutcome, String> {
    let key = Zeroizing::new(key.to_vec());
    let cipher = cipher(&key)?;
    let source = File::open(src).map_err(|e| format!("Could not open vault file: {e}"))?;
    let mut reader = BufReader::with_capacity(CHUNK + TAG + 4, source);
    let (prefix, plain_size) = read_header(&mut reader)?;
    if plain_size > 1_u64 << 42 {
        return Err("Vault file header is implausible".to_owned());
    }
    let mut opener = Some(DecryptorBE32::from_aead(
        cipher,
        GenericArray::from_slice(&prefix),
    ));
    let mut hasher = blake3::Hasher::new();
    let mut remaining = plain_size;

    loop {
        let mut len_bytes = [0u8; 4];
        reader
            .read_exact(&mut len_bytes)
            .map_err(|_| "Vault file is truncated".to_owned())?;
        let len = u32::from_le_bytes(len_bytes) as usize;
        if len > CHUNK + TAG || len < TAG {
            return Err("Vault file is corrupted".to_owned());
        }
        let mut chunk = vec![0u8; len];
        reader
            .read_exact(&mut chunk)
            .map_err(|_| "Vault file is truncated".to_owned())?;
        let is_last = remaining <= CHUNK as u64;
        let plain = if is_last {
            opener
                .take()
                .expect("opener available")
                .decrypt_last(chunk.as_slice())
        } else {
            opener
                .as_mut()
                .expect("opener available")
                .decrypt_next(chunk.as_slice())
        }
        .map_err(|_| "Vault authentication failed: wrong key or tampered file".to_owned())?;
        if plain.len() as u64 > remaining {
            return Err("Vault file length mismatch".to_owned());
        }
        hasher.update(&plain);
        if let Some(writer) = sink.as_deref_mut() {
            writer
                .write_all(&plain)
                .map_err(|e| format!("Could not write output: {e}"))?;
        }
        remaining -= plain.len() as u64;
        if is_last {
            break;
        }
    }

    if remaining != 0 {
        return Err("Vault file is truncated".to_owned());
    }
    if let Some(writer) = sink.as_deref_mut() {
        writer
            .flush()
            .map_err(|e| format!("Could not flush output: {e}"))?;
    }
    Ok(StreamOutcome {
        plain_size: plain_size as i64,
        plain_hash: hasher.finalize().to_hex().to_string(),
    })
}

pub fn decrypt_file(src: &Path, dst: &Path, key: &[u8]) -> Result<StreamOutcome, String> {
    let mut writer = BufWriter::new(
        File::create(dst).map_err(|e| format!("Could not create output: {e}"))?,
    );
    decrypt_stream(src, Some(&mut writer), key)
}

/// Decrypts without writing, returning the plaintext blake3 hash so the caller
/// can prove an encrypted import matches the original file.
pub fn verify_file(src: &Path, key: &[u8]) -> Result<StreamOutcome, String> {
    decrypt_stream(src, None, key)
}

/// PBKDF2-HMAC-SHA256 (implemented over the audited `hmac` + `sha2` crates).
pub fn pbkdf2_sha256(password: &[u8], salt: &[u8], iterations: u32, out_len: usize) -> Result<Vec<u8>, String> {
    let iterations = iterations.max(1);
    let mut out = Vec::with_capacity(out_len);
    let mut block_index: u32 = 1;
    while out.len() < out_len {
        let mut mac = <HmacSha256 as Mac>::new_from_slice(password)
            .map_err(|_| "Invalid HMAC key".to_owned())?;
        mac.update(salt);
        mac.update(&block_index.to_be_bytes());
        let mut u = mac.finalize().into_bytes();
        let mut t = u;
        for _ in 1..iterations {
            let mut mac = <HmacSha256 as Mac>::new_from_slice(password)
                .map_err(|_| "Invalid HMAC key".to_owned())?;
            mac.update(&u);
            u = mac.finalize().into_bytes();
            for (a, b) in t.iter_mut().zip(u.iter()) {
                *a ^= *b;
            }
        }
        out.extend_from_slice(&t);
        block_index = block_index.wrapping_add(1);
    }
    out.truncate(out_len);
    Ok(out)
}

pub fn pin_hash(pin: &str, salt_hex: &str, iterations: u32) -> Result<String, String> {
    let salt = from_hex(salt_hex)?;
    let derived = pbkdf2_sha256(pin.as_bytes(), &salt, iterations.max(10_000), 32)?;
    Ok(to_hex(&derived))
}

pub fn random_salt_hex() -> String {
    to_hex(&random_bytes(16))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn single_shot_roundtrip_and_tamper_detection() {
        let key = generate_key();
        let message = b"luma vault secret payload";
        let encrypted = encrypt_bytes(message, &key).unwrap();
        assert_eq!(decrypt_bytes(&encrypted, &key).unwrap(), message);
        let mut tampered = encrypted.clone();
        let last = tampered.len() - 1;
        tampered[last] ^= 0x01;
        assert!(decrypt_bytes(&tampered, &key).is_err());
        let other = generate_key();
        assert!(decrypt_bytes(&encrypted, &other).is_err());
    }

    #[test]
    fn streamed_file_roundtrip_multichunk() {
        let dir = tempfile::tempdir().unwrap();
        let src = dir.path().join("input.bin");
        let enc = dir.path().join("vault.luma");
        let dst = dir.path().join("output.bin");
        let data: Vec<u8> = (0..(CHUNK * 3 + 1234)).map(|i| (i % 251) as u8).collect();
        std::fs::write(&src, &data).unwrap();
        let key = generate_key();

        let sealed = encrypt_file(&src, &enc, &key).unwrap();
        assert_eq!(sealed.plain_size as usize, data.len());
        let verified = verify_file(&enc, &key).unwrap();
        assert_eq!(verified.plain_hash, sealed.plain_hash);

        let opened = decrypt_file(&enc, &dst, &key).unwrap();
        assert_eq!(sealed.plain_size, opened.plain_size);
        assert_eq!(std::fs::read(&dst).unwrap(), data);
    }

    #[test]
    fn empty_and_exact_chunk_files() {
        let key = generate_key();
        let dir = tempfile::tempdir().unwrap();
        for size in [0usize, CHUNK, CHUNK * 2] {
            let src = dir.path().join(format!("in_{size}.bin"));
            let enc = dir.path().join(format!("enc_{size}.luma"));
            let dst = dir.path().join(format!("out_{size}.bin"));
            let data = vec![7u8; size];
            std::fs::write(&src, &data).unwrap();
            encrypt_file(&src, &enc, &key).unwrap();
            decrypt_file(&enc, &dst, &key).unwrap();
            assert_eq!(std::fs::read(&dst).unwrap(), data);
        }
    }

    #[test]
    fn pin_hash_is_deterministic_and_salted() {
        let salt = random_salt_hex();
        let salt2 = random_salt_hex();
        let a = pin_hash("123456", &salt, 20_000).unwrap();
        let b = pin_hash("123456", &salt, 20_000).unwrap();
        let c = pin_hash("123456", &salt2, 20_000).unwrap();
        assert_eq!(a, b);
        assert_ne!(a, c);
        assert_eq!(a.len(), 64);
    }
}
