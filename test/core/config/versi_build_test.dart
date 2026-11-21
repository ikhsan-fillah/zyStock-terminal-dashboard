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

  test('versiAplikasi cocok dengan version di pubspec.yaml', () {
    final baris = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((b) => b.startsWith('version:'));
    final dariPubspec = baris.split(':')[1].trim().split('+').first;
    expect(dariPubspec, versiAplikasi,
        reason: 'perbarui versiAplikasi di lib/core/config/versi_build.dart');
  });
}
