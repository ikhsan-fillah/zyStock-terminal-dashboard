/// Versi alat yang dipakai membangun aplikasi, untuk layar placeholder.
library;

import 'dart:io' show Platform;

/// Versi Flutter saat aplikasi dibangun. Dicatat tangan karena Flutter tidak
/// menyediakannya saat runtime. Uji `test/core/config/versi_build_test.dart`
/// membandingkannya dengan `.dart_tool/version` sehingga tidak bisa basi diam-diam.
const String versiFlutter = '3.47.5';

/// Versi aplikasi (sama dengan `version` di pubspec.yaml, tanpa nomor build).
/// Uji `versi_build_test.dart` membandingkannya dengan pubspec.
const String versiAplikasi = '1.12.0';

/// Versi Dart yang menjalankan aplikasi (bagian angka dari `Platform.version`).
String get versiDart => Platform.version.split(' ').first;
