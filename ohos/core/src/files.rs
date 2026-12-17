//! Crash-safe file writes (V-10): the whole-file replace goes tmp in the same directory -> write -> fsync ->
//! rename over the target -> fsync the directory. A process killed at any point leaves either the old file or
//! the new one, never half of one; at worst a stray tmp file, which `cleanup` removes on the next start.
//! V-10 measured this on the HarmonyOS file system (emulator): 1000 kills, 0 damaged; plain truncate+write
//! damaged store.json 9 times.
//!
//! Open semantics follow tauri-plugin-fs 2.4.0 `write_file` (`create` default true, `createNew`, `append`;
//! the parent directory is not created).
use std::fs::{self, OpenOptions};
use std::io::{self, Write};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicU64, Ordering};

/// Marker in temp file names: ".<name>.ngtmp-<pid>-<n>". Listings hide these names.
pub const TMP_MARK: &str = ".ngtmp-";

static SEQ: AtomicU64 = AtomicU64::new(0);

#[derive(Clone, Copy, Debug)]
pub struct WriteOpts {
    pub append: bool,
    pub create: bool,
    pub create_new: bool,
}

impl Default for WriteOpts {
    fn default() -> Self {
        WriteOpts { append: false, create: true, create_new: false }
    }
}

fn open_err(path: &Path, e: io::Error) -> String {
    format!("failed to open file at path: {} with error: {e}", path.display())
}

fn write_err(path: &Path, e: io::Error) -> String {
    format!("failed to write bytes to file at path: {} with error: {e}", path.display())
}

pub fn is_tmp_name(name: &str) -> bool {
    name.starts_with('.') && name.contains(TMP_MARK)
}

fn tmp_path(path: &Path) -> io::Result<PathBuf> {
    let name = path
        .file_name()
        .ok_or_else(|| io::Error::new(io::ErrorKind::InvalidInput, "path has no file name"))?
        .to_string_lossy();
    let n = SEQ.fetch_add(1, Ordering::Relaxed);
    Ok(path.with_file_name(format!(".{name}{TMP_MARK}{}-{n}", std::process::id())))
}

/// Write `data` to `path`. Append mode cannot be atomic; it is write + fsync.
pub fn write(path: &Path, data: &[u8], o: WriteOpts) -> Result<(), String> {
    if o.append {
        let mut f = OpenOptions::new()
            .append(true)
            .create(o.create || o.create_new)
            .create_new(o.create_new)
            .open(path)
            .map_err(|e| open_err(path, e))?;
        f.write_all(data).map_err(|e| write_err(path, e))?;
        return f.sync_all().map_err(|e| write_err(path, e));
    }
    match fs::symlink_metadata(path) {
        Ok(_) if o.create_new => return Err(open_err(path, io::Error::from(io::ErrorKind::AlreadyExists))),
        Err(e) if e.kind() == io::ErrorKind::NotFound && !(o.create || o.create_new) => return Err(open_err(path, e)),
        _ => {}
    }
    atomic_replace(path, data).map_err(|e| write_err(path, e))
}

fn atomic_replace(path: &Path, data: &[u8]) -> io::Result<()> {
    let tmp = tmp_path(path)?;
    let r = (|| {
        let mut f = OpenOptions::new().write(true).create_new(true).open(&tmp)?;
        f.write_all(data)?;
        f.sync_all()?;
        drop(f);
        fs::rename(&tmp, path)?;
        sync_parent(path)
    })();
    if r.is_err() {
        let _ = fs::remove_file(&tmp);
    }
    r
}

/// Make the rename itself durable (POSIX: the directory entry lives in the directory). Windows cannot open a
/// directory this way; the host tests skip it there.
fn sync_parent(path: &Path) -> io::Result<()> {
    #[cfg(unix)]
    {
        if let Some(dir) = path.parent() {
            let dir = if dir.as_os_str().is_empty() { Path::new(".") } else { dir };
            fs::File::open(dir)?.sync_all()?;
        }
    }
    #[cfg(not(unix))]
    let _ = path;
    Ok(())
}

/// Delete stray temp files left by a killed process under `root` (recursive, symlinks not followed).
/// Returns how many were removed. Runs on the core worker before any write, so none of ours is in flight.
pub fn cleanup(root: &Path) -> usize {
    let mut removed = 0;
    let mut stack = vec![root.to_path_buf()];
    while let Some(dir) = stack.pop() {
        let Ok(rd) = fs::read_dir(&dir) else { continue };
        for e in rd.flatten() {
            let Ok(ft) = e.file_type() else { continue };
            if ft.is_dir() {
                stack.push(e.path());
            } else if ft.is_file() && is_tmp_name(&e.file_name().to_string_lossy()) && fs::remove_file(e.path()).is_ok() {
                removed += 1;
            }
        }
    }
    removed
}

#[cfg(test)]
mod tests {
    use super::*;

    fn dir(tag: &str) -> PathBuf {
        let d = std::env::temp_dir().join(format!("ngcore-files-{tag}-{}", std::process::id()));
        let _ = fs::remove_dir_all(&d);
        fs::create_dir_all(&d).unwrap();
        d
    }

    #[test]
    fn replace_append_and_flags() {
        let d = dir("flags");
        let p = d.join("note.md");
        write(&p, "第一版".as_bytes(), WriteOpts::default()).unwrap();
        write(&p, b"v2", WriteOpts::default()).unwrap();
        assert_eq!(fs::read(&p).unwrap(), b"v2");
        write(&p, b"+tail", WriteOpts { append: true, ..Default::default() }).unwrap();
        assert_eq!(fs::read(&p).unwrap(), b"v2+tail");
        let e = write(&p, b"x", WriteOpts { create_new: true, ..Default::default() }).unwrap_err();
        assert!(e.contains("failed to open file"), "{e}");
        let e = write(&d.join("missing.md"), b"x", WriteOpts { create: false, ..Default::default() }).unwrap_err();
        assert!(e.contains("failed to open file"), "{e}");
        // parent is not created (tauri-plugin-fs behaviour)
        assert!(write(&d.join("no-dir").join("a.md"), b"x", WriteOpts::default()).is_err());
        // no temp file left behind after success or failure
        let names: Vec<String> = fs::read_dir(&d).unwrap().flatten().map(|e| e.file_name().to_string_lossy().into_owned()).collect();
        assert_eq!(names, vec!["note.md".to_string()]);
    }

    #[test]
    fn cleanup_removes_only_our_temp_files() {
        let d = dir("cleanup");
        fs::create_dir_all(d.join("article").join("sub")).unwrap();
        fs::write(d.join(".store.json.ngtmp-1-0"), b"half").unwrap();
        fs::write(d.join("article").join("sub").join(".a.md.ngtmp-9-3"), b"half").unwrap();
        fs::write(d.join("article").join("keep.ngtmp-1-0.md"), b"user file").unwrap(); // not a dot-file
        fs::write(d.join("store.json"), b"{}").unwrap();
        assert_eq!(cleanup(&d), 2);
        assert!(d.join("article").join("keep.ngtmp-1-0.md").exists());
        assert!(d.join("store.json").exists());
        assert_eq!(cleanup(&d), 0);
    }
}
