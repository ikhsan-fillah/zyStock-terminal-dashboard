import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/watchlist_galat.dart';
import 'package:zystock/data/repositories/watchlist_repository.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/watchlist/tambah_watchlist.dart';

import '../shell/fake_harga.dart';

/// Repositori tiruan yang mencatat penulisan dan bisa dipaksa gagal.
class _WatchlistTiruan extends WatchlistRepositoryContoh {
  int jumlahTambah = 0;
  Object? galat;

  @override
  Future<HasilTulisWatchlist> tambah(String kode) async {
    jumlahTambah++;
    if (galat != null) throw galat!;
    return super.tambah(kode);
  }
}

Future<HasilTambah> _coba(
  String masukan,
  _WatchlistTiruan wl, {
  List<WatchlistItem>? aktif,
}) async =>
    tambahKeWatchlist(
      masukan,
      aktif: aktif ?? await wl.baca(),
      harga: const HargaTiruan(),
      watchlist: wl,
    );

String _pesan(HasilTambah h) => (h as TambahDitolak).pesan;

void main() {
  group('validasi berurutan', () {
    test('a. bukan 4 huruf: pesan resmi, tidak menulis', () async {
      final wl = _WatchlistTiruan();
      expect(_pesan(await _coba('BCA', wl)), 'Kode IDX harus 4 huruf.');
      expect(_pesan(await _coba('BBCAA', wl)), 'Kode IDX harus 4 huruf.');
      expect(_pesan(await _coba('BB1A', wl)), 'Kode IDX harus 4 huruf.');
      expect(_pesan(await _coba('', wl)), 'Kode IDX harus 4 huruf.');
      expect(wl.jumlahTambah, 0);
    });

    test('b. sudah ada di watchlist aktif (huruf kecil dinormalkan)', () async {
      final wl = _WatchlistTiruan();
      expect(_pesan(await _coba('bbca', wl)), 'BBCA sudah ada di watchlist.');
      expect(wl.jumlahTambah, 0);
    });

    test('c. IHSG sudah tersemat', () async {
      final wl = _WatchlistTiruan();
      expect(_pesan(await _coba('IHSG', wl)), pesanIhsgTersemat);
      expect(_pesan(await _coba('^JKSE', wl)), 'Kode IDX harus 4 huruf.');
      expect(wl.jumlahTambah, 0);
    });

    test('d. tidak punya data harga: pesanTidakAdaData, tidak menulis',
        () async {
      final wl = _WatchlistTiruan();
      expect(
        _pesan(await _coba('ZZZZ', wl)),
        'ZZZZ belum ada datanya di zyStock (harus ada dari Yahoo).',
      );
      expect(wl.jumlahTambah, 0);
    });

    test('urutan: sudah ada didahulukan atas cek data harga', () async {
      final wl = _WatchlistTiruan();
      await wl.tambah('ZZZZ');
      wl.jumlahTambah = 0;
      expect(_pesan(await _coba('ZZZZ', wl)), 'ZZZZ sudah ada di watchlist.');
    });

    test('e. lolos: menulis sekali dan melapor berhasil', () async {
      final wl = _WatchlistTiruan();
      final hasil = await _coba('bbri', wl);
      expect(hasil, isA<TambahBerhasil>());
      expect((hasil as TambahBerhasil).kode, 'BBRI');
      expect(hasil.diaktifkanKembali, isFalse);
      expect(wl.jumlahTambah, 1);
      expect((await wl.baca()).map((e) => e.ticker), contains('BBRI'));
    });

    test('baris lama tidak aktif: diaktifkan kembali', () async {
      final wl = _WatchlistTiruan();
      await wl.tambah('BBRI');
      await wl.nonaktifkan('BBRI');
      final hasil = await _coba('BBRI', wl);
      expect((hasil as TambahBerhasil).diaktifkanKembali, isTrue);
    });

    test('repositori melapor sudah aktif (daftar di layar usang)', () async {
      final wl = _WatchlistTiruan();
      final hasil = await _coba('BBCA', wl, aktif: const []);
      expect(_pesan(hasil), 'BBCA sudah ada di watchlist.');
    });
  });

  group('galat tidak ditelan', () {
    test('galat dari repositori dilempar ke pemanggil', () async {
      final wl = _WatchlistTiruan()
        ..galat = const WatchlistGalat('Database menolak penulisan.');
      await expectLater(
        _coba('BBRI', wl),
        throwsA(isA<WatchlistGalat>()),
      );
    });

    test('galat harga (jaringan) dilempar, tidak menulis', () async {
      final wl = _WatchlistTiruan();
      await expectLater(_coba('ERRR', wl), throwsA(isA<StateError>()));
      expect(wl.jumlahTambah, 0);
    });

    test('pesanGalatTulis memberi pesan Indonesia untuk galat apa pun', () {
      expect(
        pesanGalatTulis(const WatchlistGalat('Pesan khusus.')),
        'Pesan khusus.',
      );
      expect(pesanGalatTulis(StateError('x')), contains('Coba lagi'));
    });
  });

  group('nonaktifkan (contoh)', () {
    test('menghilangkan dari daftar aktif, baris tetap ada', () async {
      final wl = WatchlistRepositoryContoh();
      await wl.nonaktifkan('CUAN');
      expect((await wl.baca()).map((e) => e.ticker), isNot(contains('CUAN')));
      final semua = await wl.baca(hanyaAktif: false);
      expect(semua.firstWhere((e) => e.ticker == 'CUAN').isActive, isFalse);
    });

    test('kode yang tidak aktif: galat berpesan', () async {
      final wl = WatchlistRepositoryContoh();
      await expectLater(wl.nonaktifkan('XXXX'), throwsA(isA<WatchlistGalat>()));
    });
  });
}
