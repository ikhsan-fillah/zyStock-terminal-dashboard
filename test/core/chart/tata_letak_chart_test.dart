import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/tata_letak_chart.dart';

void main() {
  group('TataLetakChart', () {
    test('tinggi 464 (400 area + 3 jarak 14 + label 22) memberi 236, 40, 56, 68',
        () {
      final t = TataLetakChart.hitung(tinggi: 464);
      expect(t.harga.atas, 0);
      expect(t.harga.tinggi, closeTo(236, 1e-9));
      expect(t.volume!.tinggi, closeTo(40, 1e-9));
      expect(t.rsi!.tinggi, closeTo(56, 1e-9));
      expect(t.macd!.tinggi, closeTo(68, 1e-9));
      expect(t.labelTanggalAtas + TataLetakChart.tinggiLabelTanggal, 464);
    });

    test('area tersusun berurutan tanpa tumpang tindih', () {
      final t = TataLetakChart.hitung(tinggi: 400);
      final urut = [t.harga, t.volume!, t.rsi!, t.macd!];
      for (var i = 1; i < urut.length; i++) {
        expect(
          urut[i].atas - urut[i - 1].bawah,
          closeTo(TataLetakChart.jarakAntarArea, 1e-9),
        );
      }
      expect(t.macd!.bawah, closeTo(t.labelTanggalAtas, 1e-9));
    });

    test('area dimatikan tidak memakan tempat; sisanya dibagi ulang', () {
      final penuh = TataLetakChart.hitung(tinggi: 400);
      final tanpa = TataLetakChart.hitung(
        tinggi: 400,
        volume: false,
        rsi: false,
        macd: false,
      );
      expect(tanpa.volume, isNull);
      expect(tanpa.rsi, isNull);
      expect(tanpa.macd, isNull);
      expect(tanpa.harga.tinggi, greaterThan(penuh.harga.tinggi));
      expect(
        tanpa.harga.tinggi,
        closeTo(400 - TataLetakChart.tinggiLabelTanggal, 1e-9),
      );
    });

    test('hanya RSI mati: MACD tetap, total pas', () {
      final t = TataLetakChart.hitung(tinggi: 400, rsi: false);
      expect(t.rsi, isNull);
      expect(t.macd!.bawah, closeTo(t.labelTanggalAtas, 1e-9));
      expect(t.labelTanggalAtas + TataLetakChart.tinggiLabelTanggal,
          closeTo(400, 1e-9));
    });

    test('tinggi terlalu kecil: tidak ada tinggi negatif', () {
      final t = TataLetakChart.hitung(tinggi: 10);
      expect(t.harga.tinggi, greaterThanOrEqualTo(0));
      expect(t.volume!.tinggi, greaterThanOrEqualTo(0));
    });

    test('kesetaraan nilai', () {
      expect(
        TataLetakChart.hitung(tinggi: 400),
        TataLetakChart.hitung(tinggi: 400),
      );
      expect(
        TataLetakChart.hitung(tinggi: 400) ==
            TataLetakChart.hitung(tinggi: 400, rsi: false),
        isFalse,
      );
    });
  });
}
