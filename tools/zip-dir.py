"""Zip a directory with deflate level 9, "/"-separated entry names, files only.

Usage: python tools/zip-dir.py <src_dir> <out.zip> [--exclude .ext ...]
"""
import os
import sys
import zipfile


def main() -> None:
    src, out = sys.argv[1], sys.argv[2]
    exclude = tuple(a for a in sys.argv[3:] if a != "--exclude")
    count = raw = 0
    with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for base, _dirs, files in os.walk(src):
            for name in sorted(files):
                if exclude and name.endswith(exclude):
                    continue
                path = os.path.join(base, name)
                arc = os.path.relpath(path, src).replace(os.sep, "/")
                if arc.startswith("../") or "/../" in arc:
                    raise SystemExit(f"unsafe entry {arc}")
                z.write(path, arc)
                count += 1
                raw += os.path.getsize(path)
    print(f"zip: {count} files, {raw:,} B -> {os.path.getsize(out):,} B")


if __name__ == "__main__":
    main()
