import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Konfigurasi bersama semua uji: memuat fonta IBM Plex dari assets/fonts.
///
/// Tanpa ini uji widget memakai fonta "Ahem" (tiap huruf selebar 1 em), yang
/// jauh lebih lebar daripada fonta asli sehingga uji overflow tidak
/// mencerminkan tampilan sebenarnya.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _muatFonta('IBMPlexSans', const [
    'IBMPlexSans-Regular.ttf',
    'IBMPlexSans-Medium.ttf',
    'IBMPlexSans-SemiBold.ttf',
  ]);
  await _muatFonta('IBMPlexMono', const [
    'IBMPlexMono-Regular.ttf',
    'IBMPlexMono-Medium.ttf',
    'IBMPlexMono-SemiBold.ttf',
  ]);
  await testMain();
}

Future<void> _muatFonta(String keluarga, List<String> berkas) async {
  final pemuat = FontLoader(keluarga);
  for (final nama in berkas) {
    final bytes = await File('assets/fonts/$nama').readAsBytes();
    pemuat.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await pemuat.load();
}
