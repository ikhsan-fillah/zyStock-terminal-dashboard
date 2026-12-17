/// Analisa ditahan lalu disimpan (analisa saham naik tinggi, 17 Des 2026):
/// analisa sampai lolos validasi TANPA menyimpan, lalu simpan terpisah.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/konstanta_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/analisa_b_notifier.dart';
import 'package:zystock/features/swing/analisa_b/hasil_tahan_b.dart';
import 'package:zystock/features/swing/analisa_b/keadaan_analisa_b.dart';

import 'fake_analisa_b.dart';

AnalisaBNotifier _n(ProviderContainer k) => k.read(analisaBProvider.notifier);

void main() {
  test(
    'analisaTahan: lolos validasi, TIDAK menyimpan, keadaan kembali siap',
    () async {
      final p = PerlengkapanUji();
      final k = p.kontainer();
      addTearDown(k.dispose);

      final h = await _n(k).analisaTahan('bbca');

      expect(h, isA<TahanLolos>());
      final t = h as TahanLolos;
      expect(t.ticker, 'BBCA');
      expect(t.tanggal, tanggalAcuanUji);
      expect(t.rencana.zonaBawah, 5650);
      expect(t.rencana.sl, 5500);
      expect(p.toko.disimpan, isEmpty);
      expect(p.penjalan.permintaanDiterima, hasLength(1));
      expect(k.read(analisaBProvider), isA<AnalisaBSiap>());
      // Hanya penyegaran sesi tahap awal; belum ada insert.
      expect(p.auth.panggilanSegarkan, 1);
    },
  );

  test(
    'simpanTahan: menyimpan hasil yang ditahan lewat jalan yang sama',
    () async {
      final p = PerlengkapanUji();
      final k = p.kontainer();
      addTearDown(k.dispose);

      final t = await _n(k).analisaTahan('BBCA') as TahanLolos;
      final akhir = await _n(k).simpanTahan(t);

      expect(akhir, isA<AnalisaBSelesai>());
      expect((akhir as AnalisaBSelesai).baru.ruleVersion, ruleVersionAnalisaB);
      expect(p.toko.disimpan, hasLength(1));
      expect(p.toko.disimpan.single.ticker, 'BBCA');
      expect(p.toko.disimpan.single.tanggalAcuan, tanggalAcuanUji);
      expect(k.read(analisaBProvider), isA<AnalisaBSiap>());
    },
  );

  test(
    'simpanTahan: kuota penuh saat akan menyimpan ditolak, tanpa insert',
    () async {
      final p = PerlengkapanUji();
      final k = p.kontainer();
      addTearDown(k.dispose);

      final t = await _n(k).analisaTahan('BBCA') as TahanLolos;
      p.toko.terpakai = batasHarianAnalisaB;
      final akhir = await _n(k).simpanTahan(t);

      expect(akhir, isA<AnalisaBDitolak>());
      expect(
        (akhir as AnalisaBDitolak).alasan,
        AlasanDitolakAnalisaB.kuotaPenuh,
      );
      expect(p.toko.disimpan, isEmpty);
    },
  );

  test('analisaTahan: kuota penuh sejak awal tidak memanggil claude', () async {
    final p = PerlengkapanUji(
      toko: TokoAnalisaUji(terpakai: batasHarianAnalisaB),
    );
    final k = p.kontainer();
    addTearDown(k.dispose);

    final h = await _n(k).analisaTahan('BBCA');

    expect(h, isA<TahanTidakLolos>());
    expect((h as TahanTidakLolos).keadaan, isA<AnalisaBDitolak>());
    expect(p.penjalan.permintaanDiterima, isEmpty);
    expect(k.read(analisaBProvider), isA<AnalisaBSiap>());
  });

  test(
    'analisaTahan: dibatalkan menghasilkan TahanBatal dan tidak menyimpan',
    () async {
      final p = PerlengkapanUji();
      final k = p.kontainer();
      addTearDown(k.dispose);

      final f = _n(k).analisaTahan('BBCA');
      _n(k).batal();
      final h = await f;

      expect(h, isA<TahanBatal>());
      expect(p.toko.disimpan, isEmpty);
      expect(k.read(analisaBProvider), isA<AnalisaBSiap>());
    },
  );

  test('saat satu analisa berjalan, analisaTahan lain ditolak (G4)', () async {
    final p = PerlengkapanUji();
    final k = p.kontainer();
    addTearDown(k.dispose);

    final pertama = _n(k).analisaTahan('BBCA');
    final kedua = await _n(k).analisaTahan('BBRI');

    expect(kedua, isA<TahanBatal>());
    expect(await pertama, isA<TahanLolos>());
  });
}
