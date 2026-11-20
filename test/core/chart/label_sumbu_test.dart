import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chart/label_sumbu.dart';

void main() {
  group('labelTanggalSumbu', () {
    final t = DateTime.utc(2026, 11, 17);

    test('pendek: "17 Nov"', () => expect(labelTanggalSumbu(t), '17 Nov'));

    test('dengan tahun: "Nov 26"', () {
      expect(labelTanggalSumbu(t, denganTahun: true), 'Nov 26');
    });

    test('tahun dua digit diberi nol di depan', () {
      expect(
        labelTanggalSumbu(DateTime.utc(2005, 3, 1), denganTahun: true),
        'Mar 05',
      );
    });
  });

  group('indeksLabelTanggal', () {
    test('berjarak sama dari 0 sampai jumlah - 1', () {
      expect(indeksLabelTanggal(101, 5), [0, 25, 50, 75, 100]);
    });

    test('jumlah kecil tidak menghasilkan duplikat', () {
      final r = indeksLabelTanggal(3, 6);
      expect(r.toSet().length, r.length);
      expect(r.first, 0);
      expect(r.last, 2);
    });

    test('kosong, satu bar, dan satu label', () {
      expect(indeksLabelTanggal(0, 5), isEmpty);
      expect(indeksLabelTanggal(5, 0), isEmpty);
      expect(indeksLabelTanggal(1, 5), [0]);
      expect(indeksLabelTanggal(50, 1), [0]);
    });
  });
}
