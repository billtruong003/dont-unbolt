"""Extract raw mesh/texture/audio assets from a .unitypackage archive."""
import os
import sys
import tarfile
import tempfile
import shutil

ALLOWED_EXTS = {".fbx", ".obj", ".glb", ".png", ".tga", ".jpg", ".wav", ".ogg"}


def extract_package(pkg_path: str, out_dir: str) -> int:
    os.makedirs(out_dir, exist_ok=True)
    count = 0
    with tempfile.TemporaryDirectory() as tmp:
        with tarfile.open(pkg_path, "r:gz") as tf:
            tf.extractall(tmp)
        for entry in os.listdir(tmp):
            entry_dir = os.path.join(tmp, entry)
            pathname_file = os.path.join(entry_dir, "pathname")
            asset_file = os.path.join(entry_dir, "asset")
            if not (os.path.isfile(pathname_file) and os.path.isfile(asset_file)):
                continue
            with open(pathname_file, "r", encoding="utf-8", errors="ignore") as f:
                rel_path = f.read().splitlines()[0].strip().lstrip("/")
            ext = os.path.splitext(rel_path)[1].lower()
            if ext not in ALLOWED_EXTS:
                continue
            dest = os.path.join(out_dir, rel_path)
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            shutil.copy2(asset_file, dest)
            count += 1
    return count


if __name__ == "__main__":
    if len(sys.argv) < 3:
        print("Usage: extract_unitypackage.py <package.unitypackage> <out_dir>")
        sys.exit(1)
    n = extract_package(sys.argv[1], sys.argv[2])
    print(f"Extracted {n} assets to {sys.argv[2]}")
