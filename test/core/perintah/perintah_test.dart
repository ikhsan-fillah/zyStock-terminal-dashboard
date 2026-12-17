import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/perintah/perintah.dart';

void main() {
  group('satu kata = KODE', () {
    test('kode 4 huruf, besar kecil tidak berpengaruh', () {
      expect((uraiPerintah('BBCA') as PilihSaham).kode, 'BBCA');
      expect((uraiPerintah('bbca') as PilihSaham).kode, 'BBCA');
      expect((uraiPerintah('  tlkm  ') as PilihSaham).kode, 'TLKM');
    });

    test('IHSG dan ^JKSE menjadi kode IHSG', () {
      expect((uraiPerintah('IHSG') as PilihSaham).kode, '^JKSE');
      expect((uraiPerintah('ihsg') as PilihSaham).kode, '^JKSE');
      expect((uraiPerintah('^jkse') as PilihSaham).kode, '^JKSE');
    });

    test('NEWS sendirian dibaca kode saham NEWS (4 huruf)', () {
      expect((uraiPerintah('NEWS') as PilihSaham).kode, 'NEWS');
    });

    for (final buruk in ['BBC', 'BBCAA', 'BB1A', '^GSPC', '1234']) {
      test('"$buruk" tidak valid: pesan desain', () {
        final p = uraiPerintah(buruk);
        expect(p, isA<PerintahSalah>());
        expect((p as PerintahSalah).pesan, 'Kode IDX harus 4 huruf.');
      });
    }

    test('DETAIL atau SWING tanpa kode: butuh kode', () {
      for (final k in ['DETAIL', 'swing']) {
        final p = uraiPerintah(k);
        expect(p, isA<PerintahSalah>());
        expect((p as PerintahSalah).pesan, pesanButuhKode);
      }
    });
  });

  group('kata kerja + KODE', () {
    test('DETAIL, SWING, NEWS', () {
      final d = uraiPerintah('DETAIL BBCA') as BukaHalaman;
      expect(d.halaman, HalamanPerintah.detail);
      expect(d.kode, 'BBCA');
      expect((uraiPerintah('swing bbca') as BukaHalaman).halaman,
          HalamanPerintah.swing);
      expect((uraiPerintah('News BBCA') as BukaHalaman).halaman,
          HalamanPerintah.berita);
    });

    test('dengan IHSG', () {
      final p = uraiPerintah('DETAIL IHSG') as BukaHalaman;
      expect(p.kode, '^JKSE');
    });

    test('spasi berlebih diabaikan', () {
      expect((uraiPerintah('  DETAIL    BBCA ') as BukaHalaman).kode, 'BBCA');
    });

    test('kode tidak valid setelah kata kerja', () {
      final p = uraiPerintah('DETAIL BB') as PerintahSalah;
      expect(p.pesan, 'Kode IDX harus 4 huruf.');
    });

    test('kata kerja tidak dikenal', () {
      final p = uraiPerintah('BBCA GP');
      expect(p, isA<PerintahSalah>());
      expect((p as PerintahSalah).pesan, pesanPerintahTidakDikenal);
    });

    test('tiga kata atau lebih tidak dikenal', () {
      expect(uraiPerintah('DETAIL BBCA TLKM'), isA<PerintahSalah>());
    });
  });

  group('TEKNIKAL', () {
    test('tanpa kode membuka Teknikal, besar kecil huruf bebas', () {
      expect(uraiPerintah('TEKNIKAL'), isA<BukaTeknikal>());
      expect(uraiPerintah('  teknikal '), isA<BukaTeknikal>());
    });

    test('dengan kode ditolak dengan pesan jelas', () {
      final p = uraiPerintah('TEKNIKAL BBCA') as PerintahSalah;
      expect(p.pesan, pesanTeknikalTanpaKode);
    });
  });

  test('kosong tidak melakukan apa-apa', () {
    expect(uraiPerintah(''), isA<PerintahKosong>());
    expect(uraiPerintah('   '), isA<PerintahKosong>());
  });
}
