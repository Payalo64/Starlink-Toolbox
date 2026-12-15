import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/app_version.dart';

void main() {
  test('UI version matches pubspec', () {
    final match = RegExp(r'^version: (\d+\.\d+\.\d+)-', multiLine: true)
        .firstMatch(File('pubspec.yaml').readAsStringSync());
    expect(match?.group(1), appVersion);
  });
}
