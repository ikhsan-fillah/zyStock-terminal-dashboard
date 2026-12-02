import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/teknikal_saham/domain/hitung_teknikal_saham.dart';
import 'package:zystock/features/teknikal_saham/domain/kategori_bentuk_harga.dart';
import 'package:zystock/features/teknikal_saham/domain/kategori_indikator.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';

import 'bantu_bar.dart';

/// Jalan acak deterministik 'bergelombang' dengan volume.
List<PriceBar> jalanAcak(int n, int seed, {double awal = 1000}) {
  final r = math.Random(seed);
  var harga = awal;
  final hasil = <PriceBar>[];
  for (var i = 0; i < n; i++) {
    final buka = harga;
    harga *= 1 + (r.nextDouble() - 0.48) * 0.04 + 0.01 * math.sin(i / 9);
    final atas = math.max(buka, harga) * (1 + r.nextDouble() * 0.01);
    final bawah = math.min(buka, harga) * (1 - r.nextDouble() * 0.01);
    hasil.add(
      bar(
        i,
        harga,
        open: buka,
        high: atas,
        low: bawah,
        volume: 500000 + r.nextInt(1000000),
      ),
    );
  }
  return hasil;
}

DateTime akhir(List<PriceBar> b) => b.last.tradeDate;

void main() {
  test('tanpa bar: kosong, sembilan kategori data kurang', () {
    final h = hitungTeknikalSaham('BBCA', const [], DateTime.utc(2026, 11, 20));
    expect(h.kode, 'BBCA');
    expect(h.tanggalBarTerakhir, isNull);
    expect(h.status, FreshnessStatus.kosong);
    expect(h.hasil.length, 9);
    expect(h.hasil.values.every((x) => x is DataKurang), isTrue);
    expect(h.ringkasan.dataKurang, 9);
    expect(h.aktif, isEmpty);
  });

  test('bar dengan OHLC tidak lengkap dibuang; urutan diperbaiki', () {
    final b = jalanAcak(130, 1);
    final rusak = PriceBar(
      ticker: 'UJI',
      tradeDate: b.last.tradeDate.add(const Duration(days: 1)),
      open: null,
      high: 1,
      low: 1,
      close: 1,
    );
    final campur = [rusak, ...b.reversed];
    final h = hitungTeknikalSaham('UJI', campur, akhir(b));
    expect(h.bar.length, 130);
    expect(h.tanggalBarTerakhir, akhir(b));
    expect(h.bar.first.tradeDate.isBefore(h.bar.last.tradeDate), isTrue);
  });

  test('130 bar segar: sembilan kategori terisi, tanpa data kurang', () {
    final b = jalanAcak(130, 2);
    final h = hitungTeknikalSaham('UJI', b, akhir(b));
    expect(h.status, FreshnessStatus.segar);
    expect(h.hasil.length, 9);
    expect(h.hasil.values.whereType<DataKurang>(), isEmpty);
    expect(h.hasil.values.whereType<Galat>(), isEmpty);
    final r = h.ringkasan;
    expect(r.naik + r.turun + r.netral + r.dataKurang, 9);
  });

  test('basi bila bar terakhir tertinggal dari hari bursa terakhir', () {
    final b = jalanAcak(130, 3);
    final h = hitungTeknikalSaham(
      'UJI',
      b,
      akhir(b).add(const Duration(days: 7)),
    );
    expect(h.status, FreshnessStatus.basi);
  });

  test('dimatikan mengalahkan segalanya, model tetap utuh', () {
    final b = jalanAcak(130, 4);
    final h = hitungTeknikalSaham('UJI', b, akhir(b), dimatikan: true);
    expect(h.status, FreshnessStatus.dimatikan);
    expect(h.hasil.length, 9);
  });

  test(
    '40 bar: sebagian (sebagian kategori kurang data, sisanya dihitung)',
    () {
      final b = jalanAcak(40, 5);
      final h = hitungTeknikalSaham('UJI', b, akhir(b));
      expect(h.status, FreshnessStatus.sebagian);
      final kurang = h.hasil.entries
          .where((e) => e.value is DataKurang)
          .map((e) => e.key)
          .toSet();
      expect(
        kurang,
        containsAll([
          KategoriTeknikal.ma,
          KategoriTeknikal.fibo,
          KategoriTeknikal.bentukHarga,
        ]),
      );
      expect(h.hasil[KategoriTeknikal.macd], isNot(isA<DataKurang>()));
      final d = h.hasil[KategoriTeknikal.ma] as DataKurang;
      expect((d.butuh, d.punya), (50, 40));
    },
  );

  test('harga datar: indikator tak terdefinisi menjadi Galat, bukan angka', () {
    final b = dariTutup(List.filled(130, 100.0));
    final h = hitungTeknikalSaham('UJI', b, akhir(b));
    expect(h.hasil.values.whereType<Galat>(), isNotEmpty);
    expect(h.status, FreshnessStatus.sebagian);
    // Galat dihitung data kurang di ringkasan.
    expect(h.ringkasan.dataKurang, greaterThan(0));
  });

  test('satu hasil S/R dibagi: kartu S/R dan bentuk harga memakai srDari', () {
    final b = jalanAcak(200, 6);
    final h = hitungTeknikalSaham('UJI', b, akhir(b));
    final sr = srDari(h.bar);
    expect(h.hasil[KategoriTeknikal.srPivot], hitungKategoriSr(h.bar, sr));
    expect(
      h.hasil[KategoriTeknikal.bentukHarga],
      hitungKategoriBentukHarga(h.bar, sr),
    );
  });

  test('hasil sama untuk masukan yang sama (murni)', () {
    final b = jalanAcak(150, 7);
    expect(
      hitungTeknikalSaham('UJI', b, akhir(b)).hasil,
      hitungTeknikalSaham('UJI', b, akhir(b)).hasil,
    );
  });
}
