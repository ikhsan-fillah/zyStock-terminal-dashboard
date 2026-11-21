import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/utama/ringkasan_harga.dart';

PriceBar _bar(int hari, double? close) => PriceBar(
      ticker: 'BBCA',
      tradeDate: DateTime.utc(2026, 11, hari),
      close: close,
    );

void main() {
  test('bar kosong = null', () {
    expect(RingkasanHarga.dariBar('BBCA', const []), isNull);
  });

  test('perubahan dari dua bar terakhir', () {
    final r = RingkasanHarga.dariBar('BBCA', [_bar(16, 9000), _bar(17, 9090)])!;
    expect(r.tutup, 9090);
    expect(r.tutupSebelumnya, 9000);
    expect(r.perubahanPersen, closeTo(1, 1e-12));
    expect(r.perubahanTampil, 1.0);
  });

  test('satu bar saja: perubahan null (bukan 0)', () {
    final r = RingkasanHarga.dariBar('BBCA', [_bar(17, 9000)])!;
    expect(r.perubahanPersen, isNull);
    expect(r.perubahanTampil, isNull);
  });

  test('tutup kosong: perubahan null', () {
    final r = RingkasanHarga.dariBar('BBCA', [_bar(16, 9000), _bar(17, null)])!;
    expect(r.tutup, isNull);
    expect(r.perubahanTampil, isNull);
  });

  test('perubahan sangat kecil dibulatkan ke 0 sehingga arahnya nol', () {
    final r = RingkasanHarga.dariBar('BBCA', [_bar(16, 10000), _bar(17, 9999.9)])!;
    expect(r.perubahanPersen!, lessThan(0));
    expect(r.perubahanTampil == 0, isTrue);
  });
}
