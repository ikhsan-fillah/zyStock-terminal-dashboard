import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/versi_build.dart';

void main() {
  test('versiFlutter cocok dengan Flutter yang menjalankan uji', () {
    final berkas = File('.dart_tool/version');
    expect(berkas.existsSync(), isTrue, reason: 'jalankan flutter pub get');
    expect(berkas.readAsStringSync().trim(), versiFlutter,
        reason: 'perbarui versiFlutter di lib/core/config/versi_build.dart');
  });
}
