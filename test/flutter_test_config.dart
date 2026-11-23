import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/orbit/orbit_view.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/router.dart';

/// Konfigurasi bersama semua uji: memuat fonta IBM Plex dari assets/fonts.
///
/// Tanpa ini uji widget memakai fonta "Ahem" (tiap huruf selebar 1 em), yang
/// jauh lebih lebar daripada fonta asli sehingga uji overflow tidak
/// mencerminkan tampilan sebenarnya.
///
/// Juga: Ticker kanvas Orbit dimatikan supaya uji yang melewati Orbit tidak
/// tertahan `pumpAndSettle` (uji Orbit menggerakkan kamera lewat
/// `OrbitGerak.langkah`), dan router memulai dari tab IHSG: uji lama memakai
/// shell lalu menekan tab tujuannya, dan Orbit 3D (lebar minimum 1280) tidak
/// dirancang untuk ukuran uji yang sempit. Uji yang menguji Orbit atau alur
/// awal mengembalikan `rutAwalUji = rutOrbit`.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  orbitTanpaTicker = true;
  rutAwalUji = rutIhsg;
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
