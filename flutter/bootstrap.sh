#!/usr/bin/env bash
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"
if [[ $# -ne 1 ]]; then echo 'Usage: bash bootstrap.sh /path/to/new/project' >&2; exit 2; fi
command -v flutter >/dev/null || { echo 'Flutter SDK required' >&2; exit 1; }
command -v python3 >/dev/null || { echo 'Python 3 required' >&2; exit 1; }
if [[ -e "$1" ]]; then echo 'Destination already exists; choose a new directory.' >&2; exit 1; fi
flutter create --no-pub --platforms=android --org ua.payalnik --project-name starlink_toolbox "$1"
cp "$src/pubspec.yaml" "$1/pubspec.yaml"
cp "$src/lib/"*.dart "$1/lib/"
cp "$src/test/"*.dart "$1/test/"
python3 "$src/android_branding/test_branding.py"
python3 "$src/android_branding/apply.py" "$1"
python3 "$src/android_build/test_lint_workaround.py"
python3 "$src/android_build/lint_workaround.py" "$1"
activity="$1/android/app/src/main/kotlin/ua/payalnik/starlink_toolbox/MainActivity.kt"
test -f "$activity"
cp "$src/android_export/MainActivity.kt" "$activity"
cd "$1"
flutter pub get
flutter analyze --no-fatal-infos
flutter test
