import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/data_contoh/bar_contoh.dart';
import 'package:zystock/core/format/format_angka.dart';
import 'package:zystock/core/format/perubahan.dart';
import 'package:zystock/core/indikator/indikator.dart';
import 'package:zystock/core/teknikal/ringkasan_teknikal.dart';

RingkasanTeknikal _hitung(String kode, int n, {List<int?>? volume}) {
  final bar = buatBarContoh(kode, jumlah: n);
  return hitungTeknikal(
    tutup: [for (final b in bar) b.close],
    tinggi: [for (final b in bar) b.high],
    rendah: [for (final b in bar) b.low],
    volume: volume ?? [for (final b in bar) b.volume],
  );
}

void main() {
  group('aturan data kosong "-" (null, bukan 0)', () {
    test('deret 10 bar: semua indikator null, termasuk RSI dan MA50', () {
      final r = _hitung('BBCA', 10);
      expect(r.jumlahBar, 10);
      expect(r.tutup, isNotNull);
      expect(r.ma20, isNull);
      expect(r.ma50, isNull);
      expect(r.rsi14, isNull);
      expect(r.macdGaris, isNull);
      expect(r.macdSinyal, isNull);
      expect(r.macdHistogram, isNull);
      expect(r.atr14, isNull);
      expect(r.volumeRasio, isNull);
      expect(r.support20, isNull);
      expect(r.resist20, isNull);
      expect(r.persenB, isNull);
      expect(r.tutupVsMa20Persen, isNull);
      expect(r.ma20VsMa50Persen, isNull);
      expect(r.atrPersen, isNull);
      expect(r.zona, ZonaRsi.kosong);
    });

    test('deret 100 bar: semua terisi', () {
      final r = _hitung('BBCA', 100);
      for (final (nama, nilai) in [
        ('tutup', r.tutup),
        ('ma20', r.ma20),
        ('ma50', r.ma50),
        ('rsi14', r.rsi14),
        ('macdGaris', r.macdGaris),
        ('macdSinyal', r.macdSinyal),
        ('macdHistogram', r.macdHistogram),
        ('atr14', r.atr14),
        ('volumeRasio', r.volumeRasio),
        ('support20', r.support20),
        ('resist20', r.resist20),
        ('persenB', r.persenB),
        ('tutupVsMa20Persen', r.tutupVsMa20Persen),
        ('ma20VsMa50Persen', r.ma20VsMa50Persen),
        ('atrPersen', r.atrPersen),
      ]) {
        expect(nilai, isNotNull, reason: nama);
        expect(nilai!.isFinite, isTrue, reason: nama);
      }
    });

    test('batas tepat: tiap indikator muncul pada bar minimumnya', () {
      expect(_hitung('BBCA', ButuhBar.n20 - 1).ma20, isNull);
      expect(_hitung('BBCA', ButuhBar.n20).ma20, isNotNull);
      expect(_hitung('BBCA', ButuhBar.ma50 - 1).ma50, isNull);
      expect(_hitung('BBCA', ButuhBar.ma50).ma50, isNotNull);
      expect(_hitung('BBCA', ButuhBar.rsi - 1).rsi14, isNull);
      expect(_hitung('BBCA', ButuhBar.rsi).rsi14, isNotNull);
      expect(_hitung('BBCA', ButuhBar.atr - 1).atr14, isNull);
      expect(_hitung('BBCA', ButuhBar.atr).atr14, isNotNull);
      expect(_hitung('BBCA', ButuhBar.macd - 1).macdSinyal, isNull);
      expect(_hitung('BBCA', ButuhBar.macd).macdSinyal, isNotNull);
    });

    test('tanpa bar sama sekali: ringkasan kosong, tidak melempar', () {
      final r = hitungTeknikal(tutup: [], tinggi: [], rendah: [], volume: []);
      expect(r.jumlahBar, 0);
      expect(r.tutup, isNull);
    });

    test('deret tidak sama panjang melempar ArgumentError', () {
      expect(
        () => hitungTeknikal(
          tutup: [1, 2],
          tinggi: [1],
          rendah: [1, 2],
          volume: [1, 2],
        ),
        throwsArgumentError,
      );
    });
  });

  group('volume vs rata-rata 20 bar', () {
    test('volume bar terakhir null: rasio null', () {
      final bar = buatBarContoh('BBCA', jumlah: 100);
      final vol = <int?>[for (final b in bar) b.volume]..[99] = null;
      expect(_hitung('BBCA', 100, volume: vol).volumeRasio, isNull);
    });

    test('satu volume kosong di 20 bar terakhir: null (tidak ditebak)', () {
      final bar = buatBarContoh('BBCA', jumlah: 100);
      final vol = <int?>[for (final b in bar) b.volume]..[85] = null;
      expect(_hitung('BBCA', 100, volume: vol).volumeRasio, isNull);
    });

    test('volume kosong di luar 20 bar terakhir tidak mengganggu', () {
      final bar = buatBarContoh('BBCA', jumlah: 100);
      final vol = <int?>[for (final b in bar) b.volume]..[10] = null;
      expect(_hitung('BBCA', 100, volume: vol).volumeRasio, isNotNull);
    });

    test('nilai: bar terakhir dibagi rata-rata 20 bar termasuk dirinya', () {
      final vol = <int?>[for (var i = 0; i < 25; i++) 100, 300];
      // 25 bar @100 lalu 300: ekor 20 = 19x100 + 300 -> rata 110 -> 300/110.
      final tutup = [for (var i = 0; i < vol.length; i++) 100.0 + i];
      final r = hitungTeknikal(
        tutup: tutup,
        tinggi: [for (final t in tutup) t + 1],
        rendah: [for (final t in tutup) t - 1],
        volume: vol,
      );
      expect(r.volumeRasio, closeTo(300 / 110, 1e-9));
    });

    test('rata-rata 0: null, bukan tak hingga', () {
      final vol = <int?>[for (var i = 0; i < 30; i++) 0];
      final tutup = [for (var i = 0; i < 30; i++) 100.0 + i];
      final r = hitungTeknikal(
        tutup: tutup,
        tinggi: tutup,
        rendah: tutup,
        volume: vol,
      );
      expect(r.volumeRasio, isNull);
    });
  });

  group('volumeBermakna (Q10, PUTUSAN): 0 tetap 0, hanya null yang kosong', () {
    test('indeks: 0 tetap 0, volume lain tetap', () {
      expect(volumeBermakna('^JKSE', 0), 0);
      expect(volumeBermakna('^JKSE', 123456), 123456);
    });

    test('saham: 0 tetap 0', () => expect(volumeBermakna('BBCA', 0), 0));

    test('null tetap null', () {
      expect(volumeBermakna('BBCA', null), isNull);
      expect(volumeBermakna('^JKSE', null), isNull);
    });

    test('tampilan memakai aturan yang sama', () {
      expect(formatVolumeLot('^JKSE', 0), '0');
      expect(formatVolumeLot('^JKSE', null), teksKosong);
      expect(formatVolumeLot('BBCA', 0), '0');
      expect(formatVolumeLot('BBCA', 1234599), '12.345');
    });
  });

  group('konsisten dengan fungsi indikator P3 (dan chart)', () {
    test('nilai sama dengan memanggil fungsi langsung di bar terakhir', () {
      final bar = buatBarContoh('BBCA', jumlah: 300);
      final tutup = [for (final b in bar) b.close];
      final tinggi = [for (final b in bar) b.high];
      final rendah = [for (final b in bar) b.low];
      final r = hitungTeknikal(
        tutup: tutup,
        tinggi: tinggi,
        rendah: rendah,
        volume: [for (final b in bar) b.volume],
      );
      expect(r.ma20, sma(tutup, 20).last);
      expect(r.ma50, sma(tutup, 50).last);
      expect(r.rsi14, rsiWilder(tutup).last);
      expect(r.macdHistogram, macd(tutup).histogram.last);
      expect(r.macdGaris, macd(tutup).garis.last);
      expect(r.macdSinyal, macd(tutup).sinyal.last);
      expect(r.atr14, atrWilder(tinggi, rendah, tutup).last);
      final sr = supportResist(rendah, tinggi);
      expect(r.support20, sr.support);
      expect(r.resist20, sr.resist);
    });

    test('%B: 0 di pita bawah, 1 di pita atas, null bila pita menyempit ke nol',
        () {
      final r = _hitung('BBCA', 60);
      expect(r.persenB, isNotNull);
      // Deret datar: pita atas = bawah, jadi %B tidak bermakna.
      final datar = [for (var i = 0; i < 40; i++) 100.0];
      final h = hitungTeknikal(
        tutup: datar,
        tinggi: datar,
        rendah: datar,
        volume: [for (var i = 0; i < 40; i++) 1],
      );
      expect(h.persenB, isNull);
    });
  });

  group('zonaRsi (kata, selain warna)', () {
    test('di atas 70 jenuh beli, di bawah 30 jenuh jual', () {
      expect(zonaRsi(70.5), ZonaRsi.jenuhBeli);
      expect(zonaRsi(95), ZonaRsi.jenuhBeli);
      expect(zonaRsi(29.4), ZonaRsi.jenuhJual);
      expect(zonaRsi(5), ZonaRsi.jenuhJual);
    });

    test('tepat 70 dan 30 netral; di dalam pita netral', () {
      expect(zonaRsi(70), ZonaRsi.netral);
      expect(zonaRsi(30), ZonaRsi.netral);
      expect(zonaRsi(50), ZonaRsi.netral);
    });

    test('mengikuti angka yang TAMPIL: 70,04 tampil "70,0" jadi netral', () {
      expect(formatDesimal(70.04, 1), '70,0');
      expect(zonaRsi(70.04), ZonaRsi.netral);
      expect(zonaRsi(70.06), ZonaRsi.jenuhBeli);
      expect(zonaRsi(29.96), ZonaRsi.netral);
    });

    test('null atau NaN: kosong', () {
      expect(zonaRsi(null), ZonaRsi.kosong);
      expect(zonaRsi(double.nan), ZonaRsi.kosong);
    });
  });

  group('cariLonjakanHarga (Q12, ambang 40% USULAN)', () {
    test('tepat 40% tidak ditandai; lebih dari 40% ditandai', () {
      expect(cariLonjakanHarga([100, 140]), isNull);
      final l = cariLonjakanHarga([100, 141]);
      expect(l, isNotNull);
      expect(l!.indeks, 1);
      expect(l.persen, closeTo(41, 1e-9));
    });

    test('turun lebih dari 40% (split) juga ditandai, dengan tanda minus', () {
      final l = cariLonjakanHarga([1000, 400, 405]);
      expect(l!.indeks, 1);
      expect(l.persen, closeTo(-60, 1e-9));
    });

    test('yang TERBARU yang dilaporkan', () {
      final l = cariLonjakanHarga([100, 200, 201, 400, 401]);
      expect(l!.indeks, 3);
    });

    test('di luar jendela tidak dihitung', () {
      final tutup = [100.0, 300.0, for (var i = 0; i < 10; i++) 300.0 + i];
      expect(cariLonjakanHarga(tutup), isNotNull);
      expect(cariLonjakanHarga(tutup, jendela: 5), isNull);
    });

    test('tutup sebelumnya 0 dilewati, tidak membagi nol', () {
      expect(cariLonjakanHarga([0, 100, 101]), isNull);
    });

    test('deret pendek atau kosong: null', () {
      expect(cariLonjakanHarga([]), isNull);
      expect(cariLonjakanHarga([100]), isNull);
    });

    test('data contoh (jalan acak wajar) tidak memicu tag', () {
      for (final kode in ['BBCA', 'CUAN', 'DOOH', 'MMIX', '^JKSE']) {
        final tutup = [for (final b in buatBarContoh(kode)) b.close];
        expect(cariLonjakanHarga(tutup), isNull, reason: kode);
      }
    });
  });
}
