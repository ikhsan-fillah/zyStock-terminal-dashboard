import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';

void main() {
  group('teks sinyal', () {
    test('format arah, kata, skor bertanda dan maks', () {
      expect(
        const SinyalSaham(label: LabelSinyal.naik, skor: 4, maks: 6).teks,
        '↗ NAIK +4/6',
      );
      expect(
        const SinyalSaham(label: LabelSinyal.netral, skor: 0, maks: 6).teks,
        '→ NETRAL 0/6',
      );
      expect(
        const SinyalSaham(label: LabelSinyal.turun, skor: -4, maks: 7).teks,
        '↘ TURUN −4/7',
      );
    });

    test('belum terhitung: "-", bukan 0/0', () {
      expect(const SinyalSaham().teks, '-');
      expect(const SinyalSaham(label: LabelSinyal.naik, skor: 3).teks, '-');
      expect(const SinyalSaham(skor: 3, maks: 6).terhitung, isFalse);
    });

    test('rasio skor per maks; null bila belum terhitung', () {
      expect(
        const SinyalSaham(label: LabelSinyal.naik, skor: 3, maks: 6).rasio,
        0.5,
      );
      expect(const SinyalSaham().rasio, isNull);
    });

    test('label dari teks server; di luar daftar menjadi null', () {
      expect(LabelSinyal.dari('naik'), LabelSinyal.naik);
      expect(LabelSinyal.dari('netral'), LabelSinyal.netral);
      expect(LabelSinyal.dari('turun'), LabelSinyal.turun);
      expect(LabelSinyal.dari('NAIK'), isNull);
      expect(LabelSinyal.dari(null), isNull);
    });

    test('tooltip: tiap komponen, "-" untuk yang tak terhitung, penafian', () {
      const s = SinyalSaham(
        label: LabelSinyal.naik,
        skor: 2,
        maks: 5,
        adaBroker: false,
        c20: 1,
        m2050: 1,
        kd: -1,
        ms: 1,
        m0: 0,
      );
      final t = s.tooltip;
      expect(t, contains('C20 +1 · Harga vs MA20'));
      expect(t, contains('KD −1'));
      expect(t, contains('M0 0 ·'));
      expect(t, contains('VC - ·'));
      expect(t, contains('Tanpa broker'));
      expect(t, contains('belum di-backtest, bukan prediksi'));
      expect(
        const SinyalSaham(adaBroker: true).tooltip,
        contains('Termasuk broker'),
      );
      expect(const SinyalSaham().tooltip, contains('Broker: -'));
    });
  });

  group('hitungSinyalContoh (aturan 4o, hanya untuk contoh)', () {
    test('semua komponen naik: skor 6/6 NAIK', () {
      final s = hitungSinyalContoh(
        tutup: 110,
        ma20: 100,
        ma50: 90,
        stochK: 60,
        stochD: 50,
        macd: 2,
        macdSinyal: 1,
        volumeRasio: 1.5,
        ubahPct: 2,
      );
      expect((s.skor, s.maks, s.label), (6, 6, LabelSinyal.naik));
      expect(s.adaBroker, isFalse);
    });

    test('semua komponen turun: −6/6 TURUN', () {
      final s = hitungSinyalContoh(
        tutup: 80,
        ma20: 100,
        ma50: 110,
        stochK: 20,
        stochD: 30,
        macd: -2,
        macdSinyal: -1,
        volumeRasio: 1.2,
        ubahPct: -3,
      );
      expect((s.skor, s.maks, s.label), (-6, 6, LabelSinyal.turun));
    });

    test('volume di bawah rata-rata: komponen VC 0 (ada, bukan null)', () {
      final s = hitungSinyalContoh(
        tutup: 110,
        ma20: 100,
        ma50: 90,
        stochK: 60,
        stochD: 50,
        macd: 2,
        macdSinyal: 1,
        volumeRasio: 0.5,
        ubahPct: 2,
      );
      expect(s.vc, 0);
      expect((s.skor, s.maks), (5, 6));
    });

    test('masukan null: komponen null dan tidak ikut maks', () {
      final s = hitungSinyalContoh(tutup: 110, ma20: 100, ma50: null);
      expect(s.m2050, isNull);
      expect(s.c20, 1);
      expect((s.skor, s.maks), (1, 1));
    });

    test('tanpa masukan sama sekali: tidak terhitung, bukan 0', () {
      final s = hitungSinyalContoh();
      expect(s.terhitung, isFalse);
      expect(s.teks, '-');
    });

    test('ambang ±0,5: tepat 0,5 NAIK, di bawahnya NETRAL', () {
      // c20 +1, m2050 +1, kd +1, ms -1, m0 -1, vc 0 -> 1/6.
      final a = hitungSinyalContoh(
        tutup: 110,
        ma20: 100,
        ma50: 90,
        stochK: 60,
        stochD: 50,
        macd: -1,
        macdSinyal: 0,
        volumeRasio: 0.5,
        ubahPct: 1,
      );
      expect(a.label, LabelSinyal.netral);
      // Tiga komponen +1 dan tiga 0 -> 3/6 = 0,5 -> NAIK.
      final b = hitungSinyalContoh(
        tutup: 110,
        ma20: 100,
        ma50: 90,
        stochK: 60,
        stochD: 50,
        macd: 0,
        macdSinyal: 0,
        volumeRasio: 0.5,
        ubahPct: 0,
      );
      expect((b.skor, b.maks, b.label), (3, 6, LabelSinyal.naik));
    });
  });

  group('urut kolom Sinyal di Pemindai', () {
    BarisPemindai b(String kode, SinyalSaham? s) =>
        BarisPemindai(kode: kode, sinyal: s);
    const naik = SinyalSaham(label: LabelSinyal.naik, skor: 6, maks: 6);
    const netral = SinyalSaham(label: LabelSinyal.netral, skor: 0, maks: 6);
    const turun = SinyalSaham(label: LabelSinyal.turun, skor: -4, maks: 7);

    test('menurun: naik, netral, turun; tanpa sinyal selalu di akhir', () {
      final data = [
        b('AAAA', null),
        b('BBBB', turun),
        b('CCCC', naik),
        b('DDDD', netral),
      ];
      final menurun = saringDanUrut(
        data,
        urutan: const UrutanPemindai(KolomPemindai.sinyal, naik: false),
      );
      expect(
        [for (final x in menurun) x.kode],
        ['CCCC', 'DDDD', 'BBBB', 'AAAA'],
      );
      final menaik = saringDanUrut(
        data,
        urutan: const UrutanPemindai(KolomPemindai.sinyal, naik: true),
      );
      expect(
        [for (final x in menaik) x.kode],
        ['BBBB', 'DDDD', 'CCCC', 'AAAA'],
      );
    });

    test('klik pertama kolom Sinyal menurun', () {
      expect(UrutanPemindai.bawaan.klik(KolomPemindai.sinyal).naik, isFalse);
    });
  });
}
