//! Exact (blake3) and perceptual (dHash Hamming distance) duplicate grouping.

use crate::hashing;

#[allow(dead_code)]
#[derive(Debug, Clone)]
pub struct DupScanItem {
    pub id: String,
    pub content_hash: String,
    pub phash: String,
    pub blur_score: f32,
    pub size_bytes: i64,
    pub is_video: bool,
}

#[derive(Debug, Clone)]
pub struct DupGroup {
    /// "exact" or "similar".
    pub kind: String,
    pub ids: Vec<String>,
    pub max_distance: i32,
}

struct UnionFind {
    parent: Vec<usize>,
}

impl UnionFind {
    fn new(n: usize) -> Self {
        Self {
            parent: (0..n).collect(),
        }
    }
    fn find(&mut self, mut x: usize) -> usize {
        while self.parent[x] != x {
            self.parent[x] = self.parent[self.parent[x]];
            x = self.parent[x];
        }
        x
    }
    fn union(&mut self, a: usize, b: usize) {
        let ra = self.find(a);
        let rb = self.find(b);
        if ra != rb {
            self.parent[rb] = ra;
        }
    }
}

/// Groups exact byte-identical files by content hash and similar photographs by
/// perceptual hash distance. Videos participate in exact matching only.
pub fn find_duplicate_groups(items: &[DupScanItem], similar_threshold: u32) -> Vec<DupGroup> {
    let mut groups: Vec<DupGroup> = Vec::new();
    let mut exact_members: Vec<bool> = vec![false; items.len()];

    // Exact duplicates by content hash.
    let mut by_hash: Vec<usize> = (0..items.len())
        .filter(|i| !items[*i].content_hash.is_empty())
        .collect();
    by_hash.sort_by(|a, b| items[*a].content_hash.cmp(&items[*b].content_hash));
    let mut start = 0usize;
    while start < by_hash.len() {
        let mut end = start + 1;
        while end < by_hash.len()
            && items[by_hash[end]].content_hash == items[by_hash[start]].content_hash
        {
            end += 1;
        }
        if end - start > 1 {
            let mut ids: Vec<String> = by_hash[start..end]
                .iter()
                .map(|i| items[*i].id.clone())
                .collect();
            ids.sort();
            for i in &by_hash[start..end] {
                exact_members[*i] = true;
            }
            groups.push(DupGroup {
                kind: "exact".to_owned(),
                ids,
                max_distance: 0,
            });
        }
        start = end;
    }

    // Similar images by perceptual hash distance.
    let candidates: Vec<(usize, u64)> = items
        .iter()
        .enumerate()
        .filter(|(i, item)| {
            !item.is_video && !exact_members[*i] && hashing::parse_phash(&item.phash).is_some()
        })
        .map(|(i, item)| (i, hashing::parse_phash(&item.phash).unwrap()))
        .collect();

    let mut sets = UnionFind::new(candidates.len());
    let mut max_distance = vec![0u32; candidates.len()];
    for a in 0..candidates.len() {
        for b in (a + 1)..candidates.len() {
            let distance = hashing::hamming(candidates[a].1, candidates[b].1);
            if distance <= similar_threshold {
                sets.union(a, b);
                if distance > max_distance[a] {
                    max_distance[a] = distance;
                }
            }
        }
    }

    // Track the worst pairwise distance per final component.
    let mut component_max: std::collections::HashMap<usize, (u32, Vec<String>)> =
        std::collections::HashMap::new();
    for a in 0..candidates.len() {
        let root = sets.find(a);
        let entry = component_max
            .entry(root)
            .or_insert_with(|| (0, Vec::new()));
        entry.0 = entry.0.max(max_distance[a]);
        entry.1.push(items[candidates[a].0].id.clone());
    }
    let mut similar: Vec<DupGroup> = component_max
        .into_values()
        .filter(|(_, ids)| ids.len() > 1)
        .map(|(distance, mut ids)| {
            ids.sort();
            DupGroup {
                kind: "similar".to_owned(),
                ids,
                max_distance: distance as i32,
            }
        })
        .collect();
    similar.sort_by_key(|a| std::cmp::Reverse(a.ids.len()));
    groups.extend(similar);
    groups
}

/// Returns the Hamming distance between two hex pHashes, or 64 when invalid.
#[cfg(test)]
pub fn phash_distance(a: &str, b: &str) -> u32 {
    match (hashing::parse_phash(a), hashing::parse_phash(b)) {
        (Some(x), Some(y)) => hashing::hamming(x, y),
        _ => 64,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn item(id: &str, hash: &str, phash: &str, video: bool) -> DupScanItem {
        DupScanItem {
            id: id.to_owned(),
            content_hash: hash.to_owned(),
            phash: phash.to_owned(),
            blur_score: 100.0,
            size_bytes: 1024,
            is_video: video,
        }
    }

    #[test]
    fn finds_exact_and_similar_groups() {
        let items = vec![
            item("a", "h1", "ffffffffffffffff", false),
            item("b", "h1", "ffffffffffffffff", false),
            item("c", "h2", "fffffffffffffff0", false),
            item("d", "h3", "fffffffffffffff1", false),
            item("e", "h4", "", true),
            item("f", "h4", "", true),
        ];
        let groups = find_duplicate_groups(&items, 8);
        let exact: Vec<&DupGroup> =
            groups.iter().filter(|g| g.kind == "exact").collect();
        assert_eq!(exact.len(), 2);
        let similar: Vec<&DupGroup> =
            groups.iter().filter(|g| g.kind == "similar").collect();
        assert_eq!(similar.len(), 1);
        assert_eq!(similar[0].ids, vec!["c".to_owned(), "d".to_owned()]);
        assert_eq!(similar[0].max_distance, 1);
    }

    #[test]
    fn distance_handles_invalid_input() {
        assert_eq!(phash_distance("ffffffffffffffff", "ffffffffffffffff"), 0);
        assert_eq!(phash_distance("bad", "ffffffffffffffff"), 64);
    }
}
