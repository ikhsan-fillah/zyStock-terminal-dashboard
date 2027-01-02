import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/info_data_hilang.dart';

HariCakupan _h(int d, bool ada, [String? k]) =>
    (tanggal: DateTime.utc(2026, 11, d), ada: ada, kualitas: k);

void main() {
  test('keadaan sel: bolong, janggal, perlu cek, ada', () {
    expect(keadaanSel(_h(1, false)), KeadaanSel.bolong);
    expect(keadaanSel(_h(1, true, 'janggal')), KeadaanSel.janggal);
    expect(keadaanSel(_h(1, true, 'perlu_cek')), KeadaanSel.perluCek);
    expect(keadaanSel(_h(1, true, 'ok')), KeadaanSel.ada);
    expect(keadaanSel(_h(1, true)), KeadaanSel.ada);
  });

  test('stripTerbaru: urut naik dan dipotong ke n terbaru', () {
    final s = stripTerbaru([_h(5, true), _h(3, true), _h(4, true)], n: 2);
    expect([for (final h in s) h.tanggal.day], [4, 5]);
  });

  group('teksInfoDataHilang', () {
    test('dari streak: bolong, perlu cek, berturut-turut', () {
      final t = teksInfoDataHilang(
        [_h(3, true)],
        (
          bolongTerakhir: DateTime.utc(2026, 11, 4),
          hariBerturut: 9,
          jumlahPerluCek: 1,
        ),
      );
      expect(t, 'Bolong: 4 Nov · 1 perlu cek · berturut-turut 9 hari');
    });

    test('tanpa streak: dihitung dari strip; nol perlu cek tidak ditulis', () {
      final t = teksInfoDataHilang([
        _h(3, true),
        _h(4, false),
        _h(5, true, 'ok'),
      ], null);
      expect(t, 'Bolong: 4 Nov');
    });

    test('tidak ada hari bolong', () {
      expect(
        teksInfoDataHilang([_h(3, true, 'ok')], null),
        'Tidak ada hari bolong',
      );
    });

    test('tanpa data sama sekali: "-"', () {
      expect(teksInfoDataHilang(const [], null), '-');
    });

    test('streak dengan nilai null: bagiannya dibuang, bukan 0', () {
      final t = teksInfoDataHilang(const [], (
        bolongTerakhir: null,
        hariBerturut: null,
        jumlahPerluCek: null,
      ));
      expect(t, 'Tidak ada hari bolong');
    });
  });
}
