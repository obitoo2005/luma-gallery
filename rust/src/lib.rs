//! Luma processing engine.
//!
//! Platform-independent Rust: image editing, EXIF, hashing, duplicate
//! detection and vault cryptography. The public surface exported through
//! flutter_rust_bridge lives in [`api::engine`].

pub mod api;

pub(crate) mod compression;
pub(crate) mod duplicates;
pub(crate) mod encryption;
pub(crate) mod hashing;
pub(crate) mod image_processing;
pub(crate) mod metadata;

mod frb_generated;
