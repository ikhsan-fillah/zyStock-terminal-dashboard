import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/peta_seluler.dart';

BarisPetaSeluler _b(
  String kode, {
  double? ubah,
  bool b = false,
  bool wl = false,
  DateTime? tanggal,
}) => BarisPetaSeluler(
  kode: kode,
  ubahPct: ubah,
  adaB: b,
  diWatchlist: wl,
  tanggal: tanggal,
);

void main() {
  final semua = [
    _b('BBCA', ubah: 1.234, b: true, wl: true, tanggal: DateTime(2026, 12, 10)),
    _b('ASII', ubah: -2.5, wl: true, tanggal: DateTime(2026, 12, 9)),
    _b('TLKM', ubah: 0.004),
    _b('ANTM', ubah: 3.1, b: true),
    _b('UNVR', ubah: -0.9),
    _b('GOTO'),
  ];

  group('filter', () {
    test('Semua meloloskan semua saham', () {
      expect(
        ubinPetaSeluler(semua, filter: FilterPetaSeluler.semua).length,
        semua.length,
      );
    });

    test('Watchlist hanya saham di watchlist aktif', () {
      final hasil = ubinPetaSeluler(
        semua,
        filter: FilterPetaSeluler.watchlist,
      ).map((b) => b.kode);
      expect(hasil.toSet(), {'BBCA', 'ASII'});
    });

    test('Saham B hanya yang ber-B', () {
      final hasil = ubinPetaSeluler(
        semua,
        filter: FilterPetaSeluler.sahamB,
      ).map((b) => b.kode);
      expect(hasil.toSet(), {'BBCA', 'ANTM'});
    });

    test('cari memotong kode tanpa huruf besar kecil', () {
      final hasil = ubinPetaSeluler(semua, cari: ' ca ');
      expect(hasil.map((b) => b.kode), ['BBCA']);
    });
  });

  group('urutan', () {
    test('bawaan ubah tertinggi, nilai null di akhir', () {
      final hasil = ubinPetaSeluler(semua).map((b) => b.kode).toList();
      expect(hasil.first, 'ANTM');
      expect(hasil.last, 'GOTO');
      // TLKM bernilai 0,00 setelah pembulatan: tetap di tengah, bukan di akhir.
      expect(hasil.indexOf('TLKM'), lessThan(hasil.indexOf('GOTO')));
    });

    test('ubah terendah di depan, null tetap di akhir', () {
      final hasil = ubinPetaSeluler(
        semua,
        urut: UrutPetaSeluler.ubahTerendah,
      ).map((b) => b.kode).toList();
      expect(hasil.first, 'ASII');
      expect(hasil.last, 'GOTO');
    });

    test('kode A sampai Z', () {
      final hasil = ubinPetaSeluler(
        semua,
        urut: UrutPetaSeluler.kode,
      ).map((b) => b.kode).toList();
      expect(hasil, ['ANTM', 'ASII', 'BBCA', 'GOTO', 'TLKM', 'UNVR']);
    });
  });

  group('ringkasan', () {
    test('naik, datar, turun, dan tanpa data dihitung terpisah', () {
      final r = ringkasanPeta(semua);
      expect(r.naik, 2);
      expect(r.datar, 1);
      expect(r.turun, 2);
      expect(r.tanpaData, 1);
      expect(r.total, semua.length);
    });

    test('teratas naik dan turun diurut dan dibatasi', () {
      final naik = teratasNaik(semua, n: 2).map((b) => b.kode).toList();
      expect(naik, ['ANTM', 'BBCA']);
      final turun = teratasTurun(semua, n: 8).map((b) => b.kode).toList();
      expect(turun, ['ASII', 'UNVR']);
    });

    test('tanggal terbaru dari baris yang punya tanggal', () {
      expect(tanggalTerbaruPeta(semua), DateTime(2026, 12, 10));
      expect(tanggalTerbaruPeta([_b('X')]), isNull);
    });
  });
}
