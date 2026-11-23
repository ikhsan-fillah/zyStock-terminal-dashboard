import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/orbit/orbit_math.dart';
import 'package:zystock/features/orbit/orbit_gerak.dart';
import 'package:zystock/features/orbit/orbit_painter.dart';
import 'package:zystock/features/orbit/orbit_scene.dart';
import 'package:zystock/features/orbit/orbit_state.dart';

import 'orbit_data_uji.dart';

/// T11: anggaran waktu untuk 100 planet dan 100 benang. Yang diukur di sini
/// hanya biaya membangun scene dan MEREKAM perintah gambar (tanpa raster GPU);
/// raster dan blur di mesin sungguhan tetap perlu diukur di profile mode
/// (angka target frame time belum ditetapkan, TERBUKA).
void main() {
  const ukuran = Size(1440, 900);
  final data = dataOrbitUji();
  const state = OrbitViewState();

  test('membangun scene 100 planet: rata-rata di bawah 3 ms', () {
    const kamera = KameraOrbit();
    final sw = Stopwatch()..start();
    const n = 200;
    for (var i = 0; i < n; i++) {
      bangunScene(
        data: data,
        state: state,
        kamera: kamera,
        pisah: 0,
        ukuran: ukuran,
      );
    }
    sw.stop();
    final rata = sw.elapsedMicroseconds / n / 1000;
    // ignore: avoid_print
    print('bangunScene 100 planet: ${rata.toStringAsFixed(3)} ms');
    expect(rata, lessThan(3));
  });

  test('merekam gambar satu frame: rata-rata di bawah 25 ms', () {
    final gerak = OrbitGerak();
    final painter = OrbitPainter(data: data, state: state, gerak: gerak);
    final sw = Stopwatch()..start();
    const n = 60;
    for (var i = 0; i < n; i++) {
      gerak.langkah(1 / 60);
      final rec = ui.PictureRecorder();
      painter.paint(Canvas(rec), ukuran);
      rec.endRecording().dispose();
    }
    sw.stop();
    final rata = sw.elapsedMicroseconds / n / 1000;
    // ignore: avoid_print
    print('rekam frame 100 planet: ${rata.toStringAsFixed(3)} ms');
    // Sendirian sekitar 5 ms; batas longgar karena uji lain berjalan paralel
    // dan mengganggu pengukuran waktu.
    expect(rata, lessThan(25));
    gerak.dispose();
  });

  test('menyeret mematikan blur: perintah gambar tetap selesai', () {
    final gerak = OrbitGerak()..mulaiSeret();
    final painter = OrbitPainter(data: data, state: state, gerak: gerak);
    final rec = ui.PictureRecorder();
    painter.paint(Canvas(rec), ukuran);
    rec.endRecording().dispose();
    gerak.dispose();
  });
}
