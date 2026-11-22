import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/cakupan_hari.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/broker/perhatian.dart';

KategoriKelompok k(String s) => KategoriKelompok.dariString(s);

void main() {
  group('arah dari net', () {
    test('net beli A, net jual D, berapa pun kecilnya', () {
      expect(ArahKategori.dariNet(0.0001), ArahKategori.akumulasi);
      expect(ArahKategori.dariNet(-0.0001), ArahKategori.distribusi);
    });
    test('null dan nol memberi kosong, bukan arah', () {
      expect(ArahKategori.dariNet(null), ArahKategori.kosong);
      expect(ArahKategori.dariNet(0), ArahKategori.kosong);
    });
    test('kode server', () {
      expect(k('AD ').kode, 'AD ');
      expect(k('AD ').m3, ArahKategori.kosong);
      expect(k('AA').adaIsi, isFalse, reason: 'panjang salah: tidak menebak');
    });
  });

  group('teks gabungan (contoh kanvas revisi 4l)', () {
    test('BBCA BIG AAA', () => expect(k('AAA').teks, '▲ AKUM 7D·1M·3M'));
    test('BBCA ritel DDD', () => expect(k('DDD').teks, '▼ DIST 7D·1M·3M'));
    test(
      'CUAN BIG ADD',
      () => expect(k('ADD').teks, '▲ AKUM 7D | ▼ DIST 1M·3M'),
    );
    test(
      'CUAN ritel AAD',
      () => expect(k('AAD').teks, '▲ AKUM 7D·1M | ▼ DIST 3M'),
    );
    test(
      '3M belum terisi tidak ditulis',
      () => expect(k('AA ').teks, '▲ AKUM 7D·1M'),
    );
    test(
      'tanpa isi ditulis "-"',
      () => expect(KategoriKelompok.kosong.teks, '-'),
    );
    test(
      '7D kosong, 1M dan 3M terisi',
      () => expect(k(' AA').teks, '▲ AKUM 1M·3M'),
    );
  });

  group('konsisten (7D dan 1M sama)', () {
    test('7D A dan 1M A: akumulasi konsisten', () {
      expect(k('AA ').konsisten, ArahKategori.akumulasi);
      expect(k('AA ').tigaBulanIkut, isFalse);
    });
    test(
      '3M ikut sama: lebih kuat',
      () => expect(k('AAA').tigaBulanIkut, isTrue),
    );
    test('7D A dan 1M D: netral', () => expect(k('AD ').konsisten, isNull));
    test('7D kosong tidak konsisten', () => expect(k('  A').konsisten, isNull));
  });

  group('Perhatian', () {
    const big = KategoriKelompok.kosong;
    test('BIG 7D A dan 1M A masuk Perhatian dengan alasan BIG ▲', () {
      final a = alasanPerhatian(
        kategori: KategoriBroker(big: k('AA '), ritel: big),
      );
      expect(a.map((e) => e.teks), ['BIG ▲']);
      expect(a.single.arah, ArahKategori.akumulasi);
    });
    test('BIG 7D A dan 1M D tidak masuk Perhatian dan netral', () {
      expect(
        masukPerhatian(
          kategori: KategoriBroker(big: k('AD '), ritel: big),
        ),
        isFalse,
      );
    });
    test('RITEL sendiri bisa masuk; tidak diturunkan dari BIG', () {
      final a = alasanPerhatian(
        kategori: KategoriBroker(big: k('DD '), ritel: k('DDD')),
      );
      expect(a.map((e) => e.teks), ['BIG ▼', 'RITEL ▼']);
      expect(a.last.kuat, isTrue);
    });
    test('CUAN kanvas: BIG ADD netral, ritel AAD masuk', () {
      final a = alasanPerhatian(
        kategori: KategoriBroker(big: k('ADD'), ritel: k('AAD')),
      );
      expect(a.map((e) => e.teks), ['RITEL ▲']);
    });
    test('Stoch RSI di luar batas (USULAN K11)', () {
      expect(alasanPerhatian(stochK: 95.1).single.teks, 'STOCH RSI >95');
      expect(alasanPerhatian(stochK: 4.9).single.teks, 'STOCH RSI <5');
      expect(alasanPerhatian(stochK: 95), isEmpty);
      expect(alasanPerhatian(stochK: 5), isEmpty);
    });
    test('ubah harian 4% atau lebih, bertanda arah', () {
      expect(alasanPerhatian(ubahPct: 4).single.teks, 'UBAH ▲ ≥4%');
      expect(alasanPerhatian(ubahPct: -4).single.teks, 'UBAH ▼ ≥4%');
      expect(alasanPerhatian(ubahPct: 3.99), isEmpty);
    });
    test('data kosong tidak pernah dianggap 0 atau memicu alasan', () {
      expect(alasanPerhatian(), isEmpty);
      expect(masukPerhatian(), isFalse);
    });
  });

  group('cakupan hari terisi', () {
    test('sebagian: 1M · 11 dari 21 hari bursa terisi', () {
      const c = CakupanHari(terisi: 11, total: 21);
      expect(c.keterangan('1M'), '1M · 11 dari 21 hari bursa terisi');
      expect(c.sebagian, isTrue);
    });
    test('penuh tanpa keterangan', () {
      const c = CakupanHari(terisi: 21, total: 21);
      expect(c.penuh, isTrue);
      expect(c.keterangan('1M'), isNull);
    });
    test('kosong ditulis "-", bukan 0', () {
      const c = CakupanHari(terisi: 0, total: 21);
      expect(c.kosong, isTrue);
      expect(c.keterangan('1M'), '1M · -');
    });
  });
}
