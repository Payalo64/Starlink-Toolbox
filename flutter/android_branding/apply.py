"""Apply independent application branding to generated Android scaffold."""
import shutil
import sys
from pathlib import Path
import xml.etree.ElementTree as ET

ANDROID = "{http://schemas.android.com/apk/res/android}"
ET.register_namespace("android", ANDROID[1:-1])
root = Path(sys.argv[1]) / "android/app/src/main"
manifest = root / "AndroidManifest.xml"
tree = ET.parse(manifest)
app = tree.getroot().find("application")
if app is None:
    raise SystemExit("Android application manifest element not found")
app.set(ANDROID + "label", "STARLINK TOOLBOX")
app.set(ANDROID + "icon", "@drawable/toolbox_icon")
target = root / "res/drawable/toolbox_icon.xml"
target.parent.mkdir(parents=True, exist_ok=True)
shutil.copyfile(Path(__file__).with_name("toolbox_icon.xml"), target)
tree.write(manifest, encoding="utf-8", xml_declaration=True)
ET.parse(target)
print("Android branding applied.")
