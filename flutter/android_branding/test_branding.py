import tempfile
import unittest
from pathlib import Path
import xml.etree.ElementTree as ET
from apply import apply, ANDROID, COLOR


class BrandingTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.project = Path(self.temp.name)
        self.root = self.project / "android/app/src/main"
        self.root.mkdir(parents=True)
        (self.root / "AndroidManifest.xml").write_text(
            '<manifest xmlns:android="http://schemas.android.com/apk/res/android"><application android:label="old"><activity android:name=".MainActivity"/></application></manifest>',
            encoding="utf-8")
        self.res = self.root / "res"
        for directory in ("values", "values-night"):
            folder = self.res / directory
            folder.mkdir(parents=True)
            (folder / "styles.xml").write_text(
                '<resources><style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar"><item name="android:windowBackground">@drawable/launch_background</item></style><style name="NormalTheme"><item name="android:windowBackground">?android:colorBackground</item></style></resources>',
                encoding="utf-8")

    def test_launcher_and_activity(self):
        apply(self.project)
        app = ET.parse(self.root / "AndroidManifest.xml").getroot().find("application")
        self.assertEqual(app.get(ANDROID + "label"), "STARLINK TOOLBOX")
        self.assertEqual(app.get(ANDROID + "icon"), "@drawable/toolbox_icon")
        self.assertIsNotNone(app.find("activity"))
        self.assertEqual(ET.parse(self.res / "drawable/toolbox_icon.xml").getroot().tag, "vector")

    def test_privacy_flags_and_backup_exclusions(self):
        apply(self.project)
        app = ET.parse(self.root / "AndroidManifest.xml").getroot().find("application")
        for flag in ("allowBackup", "fullBackupContent", "usesCleartextTraffic"):
            self.assertEqual(app.get(ANDROID + flag), "false")
        self.assertEqual(app.get(ANDROID + "dataExtractionRules"), "@xml/toolbox_data_rules")
        rules = ET.parse(self.res / "xml/toolbox_data_rules.xml").getroot()
        for name in ("cloud-backup", "device-transfer"):
            excludes = rules.find(name).findall("exclude")
            self.assertEqual({e.get("domain") for e in excludes}, {
                "root", "file", "database", "sharedpref", "external",
                "device_root", "device_file", "device_database", "device_sharedpref"
            })
            self.assertTrue(all(e.get("path") == "." for e in excludes))

    def test_legacy_background(self):
        apply(self.project)
        for directory in ("drawable", "drawable-v21"):
            items = ET.parse(self.res / directory / "launch_background.xml").getroot().findall("item")
            self.assertEqual(items[0].get(ANDROID + "drawable"), "@drawable/toolbox_splash_background")
            self.assertEqual(items[1].get(ANDROID + "drawable"), "@drawable/toolbox_icon")

    def test_splash_background_is_drawable_resource(self):
        apply(self.project)
        shape = ET.parse(self.res / "drawable/toolbox_splash_background.xml").getroot()
        self.assertEqual(shape.tag, "shape")
        self.assertEqual(shape.get(ANDROID + "shape"), "rectangle")
        self.assertEqual(shape.find("solid").get(ANDROID + "color"), COLOR)
        for directory in ("drawable", "drawable-v21"):
            for item in ET.parse(self.res / directory / "launch_background.xml").getroot().findall("item"):
                self.assertTrue(item.get(ANDROID + "drawable").startswith("@drawable/"))

    def test_modern_day_night(self):
        apply(self.project)
        for directory in ("values-v31", "values-night-v31"):
            style = ET.parse(self.res / directory / "styles.xml").getroot().find("style[@name='LaunchTheme']")
            values = {item.get("name"): item.text for item in style.findall("item")}
            self.assertEqual(values["android:windowSplashScreenBackground"], COLOR)
            self.assertEqual(values["android:windowSplashScreenAnimatedIcon"], "@drawable/toolbox_icon")
            self.assertEqual(values["android:windowBackground"], "@drawable/launch_background")

    def test_idempotence_and_preserve_existing_theme(self):
        path = self.res / "values-v31/styles.xml"
        path.parent.mkdir()
        path.write_text('<resources><style name="NormalTheme" parent="@android:style/Theme.Material.Light.NoActionBar"/></resources>', encoding="utf-8")
        apply(self.project)
        first = path.read_bytes()
        apply(self.project)
        self.assertEqual(first, path.read_bytes())
        root = ET.parse(path).getroot()
        self.assertIsNotNone(root.find("style[@name='NormalTheme']"))
        self.assertEqual(len(root.findall("style[@name='LaunchTheme']")), 1)


if __name__ == "__main__":
    unittest.main()
