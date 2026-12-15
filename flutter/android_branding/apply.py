"""Apply independent launcher and native splash branding to Android scaffold."""
import copy
import shutil
import sys
from pathlib import Path
import xml.etree.ElementTree as ET

ANDROID = "{http://schemas.android.com/apk/res/android}"
ET.register_namespace("android", ANDROID[1:-1])
COLOR = "#0B1422"


def write(tree, target):
    target.parent.mkdir(parents=True, exist_ok=True)
    tree.write(target, encoding="utf-8", xml_declaration=True)


def set_item(style, name, value):
    items = [item for item in style.findall("item") if item.get("name") == name]
    if items:
        item = items[0]
        for duplicate in items[1:]:
            style.remove(duplicate)
    else:
        item = ET.SubElement(style, "item", {"name": name})
    item.text = value


def apply(project):
    root = Path(project) / "android/app/src/main"
    manifest = root / "AndroidManifest.xml"
    tree = ET.parse(manifest)
    app = tree.getroot().find("application")
    if app is None:
        raise ValueError("Android application manifest element not found")
    app.set(ANDROID + "label", "STARLINK TOOLBOX")
    app.set(ANDROID + "icon", "@drawable/toolbox_icon")
    app.set(ANDROID + "allowBackup", "false")
    app.set(ANDROID + "fullBackupContent", "false")
    app.set(ANDROID + "usesCleartextTraffic", "false")
    app.set(ANDROID + "dataExtractionRules", "@xml/toolbox_data_rules")
    # Android 12+ uses separate cloud backup and device transfer rules.
    rules = ET.Element("data-extraction-rules")
    for section in ("cloud-backup", "device-transfer"):
        block = ET.SubElement(rules, section)
        for domain in ("root", "file", "database", "sharedpref", "external",
                       "device_root", "device_file", "device_database", "device_sharedpref"):
            ET.SubElement(block, "exclude", {"domain": domain, "path": "."})
    write(ET.ElementTree(rules), root / "res/xml/toolbox_data_rules.xml")
    res = root / "res"
    icon = res / "drawable/toolbox_icon.xml"
    icon.parent.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(Path(__file__).with_name("toolbox_icon.xml"), icon)
    ET.parse(icon)

    # The fallback drawable is used before Android 12 and where no platform
    # splash override applies. Preserve unrelated resources and NormalTheme.
    layer = ET.Element("layer-list")
    background = ET.Element("shape", {ANDROID + "shape": "rectangle"})
    ET.SubElement(background, "solid", {ANDROID + "color": COLOR})
    write(ET.ElementTree(background), res / "drawable/toolbox_splash_background.xml")
    ET.SubElement(layer, "item", {
        ANDROID + "drawable": "@drawable/toolbox_splash_background"
    })
    ET.SubElement(layer, "item", {
        ANDROID + "drawable": "@drawable/toolbox_icon",
        ANDROID + "gravity": "center",
        ANDROID + "width": "108dp",
        ANDROID + "height": "108dp",
    })
    for directory in ("drawable", "drawable-v21"):
        write(ET.ElementTree(layer), res / directory / "launch_background.xml")

    for ordinary, modern in (("values", "values-v31"), ("values-night", "values-night-v31")):
        original = res / ordinary / "styles.xml"
        if not original.exists():
            original = res / "values/styles.xml"
        style = ET.parse(original).getroot().find("style[@name='LaunchTheme']")
        if style is None:
            raise ValueError("Generated LaunchTheme not found")
        target = res / modern / "styles.xml"
        themes = ET.parse(target) if target.exists() else ET.ElementTree(ET.Element("resources"))
        existing = themes.getroot().find("style[@name='LaunchTheme']")
        if existing is None:
            existing = copy.deepcopy(style)
            themes.getroot().append(existing)
        set_item(existing, "android:windowSplashScreenBackground", COLOR)
        set_item(existing, "android:windowSplashScreenAnimatedIcon", "@drawable/toolbox_icon")
        set_item(existing, "android:windowSplashScreenAnimationDuration", "0")
        write(themes, target)

    write(tree, manifest)


if __name__ == "__main__":
    apply(sys.argv[1])
    print("Android launcher and native splash branding applied.")
