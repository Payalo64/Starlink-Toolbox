#!/usr/bin/env bash
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"
if [[ $# -ne 1 || -e "$1" ]]; then
  echo 'Usage: bash bootstrap-linux.sh /path/to/new/project' >&2
  exit 2
fi
flutter create --no-pub --platforms=linux --org ua.payalnik --project-name starlink_toolbox "$1"
cp "$src/pubspec.yaml" "$1/pubspec.yaml"
cp "$src/lib/"*.dart "$1/lib/"
cp "$src/test/"*.dart "$1/test/"
# Retain the generated runner, changing only the visible title if present.
sed -i 's/"starlink_toolbox"/"STARLINK TOOLBOX"/g' "$1/linux/runner/my_application.cc"
cd "$1"
flutter pub get
flutter analyze --no-fatal-infos
flutter test
