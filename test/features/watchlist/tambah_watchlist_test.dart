import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/idx/kode_saham.dart';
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

  group('syaratRiwayatCukup (Detail, N4)', () {
    test('kode backfill (BARU, 12 bar) ditolak dan tidak menulis', () async {
      final wl = _WatchlistTiruan();
      final h = await tambahKeWatchlist(
        'BARU',
        aktif: await wl.baca(),
        harga: const HargaTiruan(),
        watchlist: wl,
        syaratRiwayatCukup: true,
      );
      expect(h, isA<TambahDitolak>());
      expect(_pesan(h), pesanRiwayatBelumCukup('BARU'));
      expect(wl.jumlahTambah, 0);
    });

    test('kode tanpa data ditolak dengan pesan tidak ada data', () async {
      final wl = _WatchlistTiruan();
      final h = await tambahKeWatchlist(
        'ZZZZ',
        aktif: await wl.baca(),
        harga: const HargaTiruan(),
        watchlist: wl,
        syaratRiwayatCukup: true,
      );
      expect(_pesan(h), pesanTidakAdaData('ZZZZ'));
      expect(wl.jumlahTambah, 0);
    });

    test('kode dengan riwayat cukup tetap ditambahkan', () async {
      final wl = _WatchlistTiruan();
      final h = await tambahKeWatchlist(
        'TLKM',
        aktif: await wl.baca(),
        harga: const HargaTiruan(),
        watchlist: wl,
        syaratRiwayatCukup: true,
      );
      expect(h, isA<TambahBerhasil>());
      expect(wl.jumlahTambah, 1);
    });

    test('ubahBroker mengubah penanda di repositori contoh', () async {
      final wl = _WatchlistTiruan();
      await wl.ubahBroker('BBCA', nilai: true);
      final bbca = (await wl.baca()).firstWhere((e) => e.ticker == 'BBCA');
      expect(bbca.brokerCollect, isTrue);
      await expectLater(
        wl.ubahBroker('ZZZZ', nilai: true),
        throwsA(isA<WatchlistGalat>()),
      );
    });
  });
}
