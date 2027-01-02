/// G12: tahap antrean laptop (AL5) dan tanda "Baru" sesudah selesai.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/seluler/analisa_otomatis.dart';
import 'package:zystock/data/models/permintaan_laptop.dart';

PermintaanLaptop _p(
  StatusLaptop status, {
  TahapLaptop? tahap,
  String ticker = 'BBCA',
  DateTime? dibuat,
}) => PermintaanLaptop(
  id: '$status-$ticker',
  jenis: JenisLaptop.b,
  ticker: ticker,
  status: status,
  dibuat: dibuat ?? DateTime.utc(2026, 12, 25, 10),
  tahap: tahap,
);

void main() {
  test('langkah laptop mengikuti status dan tahap', () {
    expect(langkahLaptop(_p(StatusLaptop.antre)), 0);
    expect(langkahLaptop(_p(StatusLaptop.berjalan)), 1);
    for (final (tahap, n) in [
      (TahapLaptop.ambilData, 1),
      (TahapLaptop.analisa, 2),
      (TahapLaptop.periksa, 3),
      (TahapLaptop.simpan, 3),
    ]) {
      expect(langkahLaptop(_p(StatusLaptop.berjalan, tahap: tahap)), n);
    }
    expect(langkahLaptop(_p(StatusLaptop.selesai)), 4);
  });

  test('langkah naik tinggi mengikuti tabel AL6', () {
    for (final (status, tahap, n) in [
      (StatusLaptop.antre, null, 0),
      (StatusLaptop.berjalan, TahapLaptop.analisa, 1),
      (StatusLaptop.menungguPilihan, null, 2),
      (StatusLaptop.menungguPilihan, TahapLaptop.ambilData, 2),
      (StatusLaptop.menungguPilihan, TahapLaptop.analisa, 3),
      (StatusLaptop.menungguPilihan, TahapLaptop.periksa, 4),
      (StatusLaptop.menungguPilihan, TahapLaptop.simpan, 4),
    ]) {
      expect(
        langkahNaik(_p(status, tahap: tahap)),
        n,
        reason: '$status $tahap',
      );
    }
  });

  test('"Baru": permintaan selesai kurang dari sehari, analisa versi B', () {
    final kini = DateTime.utc(2026, 12, 25, 12);
    bool baru(
      List<PermintaanLaptop> daftar, {
      String? versi = 'swing-claude-cli-v3',
    }) => baruDariLaptop(daftar, 'BBCA', versi, kini);
    final selesai = _p(StatusLaptop.selesai);
    expect(baru([selesai]), isTrue);
    expect(baru([selesai], versi: 'lain'), isFalse);
    expect(baru([selesai], versi: null), isFalse);
    expect(baru([_p(StatusLaptop.gagal)]), isFalse);
    expect(baru([_p(StatusLaptop.selesai, ticker: 'TLKM')]), isFalse);
    expect(
      baru([_p(StatusLaptop.selesai, dibuat: DateTime.utc(2026, 12, 24, 11))]),
      isFalse,
    );
    expect(baru(const []), isFalse);
  });
}
