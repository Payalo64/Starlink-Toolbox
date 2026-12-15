import tempfile
import unittest
from pathlib import Path
from prepare import prepare, verify, digest

class ReleaseTests(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.inputs = self.root / "inputs"
        self.out = self.root / "out"
        self.version = "0.20.1"
        self.sha = "a" * 40
        for d in ("android", "windows", "msi", "linux", "optimized"):
            (self.inputs / d).mkdir(parents=True)
        for d in ("android", "windows", "optimized"):
            (self.inputs / d / "BUILD-INFO.txt").write_text("Commit: " + self.sha + "\n")
        self.apk = self.inputs / "android/app-debug.apk"
        self.apk.write_bytes(b"synthetic apk")
        self.msi = self.inputs / "msi/STARLINK_TOOLBOX_0.20.1_x64.msi"
        self.msi.write_bytes(b"synthetic msi")
        self.linux = self.inputs / "linux/STARLINK_TOOLBOX_0.20.1_linux_x64.tar.gz"
        self.linux.write_bytes(b"synthetic archive")
        self.win = self.inputs / "windows"
        (self.win / "data").mkdir()
        for name in ("starlink_toolbox.exe", "flutter_windows.dll", "data/app.bin"):
            (self.win / name).write_bytes(b"synthetic bundle")
        self.opt = self.inputs / "optimized"
        for abi in ("arm64-v8a", "armeabi-v7a", "x86_64"):
            p = self.opt / f"app-{abi}-release.apk"
            p.write_bytes(b"synthetic apk")
            (self.opt / (p.name + ".permissions.txt")).write_text("synthetic permission evidence\n")
        self.manifest(self.apk.parent, [self.apk])
        self.manifest(self.msi.parent, [self.msi])
        self.manifest(self.linux.parent, [self.linux], "STARLINK_TOOLBOX_0.20.1_linux_x64.sha256")
        self.manifest(self.win, [p for p in self.win.rglob("*") if p.is_file()])
        self.manifest(self.opt, sorted(self.opt.glob("*.apk")))

    def manifest(self, root, paths, filename="SHA256SUMS.txt"):
        (root / filename).write_text("".join(
            f"{digest(p)}  {p.relative_to(root).as_posix()}\n" for p in paths))

    def build(self):
        prepare(self.inputs, self.out, self.version, self.sha)

    def test_complete_bundle(self):
        self.build()
        self.assertEqual(len(verify(self.out, self.out / "SHA256SUMS.txt")), 7)

    def test_modified_apk_rejected(self):
        self.apk.write_bytes(b"changed")
        with self.assertRaises(ValueError):
            self.build()

    def test_wrong_commit_rejected(self):
        (self.opt / "BUILD-INFO.txt").write_text("Commit: " + "b"*40)
        with self.assertRaises(ValueError):
            self.build()

    def test_missing_abi_rejected(self):
        self.manifest(self.opt, [self.opt / "app-arm64-v8a-release.apk"])
        with self.assertRaises(ValueError):
            self.build()

    def test_missing_permissions_evidence_rejected(self):
        (self.opt / "app-arm64-v8a-release.apk.permissions.txt").unlink()
        with self.assertRaises(ValueError):
            self.build()

    def test_extra_windows_file_rejected(self):
        (self.win / "unexpected.dll").write_bytes(b"unexpected")
        with self.assertRaises(ValueError):
            self.build()

    def test_path_traversal_rejected(self):
        (self.apk.parent / "SHA256SUMS.txt").write_text("0"*64 + "  ../other\n")
        with self.assertRaises(ValueError):
            self.build()

    def test_duplicate_manifest_entry_rejected(self):
        self.manifest(self.apk.parent, [self.apk,self.apk])
        with self.assertRaises(ValueError):
            self.build()

if __name__ == "__main__":
    unittest.main()
