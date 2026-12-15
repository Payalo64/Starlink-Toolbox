import tempfile
import unittest
from pathlib import Path
import xml.etree.ElementTree as ET
from generate import generate, NS

class GeneratorTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.bundle = self.root / "bundle"
        (self.bundle / "data/flutter_assets").mkdir(parents=True)
        for rel in ("starlink_toolbox.exe", "flutter_windows.dll", "data/flutter_assets/test.json"):
            (self.bundle / rel).write_bytes(b"fixture")
        self.output = self.root / "setup.wxs"

    def test_package_contains_files_and_shortcuts(self):
        generate(self.bundle, self.output, "0.13.0")
        tree = ET.parse(self.output)
        self.assertEqual(len(tree.findall(".//{"+NS+"}File")), 3)
        self.assertEqual(len(tree.findall(".//{"+NS+"}Shortcut")), 2)
        self.assertEqual(len(tree.findall(".//{"+NS+"}ComponentRef")), 5)
        self.assertEqual(tree.find(".//{"+NS+"}Package").get("Scope"), "perMachine")

    def test_component_identity_stable(self):
        generate(self.bundle, self.output, "0.13.0")
        def guids():
            return [c.get("Guid") for c in ET.parse(self.output).findall(".//{"+NS+"}Component")]
        original = guids()
        generate(self.bundle, self.output, "0.13.1")
        self.assertEqual(guids(), original)

    def test_incomplete_bundle_rejected(self):
        (self.bundle / "flutter_windows.dll").unlink()
        with self.assertRaises(ValueError):
            generate(self.bundle, self.output, "0.13.0")

    def test_reject_bad_version(self):
        with self.assertRaises(ValueError):
            generate(self.bundle, self.output, "0.13.0-alpha")

if __name__ == "__main__":
    unittest.main()
