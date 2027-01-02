import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/grafik_net.dart';
import 'package:zystock/core/broker/sel_net.dart';
import 'package:zystock/data/models/broker_models.dart';

final GrafikNet _semua = (
  nilai: (d) => d.netSemuaLot,
  janggal: (d) => d.janggal,
);
final GrafikNet _asing = (
  nilai: (d) => d.netAsingLot,
  janggal: (d) => d.asingJanggal,
);

SelNet _sel(int tgl, {double? semua, double? asing, bool janggal = false}) => (
  tanggal: DateTime.utc(2026, 11, tgl),
  data: NetHarianBroker(
    tanggal: DateTime.utc(2026, 11, tgl),
    netSemuaLot: semua,
    netAsingLot: asing,
    janggal: janggal,
  ),
);

SelNet _bolong(int tgl) => (tanggal: DateTime.utc(2026, 11, tgl), data: null);

void main() {
  group('TB3: skala per baris', () {
    test('maksimum mutlak dari kedua grafik, dibulatkan ke atas', () {
      final sel = [
        _sel(16, semua: 100, asing: -9000),
        _sel(17, semua: -50, asing: 200),
      ];
      expect(skalaBarisNet(sel, [_semua, _asing]), 10000);
    });

    test('satu grafik kosong: skala grafik yang ada', () {
      final sel = [_sel(17, semua: 180)];
      expect(skalaBarisNet(sel, [_semua, _asing]), 200);
    });

    test('bolong dan janggal tidak ikut; tanpa nilai = 0', () {
      final sel = [
        _bolong(13),
        _sel(16, semua: 999999, janggal: true),
        _sel(17, semua: 3),
      ];
      expect(skalaBarisNet(sel, [_semua]), 5);
      expect(skalaBarisNet([_bolong(13)], [_semua, _asing]), 0);
      expect(skalaBarisNet([_sel(17, semua: 0)], [_semua]), 0);
    });

    test('bulatkanSkala: 1, 2, 2,5, 5, 10 kali pangkat sepuluh', () {
      expect(bulatkanSkala(1), 1);
      expect(bulatkanSkala(2.2), 2.5);
      expect(bulatkanSkala(26), 50);
      expect(bulatkanSkala(9700), 10000);
      expect(bulatkanSkala(0.3), closeTo(0.5, 1e-9));
      expect(bulatkanSkala(0), 0);
    });
  });

  test(
    'nilaiSelNet: bolong, janggal, dan kolom kosong = null; nol tetap 0',
    () {
      expect(nilaiSelNet(_bolong(13), _semua), isNull);
      expect(nilaiSelNet(_sel(16, semua: 5, janggal: true), _semua), isNull);
      expect(nilaiSelNet(_sel(17), _semua), isNull);
      expect(nilaiSelNet(_sel(17, semua: 0), _semua), 0);
    },
  );

  group('TB4: hari sorot', () {
    final sel = [_sel(13, semua: 1), _bolong(16), _sel(17, semua: 2)];

    test('bawaan hari terakhir, juga bila pilihan sudah tidak ada', () {
      expect(indeksSorot(sel, null), 2);
      expect(indeksSorot(sel, DateTime.utc(2026, 11, 16)), 1);
      expect(indeksSorot(sel, DateTime.utc(2026, 10, 1)), 2);
      expect(indeksSorot(const [], null), isNull);
    });

    test('panah menggeser satu hari dan berhenti di ujung', () {
      expect(geserSorot(sel, null, -1), DateTime.utc(2026, 11, 16));
      expect(geserSorot(sel, null, 1), DateTime.utc(2026, 11, 17));
      expect(
        geserSorot(sel, DateTime.utc(2026, 11, 13), -1),
        DateTime.utc(2026, 11, 13),
      );
      expect(geserSorot(const [], null, 1), isNull);
    });
  });
}
