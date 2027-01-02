import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/pemindai/pemindai.dart';

void main() {
  group('alasanDariServer (K3: kolom perhatian_alasan)', () {
    test('null dan kosong memberi daftar kosong', () {
      expect(alasanDariServer(null), isEmpty);
      expect(alasanDariServer(''), isEmpty);
    });

    test('token dipisah "; " dan dipetakan ke teks dan jenis', () {
      final a = alasanDariServer(
        'stoch>95; ubah>=4%; big_akum; ritel_dist',
        ubahPct: -4.2,
      );
      expect(a.map((x) => x.teks), [
        'STOCH RSI >95',
        'UBAH ▼ ≥4%',
        'BIG ▲',
        'RITEL ▼',
      ]);
      expect(a[2].jenis, JenisAlasan.big);
      expect(a[2].arah, ArahKategori.akumulasi);
      expect(a[3].jenis, JenisAlasan.ritel);
      expect(a[3].arah, ArahKategori.distribusi);
    });

    test('stoch<5, big_dist, ritel_akum, dan arah naik pada ubah', () {
      final a = alasanDariServer(
        'stoch<5;ubah>=4%;big_dist;ritel_akum',
        ubahPct: 5,
      );
      expect(a.map((x) => x.teks), [
        'STOCH RSI <5',
        'UBAH ▲ ≥4%',
        'BIG ▼',
        'RITEL ▲',
      ]);
    });

    test('ubah tidak diketahui: tanpa panah; token asing tidak hilang', () {
      final a = alasanDariServer('ubah>=4%; xyz');
      expect(a.first.teks, 'UBAH ≥4%');
      expect(a.last.jenis, JenisAlasan.lain);
      expect(a.last.teks, 'xyz');
    });
  });

  group('BarisPemindai memakai alasan server di mode live', () {
    test('alasanServer menggantikan hitungan app', () {
      // Angka sendiri akan masuk Perhatian (stoch 99), tetapi server bilang
      // tidak ada alasan: server yang dipakai (satu sumber).
      const b = BarisPemindai(kode: 'X', stochK: 99, alasanServer: []);
      expect(b.alasan, isEmpty);
      expect(b.perhatian, isFalse);
    });

    test('tanpa alasanServer (sample dan uji) app menghitung sendiri', () {
      const b = BarisPemindai(kode: 'X', stochK: 99);
      expect(b.perhatian, isTrue);
    });

    test('filter Big/Ritel membaca alasan server', () {
      final b = BarisPemindai(
        kode: 'X',
        alasanServer: alasanDariServer('big_akum; ritel_dist'),
      );
      expect(FilterPemindai.bigAkum.lolos(b), isTrue);
      expect(FilterPemindai.bigDist.lolos(b), isFalse);
      expect(FilterPemindai.ritelDist.lolos(b), isTrue);
      expect(FilterPemindai.ritelAkum.lolos(b), isFalse);
      expect(FilterPemindai.perhatian.lolos(b), isTrue);
    });
  });
}
