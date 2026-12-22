import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/zoom_chart.dart';

void main() {
  group(
    'zoomRentang (kanvas: x0,85 masuk, x1,18 keluar, batas 15 sampai 140)',
    () {
      test('masuk menyempitkan, keluar melebarkan', () {
        expect(zoomRentang(90, masuk: true), 77); // 76,5 dibulatkan
        expect(zoomRentang(90, masuk: false), 106); // 106,2
      });
      test('berhenti di batas bawah 15', () {
        var r = 90;
        for (var i = 0; i < 40; i++) {
          r = zoomRentang(r, masuk: true);
        }
        expect(r, rentangMin);
        expect(zoomRentang(rentangMin, masuk: true), rentangMin);
      });
      test('berhenti di batas atas 140', () {
        var r = 90;
        for (var i = 0; i < 40; i++) {
          r = zoomRentang(r, masuk: false);
        }
        expect(r, rentangMaks);
        expect(zoomRentang(rentangMaks, masuk: false), rentangMaks);
      });
      test('zoom keluar dari batas bawah tetap bergerak', () {
        expect(zoomRentang(15, masuk: false), greaterThan(15));
      });
    },
  );

  group('chip dan rentang custom', () {
    test('empat chip', () => expect(chipRentang, [30, 60, 90, 120]));
    test('hasil zoom bukan preset', () {
      expect(adalahPreset(90), isTrue);
      expect(adalahPreset(zoomRentang(90, masuk: true)), isFalse);
    });
    test('klik chip kembali ke preset', () {
      // Klik chip = set langsung ke nilai chip; bukan preset -> preset.
      const dariZoom = 77;
      expect(adalahPreset(dariZoom), isFalse);
      expect(adalahPreset(chipRentang[2]), isTrue);
    });
  });

  group('candleTerlihat', () {
    test('lebar penuh: sama dengan rentang', () {
      expect(
        candleTerlihat(rentangPenuh: 90, lebarPlot: 900, lebarPlotPenuh: 900),
        90,
      );
    });
    test('watchlist terbuka (638 dari 900): 90 menjadi 64', () {
      expect(
        candleTerlihat(rentangPenuh: 90, lebarPlot: 638, lebarPlotPenuh: 900),
        64,
      ); // 63,8
    });
    test('dijepit 10 sampai 150', () {
      expect(
        candleTerlihat(rentangPenuh: 15, lebarPlot: 100, lebarPlotPenuh: 900),
        candleTerlihatMin,
      );
      expect(
        candleTerlihat(rentangPenuh: 140, lebarPlot: 1500, lebarPlotPenuh: 900),
        candleTerlihatMaks,
      );
    });
    test('lebar tidak valid: rentang apa adanya', () {
      expect(
        candleTerlihat(rentangPenuh: 90, lebarPlot: 500, lebarPlotPenuh: 0),
        90,
      );
    });
  });

  test('ukuran candle tetap saat plot menyempit; hari terlihat berkurang', () {
    final slot = lebarSlot(rentangPenuh: 90, lebarPlotPenuh: 900);
    expect(slot, 10);
    final terlihat = candleTerlihat(
      rentangPenuh: 90,
      lebarPlot: 638,
      lebarPlotPenuh: 900,
    );
    // Plot 638 px dengan slot 10 px memuat sekitar 64 hari.
    expect((638 / slot).round(), terlihat);
  });

  test('teks legenda', () {
    expect(teksHariTerlihat(64), '64 hari bursa terlihat');
  });
}
