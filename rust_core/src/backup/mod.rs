use crate::error::Result;
use std::fs;
use std::path::Path;

/// Compresses the SQLite database file into a Zstandard `.khataone` offline backup archive.
pub fn export_zstd_backup(db_path: &Path, out_path: &Path) -> Result<u64> {
    let raw = fs::read(db_path)?;
    let compressed = zstd::encode_all(raw.as_slice(), 6)?;
    fs::write(out_path, &compressed)?;
    Ok(compressed.len() as u64)
}

/// Restores a `.khataone` Zstandard backup archive into the target SQLite database path.
pub fn restore_zstd_backup(backup_path: &Path, target_db_path: &Path) -> Result<u64> {
    let compressed = fs::read(backup_path)?;
    let raw = zstd::decode_all(compressed.as_slice())?;
    if !raw.starts_with(b"SQLite format 3\0") {
        return Err(crate::error::KhataError::Validation(
            "Invalid backup archive: not a valid SQLite database".into(),
        ));
    }
    fs::write(target_db_path, &raw)?;
    Ok(raw.len() as u64)
}
