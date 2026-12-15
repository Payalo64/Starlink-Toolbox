"""Validate CI artifact manifests and assemble immutable-version release files."""
import hashlib
from pathlib import Path, PurePosixPath
import re
import shutil
import sys
import zipfile

def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()

def verify(root, manifest):
    entries = set()
    for line in manifest.read_text(encoding="utf-8-sig").splitlines():
        match = re.fullmatch(r"([a-fA-F0-9]{64})  (.+)", line)
        if not match:
            raise ValueError("Invalid checksum line")
        expected, rel = match.groups()
        name = PurePosixPath(rel)
        if name.is_absolute() or ".." in name.parts or "\\" in rel or ":" in rel:
            raise ValueError("Unsafe manifest path")
        path = root.joinpath(*name.parts)
        if path.is_symlink() or not path.is_file() or not path.resolve().is_relative_to(root.resolve()):
            raise ValueError("Missing or unsafe file: " + rel)
        if path in entries or digest(path) != expected.lower():
            raise ValueError("Duplicate or checksum mismatch: " + rel)
        entries.add(path)
    if not entries:
        raise ValueError("Empty manifest")
    return entries

def prepare(inputs, out, version, sha):
    if not re.fullmatch(r"\d+\.\d+\.\d+", version) or not re.fullmatch(r"[0-9a-f]{40}", sha):
        raise ValueError("Invalid version or commit")
    inputs, out = Path(inputs), Path(out)
    out.mkdir(parents=True, exist_ok=False)
    android, win, msi, linux = (inputs / name for name in ("android","windows","msi","linux"))
    for root in (android, win):
        if "Commit: " + sha not in (root / "BUILD-INFO.txt").read_text(encoding="utf-8-sig").splitlines():
            raise ValueError("Wrong build commit")
    apk = android / "app-debug.apk"
    installer = msi / f"STARLINK_TOOLBOX_{version}_x64.msi"
    archive = linux / f"STARLINK_TOOLBOX_{version}_linux_x64.tar.gz"
    if apk not in verify(android, android / "SHA256SUMS.txt"):
        raise ValueError("APK not listed")
    if installer not in verify(msi, msi / "SHA256SUMS.txt"):
        raise ValueError("MSI not listed")
    if archive not in verify(linux, linux / f"STARLINK_TOOLBOX_{version}_linux_x64.sha256"):
        raise ValueError("Linux archive not listed")
    optimized = inputs / "optimized"
    optimized_files = []
    if tuple(map(int, version.split("."))) >= (0, 17, 0):
        if "Commit: " + sha not in (optimized / "BUILD-INFO.txt").read_text(encoding="utf-8-sig").splitlines():
            raise ValueError("Wrong optimized APK build commit")
        expected = {optimized / f"app-{abi}-release.apk" for abi in ("arm64-v8a", "armeabi-v7a", "x86_64")}
        if verify(optimized, optimized / "SHA256SUMS.txt") != expected:
            raise ValueError("Incomplete or unexpected optimized APK manifest")
        if set(optimized.glob("*.apk")) != expected:
            raise ValueError("Unexpected APK in optimized bundle")
        optimized_files = sorted(expected)
        for apk_file in optimized_files:
            if not (optimized / (apk_file.name + ".permissions.txt")).is_file():
                raise ValueError("Missing APK permissions evidence")
    verified = verify(win, win / "SHA256SUMS.txt")
    actual = {p for p in win.rglob("*") if p.is_file() and p != win / "SHA256SUMS.txt"}
    if verified != actual or win / "starlink_toolbox.exe" not in verified or win / "flutter_windows.dll" not in verified:
        raise ValueError("Incomplete Windows manifest")
    shutil.copyfile(apk, out / f"STARLINK_TOOLBOX_{version}_android_debug.apk")
    for apk_file in optimized_files:
        abi = apk_file.name.removeprefix("app-").removesuffix("-release.apk")
        shutil.copyfile(apk_file, out / f"STARLINK_TOOLBOX_{version}_android_{abi}_test.apk")
    shutil.copyfile(installer, out / installer.name)
    shutil.copyfile(archive, out / archive.name)
    with zipfile.ZipFile(out / f"STARLINK_TOOLBOX_{version}_windows_x64.zip", "w", zipfile.ZIP_DEFLATED) as z:
        for p in sorted(verified | {win / "SHA256SUMS.txt"}):
            z.write(p, p.relative_to(win).as_posix())
    (out / "SHA256SUMS.txt").write_text("".join(f"{digest(p)}  {p.name}\n" for p in sorted(out.iterdir())), encoding="ascii")

if __name__ == "__main__":
    prepare(*sys.argv[1:])
