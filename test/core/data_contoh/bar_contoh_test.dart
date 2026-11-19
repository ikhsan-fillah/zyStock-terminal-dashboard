import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/data_contoh/bar_contoh.dart';
import 'package:zystock/core/idx/tick_size.dart';

void main() {
  test('seedDariKode = FNV-1a (nilai acuan dihitung terpisah di Python)', () {
    expect(seedDariKode('BBCA'), 2126275913);
    expect(seedDariKode('TLKM'), 2135534461);
    expect(seedDariKode('^JKSE'), 217431846);
  });

  test('seed tidak peduli huruf besar kecil dan spasi', () {
    expect(seedDariKode(' bbca '), seedDariKode('BBCA'));
  });

  test('kode sama menghasilkan deret yang sama persis', () {
    final a = buatBarContoh('BBCA');
    final b = buatBarContoh('BBCA');
    expect(a.length, b.length);
    for (var i = 0; i < a.length; i++) {
      expect(a[i].tanggal, b[i].tanggal);
      expect(a[i].open, b[i].open);
      expect(a[i].high, b[i].high);
      expect(a[i].low, b[i].low);
      expect(a[i].close, b[i].close);
      expect(a[i].volume, b[i].volume);
    }
  });

  test('kode berbeda menghasilkan deret berbeda', () {
    final a = buatBarContoh('BBCA', jumlah: 200).map((e) => e.close).toList();
    final b = buatBarContoh('TLKM', jumlah: 200).map((e) => e.close).toList();
    expect(a, isNot(b));
  });

  test('1300 bar bawaan, berurutan naik, hanya hari kerja, akhir 17 Nov 2026',
      () {
    final bar = buatBarContoh('BBCA');
    expect(bar.length, 1300);
    expect(bar.last.tanggal, DateTime.utc(2026, 11, 17));
    for (var i = 0; i < bar.length; i++) {
      expect(bar[i].tanggal.weekday, lessThanOrEqualTo(DateTime.friday));
      if (i > 0) expect(bar[i].tanggal.isAfter(bar[i - 1].tanggal), isTrue);
    }
  });

  test('akhir pekan mundur ke Jumat', () {
    final bar = buatBarContoh('BBCA', jumlah: 3, akhir: DateTime.utc(2026, 11, 22));
    expect(bar.last.tanggal, DateTime.utc(2026, 11, 20));
    expect(bar.first.tanggal, DateTime.utc(2026, 11, 18));
  });

  for (final kode in ['BBCA', 'TLKM', 'GOTO', 'ASII', 'ZZZZ']) {
    test('$kode: semua harga kelipatan tick, OHLC konsisten, volume wajar', () {
      for (final b in buatBarContoh(kode)) {
        for (final h in [b.open, b.high, b.low, b.close]) {
          expect(kelipatanTick(h), isTrue, reason: '$kode ${b.tanggal}: $h');
          expect(h, greaterThanOrEqualTo(50));
        }
        expect(b.low, lessThanOrEqualTo(b.open));
        expect(b.low, lessThanOrEqualTo(b.close));
        expect(b.high, greaterThanOrEqualTo(b.open));
        expect(b.high, greaterThanOrEqualTo(b.close));
        expect(b.volume % 100, 0, reason: 'volume dalam lembar kelipatan 100');
        expect(b.volume, greaterThan(0));
      }
    });
  }

  test('indeks: 2 desimal, tanpa pembulatan tick', () {
    final bar = buatBarContoh('^JKSE', jumlah: 100);
    for (final b in bar) {
      for (final h in [b.open, b.high, b.low, b.close]) {
        expect((h * 100 - (h * 100).round()).abs(), lessThan(1e-6));
        expect(h, greaterThan(0));
      }
      expect(b.low, lessThanOrEqualTo(b.high));
    }
  });

  test('harga bergerak (bukan deret datar)', () {
    final closes = buatBarContoh('BBCA').map((e) => e.close).toSet();
    expect(closes.length, greaterThan(50));
  });
}
