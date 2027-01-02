import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';

void main() {
  test('lima status sesuai CLAUDE.md aturan e', () {
    expect(FreshnessStatus.values.map((s) => s.name),
        ['segar', 'sebagian', 'basi', 'kosong', 'dimatikan']);
  });

  test('tiap status punya label teks unik dan ikon bentuk', () {
    expect(FreshnessStatus.values.map((s) => s.label).toSet().length, 5);
    expect(FreshnessStatus.segar.ikon, '●');
    expect(FreshnessStatus.sebagian.ikon, '◐');
    expect(FreshnessStatus.basi.ikon, '◔');
    expect(FreshnessStatus.kosong.ikon, '○');
    expect(FreshnessStatus.dimatikan.ikon, '○');
  });

  group('dariViewHarga (pemetaan USULAN)', () {
    test('segar -> segar', () {
      expect(FreshnessStatus.dariViewHarga(status: 'segar'),
          FreshnessStatus.segar);
    });

    test('terlambat saham IDX -> basi, berapa pun lag', () {
      expect(FreshnessStatus.dariViewHarga(status: 'terlambat', lagDays: 1),
          FreshnessStatus.basi);
      expect(FreshnessStatus.dariViewHarga(status: 'terlambat', lagDays: 0),
          FreshnessStatus.basi);
    });

    test('terlambat makro dengan lag <= 1 -> segar', () {
      expect(
          FreshnessStatus.dariViewHarga(
              status: 'terlambat', isMacro: true, lagDays: 1),
          FreshnessStatus.segar);
      expect(
          FreshnessStatus.dariViewHarga(
              status: 'terlambat', isMacro: true, lagDays: 0),
          FreshnessStatus.segar);
    });

    test('terlambat makro dengan lag > 1 atau lag tidak diketahui -> basi', () {
      expect(
          FreshnessStatus.dariViewHarga(
              status: 'terlambat', isMacro: true, lagDays: 2),
          FreshnessStatus.basi);
      expect(
          FreshnessStatus.dariViewHarga(status: 'terlambat', isMacro: true),
          FreshnessStatus.basi);
    });

    test('basi -> basi, juga untuk makro', () {
      expect(FreshnessStatus.dariViewHarga(status: 'basi'),
          FreshnessStatus.basi);
      expect(
          FreshnessStatus.dariViewHarga(
              status: 'basi', isMacro: true, lagDays: 0),
          FreshnessStatus.basi);
    });

    test('null atau tidak dikenal -> kosong (tidak menebak, tidak tampil segar)',
        () {
      expect(FreshnessStatus.dariViewHarga(status: null),
          FreshnessStatus.kosong);
      expect(FreshnessStatus.dariViewHarga(status: 'aneh'),
          FreshnessStatus.kosong);
      expect(FreshnessStatus.dariViewHarga(status: 'SEGAR'),
          FreshnessStatus.kosong);
    });
  });
}
