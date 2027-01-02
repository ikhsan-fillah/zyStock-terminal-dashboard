import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/riwayat_cari.dart';

DateTime _t(int menit) =>
    DateTime.utc(2026, 12, 11, 10).add(Duration(minutes: menit));

void main() {
  group('RiwayatCari', () {
    test('terbaru di atas', () {
      final r = const RiwayatCari()
          .tambah('BBCA', _t(0))
          .tambah('CUAN', _t(1))
          .tambah('DOOH', _t(2));
      expect(r.kode, ['DOOH', 'CUAN', 'BBCA']);
    });

    test('batas 5: yang paling lama dibuang', () {
      var r = const RiwayatCari();
      const semua = ['AAAA', 'BBBB', 'CCCC', 'DDDD', 'EEEE', 'FFFF', 'GGGG'];
      for (final (i, k) in semua.indexed) {
        r = r.tambah(k, _t(i));
      }
      expect(r.kode, ['GGGG', 'FFFF', 'EEEE', 'DDDD', 'CCCC']);
      expect(r.entri.length, batasRiwayatCari);
    });

    test('duplikat dipindah ke atas tanpa menggandakan, waktu diperbarui', () {
      final r = const RiwayatCari()
          .tambah('BBCA', _t(0))
          .tambah('CUAN', _t(1))
          .tambah('BBCA', _t(9));
      expect(r.kode, ['BBCA', 'CUAN']);
      expect(r.entri.first.waktu, _t(9));
    });

    test(
      'bukan kode saham (IHSG, huruf kecil, salah panjang) tidak dicatat',
      () {
        final r = const RiwayatCari().tambah('BBCA', _t(0));
        expect(r.tambah('^JKSE', _t(1)), same(r));
        expect(r.tambah('bbca', _t(1)), same(r));
        expect(r.tambah('BBC', _t(1)), same(r));
        expect(r.tambah('', _t(1)), same(r));
      },
    );

    test('hapus semua', () {
      final r = const RiwayatCari().tambah('BBCA', _t(0)).hapusSemua();
      expect(r.kosong, isTrue);
      expect(r.kode, isEmpty);
    });

    test('JSON bolak-balik mempertahankan urutan dan waktu', () {
      final r = const RiwayatCari().tambah('BBCA', _t(0)).tambah('CUAN', _t(5));
      final lagi = RiwayatCari.dariJson(r.keJson());
      expect(lagi.entri, r.entri);
      expect(lagi.kode, ['CUAN', 'BBCA']);
    });

    test('JSON rusak atau asing dibaca sebagai kosong, tidak melempar', () {
      expect(RiwayatCari.dariJson(null).kosong, isTrue);
      expect(RiwayatCari.dariJson('bukan json').kosong, isTrue);
      expect(RiwayatCari.dariJson('{"a":1}').kosong, isTrue);
      expect(RiwayatCari.dariJson('[1,"x",null]').kosong, isTrue);
    });

    test('entri buruk dibuang satu per satu; duplikat dan kelebihan dipangkas', () {
      const teks =
          '[{"kode":"BBCA","waktu":"2026-12-11T10:00:00Z"},'
          '{"kode":"^JKSE","waktu":"2026-12-11T11:00:00Z"},'
          '{"kode":"CUAN","waktu":"bukan waktu"},'
          '{"kode":"BBCA","waktu":"2026-12-11T09:00:00Z"},'
          '{"kode":"DOOH","waktu":"2026-12-11T12:00:00Z"}]';
      expect(RiwayatCari.dariJson(teks).kode, ['DOOH', 'BBCA']);

      final banyak = [
        for (var i = 0; i < 8; i++)
          '{"kode":"${String.fromCharCodes([65 + i, 65 + i, 65 + i, 65 + i])}",'
              '"waktu":"2026-12-11T1$i:00:00Z"}',
      ].join(',');
      expect(RiwayatCari.dariJson('[$banyak]').entri.length, batasRiwayatCari);
    });
  });

  group('teksWaktuRelatif', () {
    final sekarang = DateTime.utc(2026, 12, 11, 12);
    String t(Duration d) => teksWaktuRelatif(sekarang.subtract(d), sekarang);

    test('menit, jam, kemarin, hari', () {
      expect(t(const Duration(seconds: 20)), 'baru saja');
      expect(t(const Duration(minutes: 1)), '1 menit lalu');
      expect(t(const Duration(minutes: 59)), '59 menit lalu');
      expect(t(const Duration(hours: 1)), '1 jam lalu');
      expect(t(const Duration(hours: 23)), '23 jam lalu');
      expect(t(const Duration(hours: 24)), 'kemarin');
      expect(t(const Duration(days: 4)), '4 hari lalu');
      expect(t(const Duration(days: 31)), 'lebih dari sebulan lalu');
    });

    test('masa depan (jam HP diubah) dibaca baru saja', () {
      expect(t(const Duration(minutes: -30)), 'baru saja');
    });
  });
}
