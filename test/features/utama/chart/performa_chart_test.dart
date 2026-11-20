// Uji mikro waktu: BUKAN pengukuran frame time. Frame time asli (raster,
// compositing, GPU) hanya bisa diukur dengan `flutter run --profile` dan
// DevTools; langkahnya ada di docs/arsitektur.md bagian P8. Uji ini hanya
// menjaga agar CPU-side tidak memburuk jauh (batas sengaja longgar supaya
// tidak goyah di mesin lambat atau CI).
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Offset, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/rentang_chart.dart';
import 'package:zystock/core/data_contoh/bar_contoh.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';
import 'package:zystock/features/utama/chart/layer_crosshair.dart';
import 'package:zystock/features/utama/chart/painter_chart.dart';
import 'package:zystock/features/utama/chart/scene_chart.dart';

List<PriceBar> _bar1300() => [
      for (final b in buatBarContoh('BBCA', jumlah: 1300))
        PriceBar(
          ticker: 'BBCA',
          tradeDate: b.tanggal,
          open: b.open,
          high: b.high,
          low: b.low,
          close: b.close,
          volume: b.volume,
        ),
    ];

double _rataMs(void Function() kerja, {int ulang = 30}) {
  kerja(); // pemanasan
  final jam = Stopwatch()..start();
  for (var i = 0; i < ulang; i++) {
    kerja();
  }
  jam.stop();
  return jam.elapsedMicroseconds / ulang / 1000;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final bar = _bar1300();
  const ukuran = Size(756, 392);

  test('hitung semua indikator atas 1.300 bar: kurang dari 100 ms', () {
    final ms = _rataMs(() => DataChart.dari('BBCA', bar), ulang: 10);
    debugPrint('DataChart.dari(1300 bar): ${ms.toStringAsFixed(2)} ms');
    expect(ms, lessThan(100));
  });

  test('paint statis 1Y (250 bar, 5 area): kurang dari 100 ms per gambar', () {
    final data = DataChart.dari('BBCA', bar);
    final scene = SceneChart.buat(
      data: data,
      rentang: RentangChart.y1,
      konfig: const KonfigChart(),
      ukuran: ukuran,
    );
    final semua = [
      PainterHarga(scene),
      PainterVolume(scene),
      PainterRsi(scene),
      PainterMacd(scene),
      PainterSumbuTanggal(scene),
    ];
    void gambar() {
      final rekam = ui.PictureRecorder();
      final kanvas = ui.Canvas(rekam);
      for (final p in semua) {
        p.paint(kanvas, ukuran);
      }
      rekam.endRecording().dispose();
    }

    final ms = _rataMs(gambar);
    debugPrint('paint statis 1Y: ${ms.toStringAsFixed(2)} ms');
    expect(ms, lessThan(100));
  });

  test('paint crosshair dan tooltip saat hover: kurang dari 20 ms', () {
    final data = DataChart.dari('BBCA', bar);
    final scene = SceneChart.buat(
      data: data,
      rentang: RentangChart.y1,
      konfig: const KonfigChart(),
      ukuran: ukuran,
    );
    final indeks = ValueNotifier<int?>(120);
    final posisi = ValueNotifier<Offset?>(const Offset(300, 100));
    final painter = PainterCrosshair(
      scene: scene,
      indeks: indeks,
      posisi: posisi,
    );
    void gambar() {
      final rekam = ui.PictureRecorder();
      painter.paint(ui.Canvas(rekam), ukuran);
      rekam.endRecording().dispose();
    }

    final ms = _rataMs(gambar, ulang: 100);
    debugPrint('paint crosshair: ${ms.toStringAsFixed(3)} ms');
    expect(ms, lessThan(20));
    indeks.dispose();
    posisi.dispose();
  });

  test('ganti rentang hanya membuat scene baru (murah), bukan hitung ulang',
      () {
    final data = DataChart.dari('BBCA', bar);
    final ms = _rataMs(() {
      for (final r in RentangChart.values) {
        SceneChart.buat(
          data: data,
          rentang: r,
          konfig: const KonfigChart(),
          ukuran: ukuran,
        );
      }
    }, ulang: 50);
    debugPrint('4 scene (semua rentang): ${ms.toStringAsFixed(3)} ms');
    expect(ms, lessThan(20));
  });
}
