import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/zoom_chart.dart';
import 'package:zystock/core/teknikal/tren_pasar.dart';

void main() {
  group('trenIhsg', () {
    test('NAIK: tutup di atas MA20 dan MA20 di atas MA50', () {
      expect(trenIhsg(tutup: 105, ma20: 100, ma50: 95), TrenIhsg.naik);
    });
    test('TURUN: kebalikannya', () {
      expect(trenIhsg(tutup: 90, ma20: 95, ma50: 100), TrenIhsg.turun);
    });
    test('CAMPURAN: selain itu, termasuk sama persis', () {
      expect(trenIhsg(tutup: 105, ma20: 100, ma50: 110), TrenIhsg.campuran);
      expect(trenIhsg(tutup: 100, ma20: 100, ma50: 95), TrenIhsg.campuran);
      expect(trenIhsg(tutup: 90, ma20: 100, ma50: 95), TrenIhsg.campuran);
    });
    test('data kurang: null, tidak ditebak', () {
      expect(trenIhsg(tutup: 100, ma20: null, ma50: 90), isNull);
    });
    test('label berkata dan bersimbol', () {
      expect(TrenIhsg.naik.label, 'NAIK');
      expect(TrenIhsg.turun.simbol, '▼');
    });
  });

  group('zonaStoch', () {
    test('batas 80 dan 20 tidak termasuk jenuh', () {
      expect(zonaStoch(80.1), ZonaStoch.jenuhBeli);
      expect(zonaStoch(80), ZonaStoch.netral);
      expect(zonaStoch(20), ZonaStoch.netral);
      expect(zonaStoch(19.9), ZonaStoch.jenuhJual);
      expect(zonaStoch(null), isNull);
    });
  });

  group('hitungArahSaham', () {
    test('naik, turun, tetap; null tidak dihitung dan bukan tetap', () {
      final h = hitungArahSaham([1.2, -0.5, 0.0, -0.004, null, 0.3]);
      expect(h.naik, 2);
      expect(h.turun, 1);
      expect(h.tetap, 2); // 0,0 dan -0,004 (tampil 0)
      expect(h.terisi, 5);
      expect(h.total, 6);
    });
    test('kosong', () {
      final h = hitungArahSaham(const []);
      expect((h.naik, h.turun, h.tetap, h.total), (0, 0, 0, 0));
    });
  });

  group('zoomIhsg', () {
    test('chip 1B 3B 6B 1T = 21 63 126 250 hari bursa', () {
      expect(zoomIhsg.chip, [21, 63, 126, 250]);
      expect([for (final c in zoomIhsg.chip) zoomIhsg.labelChip(c)],
          ['1B', '3B', '6B', '1T']);
    });
    test('batas 10 sampai 250', () {
      var r = 63;
      for (var i = 0; i < 30; i++) {
        r = zoomIhsg.zoom(r, masuk: true);
      }
      expect(r, 10);
      for (var i = 0; i < 40; i++) {
        r = zoomIhsg.zoom(r, masuk: false);
      }
      expect(r, 250);
    });
    test('candle terlihat sampai 250 pada lebar penuh', () {
      expect(
        candleTerlihat(
          rentangPenuh: 250,
          lebarPlot: 800,
          lebarPlotPenuh: 800,
          pengaturan: zoomIhsg,
        ),
        250,
      );
    });
    test('preset: zoom keluar dari preset menjadi custom', () {
      expect(zoomIhsg.adalahPreset(63), isTrue);
      expect(zoomIhsg.adalahPreset(zoomIhsg.zoom(63, masuk: true)), isFalse);
    });
  });
}
