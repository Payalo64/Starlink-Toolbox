import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:starlink_toolbox/platform_storage.dart';

void main() {
  test('Linux uses absolute XDG data home', () {
    expect(desktopDataPath({'XDG_DATA_HOME':'/tmp/custom','HOME':'/home/test'},windows:false),
      '/tmp/custom/payalnik-tech/starlink-toolbox');
  });
  test('Linux ignores relative XDG and uses home', () {
    expect(desktopDataPath({'XDG_DATA_HOME':'relative','HOME':'/home/test'},windows:false),
      '/home/test/.local/share/payalnik-tech/starlink-toolbox');
  });
  test('Windows retains existing location', () {
    expect(desktopDataPath({'LOCALAPPDATA':r'C:\Users\Test\AppData\Local'},windows:true),
      r'C:\Users\Test\AppData\Local\PayalnikTech\StarlinkToolbox');
  });
  test('missing data directory is rejected', () {
    expect(()=>desktopDataPath({},windows:false),throwsA(isA<FileSystemException>()));
    expect(()=>desktopDataPath({},windows:true),throwsA(isA<FileSystemException>()));
  });
}
