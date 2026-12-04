import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/swing/jurnal/baris_jurnal.dart';
import 'package:zystock/core/swing/jurnal/ringkasan_jurnal.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/swing_repository_contoh.dart';
import 'package:zystock/features/shell/data_status.dart';
import 'package:zystock/features/swing/data_swing.dart';
import 'package:zystock/features/swing/jurnal/data_jurnal.dart';

const _sample = AppConfig(
  supabaseUrl: '',
  supabasePublishableKey: '',
  modeMentah: 'sample',
);

void main() {
  final hariIni = DateTime.utc(2026, 12, 4);

  group('data contoh jurnal', () {
    final c = SwingRepositoryContoh.jurnal(hariIni);
    final baris = susunBarisJurnal(
      c.analisa,
      petaStatusPerId(c.status),
      hariIni,
    );

    test('minimal 30 analisa, berjangkar di hari yang diberikan', () {
      expect(baris.length, greaterThanOrEqualTo(30));
      expect(baris.first.tanggal.isAfter(DateTime.utc(2026, 11, 25)), isTrue);
      expect(baris.every((b) => !b.tanggal.isAfter(hariIni)), isTrue);
    });

    test('memuat semua kelompok termasuk belum dievaluasi', () {
      final r = RingkasanJurnal.dari(baris);
      for (final n in [
        r.menunggu,
        r.entry,
        r.tp1,
        r.tp2,
        r.sl,
        r.terlewat,
        r.batal,
        r.ambigu,
        r.kedaluwarsa,
        r.belumDievaluasi,
      ]) {
        expect(n, greaterThan(0));
      }
    });

    test('menunggu entry tidak melewati batas 10 hari bursa', () {
      for (final b in baris) {
        if (b.status == StatusSentuh.menungguEntry) {
          expect(b.umur, lessThan(batasHariMenungguEntry), reason: b.ticker);
        }
        if (b.status == StatusSentuh.kedaluwarsa) {
          expect(
            b.hari,
            lessThanOrEqualTo(batasHariMenungguEntry),
            reason: b.ticker,
          );
        }
      }
    });

    test('repositori contoh bawaan tidak berubah', () async {
      const repo = SwingRepositoryContoh();
      final semua = await repo.semua();
      expect(semua.first.tanggal.year, 2026);
      expect(semua.first.tanggal.isBefore(DateTime.utc(2026, 11, 18)), isTrue);
    });
  });

  test('mode sample: sumber contoh, data nyata ditolak', () {
    final c = ProviderContainer(
      overrides: [
        appConfigProvider.overrideWithValue(_sample),
        waktuSekarangProvider.overrideWithValue(DateTime.utc(2026, 12, 4, 3)),
      ],
    );
    addTearDown(c.dispose);
    expect(c.read(sumberJurnalProvider), SumberJurnal.contoh);
    c.read(sumberJurnalProvider.notifier).pilih(SumberJurnal.nyata);
    expect(c.read(sumberJurnalProvider), SumberJurnal.contoh);
    final data = c.read(jurnalProvider).value!;
    expect(data.contoh, isTrue);
    expect(data.hariAcuan, hariIni);
    expect(c.read(jumlahJurnalProvider(SumberJurnal.nyata)), isNull);
    expect(c.read(jumlahJurnalProvider(SumberJurnal.contoh)), data.baris.length);
  });
}
