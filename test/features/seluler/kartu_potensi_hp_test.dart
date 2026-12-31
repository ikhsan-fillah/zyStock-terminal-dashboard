// M9: enam keadaan kartu (MK1), alamat kartu, dan muat catatan (MM4).
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/buy_sell/titik_balik.dart';
import 'package:zystock/features/seluler/layar_kartu_potensi_hp.dart';
import 'package:zystock/features/seluler/panel_catatan_maju_hp.dart';
import 'package:zystock/features/seluler/rute_seluler.dart';

JenisKartu pilih({
  bool pasti = false,
  bool sementara = false,
  bool gugur = false,
  SumberPersen? sumber = SumberPersen.saham,
  double harga = 100,
}) => pilihKeadaanKartu(
  pasti: pasti,
  sementara: sementara,
  gugur: gugur,
  sumber: sumber,
  harga: harga,
);

void main() {
  test('MK1: enam keadaan', () {
    expect(pilih(), JenisKartu.calon);
    expect(pilih(sementara: true), JenisKartu.sementara);
    expect(pilih(sementara: true, gugur: true), JenisKartu.gugur);
    expect(pilih(pasti: true), JenisKartu.pasti);
    expect(pilih(sumber: SumberPersen.gabungan), JenisKartu.riwayatKurang);
    expect(pilih(harga: 49), JenisKartu.bawah50);
  });

  test('alamat kartu membawa kode, sisi, dan tanggal titik', () {
    final u = Uri.parse(
      alamatKartu('BRPT', 'buy', DateTime.utc(2026, 12, 14)),
    );
    expect(u.path, rutKartuSeluler);
    expect(u.queryParameters, {
      'kode': 'BRPT',
      'sisi': 'buy',
      'tanggal': '2026-12-14',
    });
  });

  test('MM4: 6 baris, lalu 30 lagi', () {
    expect(catatanTampil(0), 6);
    expect(catatanTampil(1), 36);
    expect(catatanTampil(2), 66);
  });
}
