import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/data_contoh/bar_contoh.dart';
import 'package:zystock/core/teknikal/ringkasan_teknikal.dart';
import 'package:zystock/ui/komponen/zy_change_text.dart';
import 'package:zystock/ui/tema/zy_colors.dart';
import 'package:zystock/features/utama/teknikal/format_teknikal.dart';

RingkasanTeknikal _dari(String kode, int n) {
  final bar = buatBarContoh(kode, jumlah: n);
  return hitungTeknikal(
    tutup: [for (final b in bar) b.close],
    tinggi: [for (final b in bar) b.high],
    rendah: [for (final b in bar) b.low],
    volume: [for (final b in bar) b.volume],
  );
}

RingkasanTeknikal _deret(List<double> tutup, {List<int?>? volume}) =>
    hitungTeknikal(
      tutup: tutup,
      tinggi: [for (final t in tutup) t + 1],
      rendah: [for (final t in tutup) t - 1],
      volume: volume ?? [for (final _ in tutup) 1000],
    );

void main() {
  group('deret 10 bar: semuanya "-" netral dengan keterangan butuh bar', () {
    final r = _dari('BBCA', 10);
    final semua = <String, SelTeknikal>{
      'Tutup vs MA20': selTutupVsMa20(r),
      'MA20 vs MA50': selMa20VsMa50(r),
      'RSI 14': selRsi(r),
      'MACD': selMacd(r),
      'ATR 14': selAtr('BBCA', r),
      'Volume': selVolume(r),
      'Support/Resist': selSupportResist('BBCA', r),
    };
    semua.forEach((nama, sel) {
      test(nama, () {
        expect(sel.teks, '-');
        expect(sel.kosong, isTrue);
        expect(sel.arah, ZyArah.kosong);
        expect(sel.warna, ZyColors.dim, reason: 'warna netral');
        expect(sel.kata, startsWith('butuh '));
      });
    });

    test('RSI "-" dan MA50 "-" (kebutuhan bar disebut)', () {
      expect(selRsi(r).kata, 'butuh 15 bar');
      expect(selMa20VsMa50(r).kata, 'butuh 50 bar');
    });

    test('tanpa ringkasan sama sekali (null) juga "-"', () {
      expect(selRsi(null).teks, '-');
      expect(selTutupVsMa20(null).teks, '-');
      expect(selMacd(null).teks, '-');
    });
  });

  group('deret 100 bar: semua terisi, tidak ada "-"', () {
    final r = _dari('BBCA', 100);
    test('teks terisi dan bukan "-"', () {
      for (final sel in [
        selTutupVsMa20(r),
        selMa20VsMa50(r),
        selRsi(r),
        selMacd(r),
        selAtr('BBCA', r),
        selVolume(r),
        selSupportResist('BBCA', r),
      ]) {
        expect(sel.kosong, isFalse, reason: sel.teks);
      }
    });
  });

  group('warna dan simbol: arah SELALU ▲ ▼ dan tanda, bukan hanya warna', () {
    test('naik: ▲ +, hijau, kata "di atas MA20"', () {
      final r = _deret([for (var i = 0; i < 60; i++) 100.0 + i]);
      final s = selTutupVsMa20(r);
      expect(s.teks, startsWith('▲ +'));
      expect(s.teks, endsWith('%'));
      expect(s.arah, ZyArah.naik);
      expect(s.warna, ZyColors.up);
      expect(s.kata, 'di atas MA20');
    });

    test('turun: ▼ dengan minus sebenarnya (U+2212), merah, "di bawah MA20"', () {
      final r = _deret([for (var i = 0; i < 60; i++) 200.0 - i]);
      final s = selTutupVsMa20(r);
      expect(s.teks, startsWith('▼ −'));
      expect(s.arah, ZyArah.turun);
      expect(s.warna, ZyColors.down);
      expect(s.kata, 'di bawah MA20');
      expect(s.teks.contains('-'), isFalse, reason: 'tanpa tanda hubung biasa');
    });

    test('MA20 vs MA50 dan MACD histogram memakai ▲ ▼ juga', () {
      final naik = _deret([for (var i = 0; i < 80; i++) 100.0 + i * 2]);
      expect(selMa20VsMa50(naik).teks, startsWith('▲ +'));
      expect(selMa20VsMa50(naik).kata, 'MA20 di atas MA50');
      final turun = _deret([for (var i = 0; i < 80; i++) 1000.0 - i * i * 0.1]);
      expect(selMa20VsMa50(turun).teks, startsWith('▼ −'));
      expect(selMa20VsMa50(turun).kata, 'MA20 di bawah MA50');
      expect(selMacd(turun).teks, startsWith('▼ −'));
      expect(selMacd(turun).kata, contains('garis'));
      expect(selMacd(turun).kata, contains('sinyal'));
    });

    test('selisih membulat ke 0 tampil ◆ tanpa tanda (arah mengikuti angka)', () {
      // Tutup = MA20 persis (deret datar): selisih 0.
      final r = _deret([for (var i = 0; i < 60; i++) 100.0]);
      final s = selTutupVsMa20(r);
      expect(s.teks, '◆ 0,00%');
      expect(s.arah, ZyArah.nol);
    });
  });

  group('RSI: kata jenuh beli / jenuh jual selain warna', () {
    test('naik terus: RSI 100,0 jenuh beli dengan warna amber', () {
      final s = selRsi(_deret([for (var i = 0; i < 40; i++) 100.0 + i]));
      expect(s.teks, '100,0');
      expect(s.kata, 'jenuh beli');
      expect(s.warna, ZyColors.warn);
    });

    test('turun terus: RSI 0,0 jenuh jual dengan warna amber', () {
      final s = selRsi(_deret([for (var i = 0; i < 40; i++) 200.0 - i]));
      expect(s.teks, '0,0');
      expect(s.kata, 'jenuh jual');
      expect(s.warna, ZyColors.warn);
    });

    test('di dalam pita 30 sampai 70: netral, warna teks biasa', () {
      final tutup = <double>[
        for (var i = 0; i < 40; i++) 100.0 + (i.isEven ? 1 : -1),
      ];
      final s = selRsi(_deret(tutup));
      expect(s.kata, 'netral');
      expect(s.warna, ZyColors.text);
    });
  });

  group('volume vs rata²', () {
    test('lebih tinggi: ▲ "di atas rata²", warna netral (bukan baik/buruk)', () {
      final vol = <int?>[for (var i = 0; i < 29; i++) 1000, 3000];
      final s = selVolume(_deret([for (var i = 0; i < 30; i++) 100.0 + i], volume: vol));
      expect(s.teks, '2,73×'); // 3000 / ((19 x 1000 + 3000) / 20)
      expect(s.arah, ZyArah.naik);
      expect(s.kata, startsWith('▲ di atas rata²'));
      expect(s.warna, ZyColors.text);
    });

    test('lebih rendah: ▼ "di bawah rata²"', () {
      final vol = <int?>[for (var i = 0; i < 29; i++) 1000, 100];
      final s = selVolume(_deret([for (var i = 0; i < 30; i++) 100.0 + i], volume: vol));
      expect(s.arah, ZyArah.turun);
      expect(s.kata, startsWith('▼ di bawah rata²'));
    });

    test('bar volume null: baris volume "-"', () {
      final vol = <int?>[for (var i = 0; i < 29; i++) 1000, null];
      final s = selVolume(_deret([for (var i = 0; i < 30; i++) 100.0 + i], volume: vol));
      expect(s.teks, '-');
      expect(s.arah, ZyArah.kosong);
    });
  });

  group('ATR, support/resist: format harga menurut jenis kode', () {
    test('saham: ATR 1 desimal, support dan resist bilangan bulat', () {
      final r = _dari('BBCA', 100);
      expect(selAtr('BBCA', r).teks, matches(RegExp(r'^\d{1,3}(\.\d{3})*,\d$')));
      expect(selSupportResist('BBCA', r).teks,
          matches(RegExp(r'^[\d.]+ / [\d.]+$')));
      expect(selAtr('BBCA', r).kata, endsWith('% dari harga'));
    });

    test('IHSG: ATR 2 desimal, support/resist 2 desimal', () {
      final r = _dari('^JKSE', 100);
      expect(selAtr('^JKSE', r).teks, matches(RegExp(r'^[\d.]+,\d\d$')));
      expect(selSupportResist('^JKSE', r).teks,
          matches(RegExp(r'^[\d.]+,\d\d / [\d.]+,\d\d$')));
    });
  });
}
