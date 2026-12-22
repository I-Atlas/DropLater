use std::collections::HashSet;
use std::path::PathBuf;

#[derive(Default)]
pub struct Shelf {
    files: Vec<PathBuf>,
    selection: HashSet<PathBuf>,
}

impl Shelf {
    pub fn append(&mut self, paths: impl IntoIterator<Item = PathBuf>) {
        for path in paths {
            if !self.files.contains(&path) {
                self.files.push(path);
            }
        }
    }

    pub fn select(&mut self, paths: impl IntoIterator<Item = PathBuf>) {
        self.selection = paths
            .into_iter()
            .filter(|p| self.files.contains(p))
            .collect();
    }

    /// Take an owned, ordered copy of the paths. Fail the entire request on a missing file.
    pub fn snapshot(&self) -> Result<Vec<PathBuf>, PathBuf> {
        self.files
            .iter()
            .filter(|p| self.selection.is_empty() || self.selection.contains(*p))
            .map(|p| {
                if p.is_file() && std::fs::File::open(p).is_ok() {
                    Ok(p.clone())
                } else {
                    Err(p.clone())
                }
            })
            .collect()
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::path::Path;

    fn paths(field: &str) -> Vec<PathBuf> {
        let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../specs/fixtures");
        field
            .split(',')
            .filter(|name| *name != "-")
            .map(|name| root.join(name))
            .collect()
    }

    #[test]
    fn contract() {
        let table = include_str!("../../../specs/fixtures/cases.tsv");
        assert!(table.lines().count() >= 7);
        for row in table.lines().skip(1) {
            let fields: Vec<_> = row.split('\t').collect();
            assert_eq!(fields.len(), 8, "{row}");
            let mut shelf = Shelf::default();
            shelf.append(paths(fields[1]));
            shelf.select(paths(fields[2]));
            let payload = shelf.snapshot();
            shelf.append(paths(fields[4]));
            if fields[5] != "-" {
                shelf.select(paths(fields[5]));
            }

            match fields[3] {
                "block-share" => assert!(payload.unwrap_err().ends_with("missing.txt")),
                "cancel-drag" | "cancel-share" | "fail-share" => {
                    assert_eq!(payload.unwrap(), paths(fields[6]), "{row}");
                }
                action => panic!("Unknown action {action}"),
            }
            assert_eq!(shelf.files, paths(fields[7]), "{row}");
            let selection = if fields[5] == "-" { fields[2] } else { fields[5] };
            assert_eq!(shelf.selection, paths(selection).into_iter().collect::<HashSet<_>>());
        }
    }

    #[test]
    fn same_name_distinct_contents() {
        let files = paths("north/sample.txt,south/sample.txt");
        assert_ne!(
            std::fs::read(&files[0]).unwrap(),
            std::fs::read(&files[1]).unwrap()
        );
    }
}
