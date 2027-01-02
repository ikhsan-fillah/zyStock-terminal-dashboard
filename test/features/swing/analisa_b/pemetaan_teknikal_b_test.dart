import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/swing/analisa_b/bagian_teknikal.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/swing/analisa_b/data_pendukung_analisa_b.dart';
import 'package:zystock/features/swing/analisa_b/pemetaan_teknikal_b.dart';
import 'package:zystock/features/teknikal_saham/data_teknikal_saham.dart';
import 'package:zystock/features/teknikal_saham/domain/hitung_teknikal_saham.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';
import 'package:zystock/features/teknikal_saham/teks/teks_teknikal.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';

/// Jalan acak deterministik bergelombang, harga bulat kelipatan 5.
List<PriceBar> jalan(int n, int seed) {
  final r = math.Random(seed);
  var harga = 5000.0;
  double bulat(double x) => (x / 5).round() * 5.0;
  return [
    for (var i = 0; i < n; i++)
      () {
        final buka = bulat(harga);
        harga *= 1 + (r.nextDouble() - 0.49) * 0.04 + 0.01 * math.sin(i / 9);
        harga = harga.clamp(500, 50000);
        final tutup = bulat(harga);
        return PriceBar(
          ticker: 'UJI',
          tradeDate: DateTime.utc(2021, 1, 1).add(Duration(days: i)),
          open: buka,
          high: bulat(math.max(buka, tutup) * (1 + r.nextDouble() * 0.015)),
          low: bulat(math.min(buka, tutup) * (1 - r.nextDouble() * 0.015)),
          close: tutup,
          volume: 500000 + r.nextInt(2000000),
        );
      }(),
  ];
}

HasilTeknikalSaham hitung(List<PriceBar> b) =>
    hitungTeknikalSaham('UJI', b, b.last.tradeDate);

String teks(HasilTeknikalSaham h) =>
    bagianTeknikalB(petakanTeknikalB(h), tutup: h.bar.last.close!);

/// Cocokkan data prompt dengan isi kartu tab (ukuran, overlay, kondisi).
void cocokkan(HasilTeknikalSaham h) {
  final p = petakanTeknikalB(h);
  expect(p.status, h.status);

  final sr = h.hasil[KategoriTeknikal.srPivot]!;
  if (sr is Cocok) {
    // Kartu S/R menggambar level terdekat saja.
    expect(sr.kondisi.single.overlay.level, [
      if (p.sr.data!.resist.isNotEmpty) p.sr.data!.resist.first.harga,
      if (p.sr.data!.support.isNotEmpty) p.sr.data!.support.first.harga,
    ]);
  } else {
    expect(sr, isA<TidakAda>());
    expect(p.sr.data!.support, isEmpty);
    expect(p.sr.data!.resist, isEmpty);
  }

  final fibo = h.hasil[KategoriTeknikal.fibo]!;
  if (fibo is Cocok) {
    final k = fibo.kondisi.single;
    final f = p.fibo.data!;
    Ukuran u(KunciUkuran kunci) =>
        k.ukuran.singleWhere((x) => x.kunci == kunci);
    expect(k.overlay.level, [for (final l in f.level) l.harga]);
    expect(f.hargaAwal, u(KunciUkuran.ayunanAwal).nilai);
    expect(f.tanggalAwal, u(KunciUkuran.ayunanAwal).tanggal);
    expect(f.hargaAkhir, u(KunciUkuran.ayunanAkhir).nilai);
    expect(f.tanggalAkhir, u(KunciUkuran.ayunanAkhir).tanggal);
    expect(f.naik, k.slug == 'retracement-gerakan-naik');
  } else {
    expect(fibo, isA<TidakAda>());
    expect(p.fibo.data, isNull);
  }

  for (final (kategori, isi) in [
    (KategoriTeknikal.bentukHarga, p.bentukHarga),
    (KategoriTeknikal.candlestick, p.candlestick),
  ]) {
    final kartu = h.hasil[kategori]!;
    final kondisi = kartu is Cocok ? kartu.kondisi : <KondisiTerdeteksi>[];
    expect(
      [for (final x in isi.data!) (x.nama, x.arah, x.keyakinan, x.barLalu)],
      [
        for (final k in kondisi)
          (
            judulKondisi(k.jenis),
            teksArah(k.arah),
            teksKeyakinan(k.keyakinan),
            // Teks "bar lalu" kartu berasal dari ukuran akhir pola bila ada.
            k.ukuran.any((u) => u.kunci == KunciUkuran.akhirPola)
                ? teksBarLalu(
                    k.ukuran
                        .singleWhere((u) => u.kunci == KunciUkuran.akhirPola)
                        .barLalu!,
                  )
                : (k.indeksAkhir == null
                      ? null
                      : teksBarLalu(h.bar.length - 1 - k.indeksAkhir!)),
          ),
      ],
    );
  }
}

void main() {
  test('paritas dengan hitungTeknikalSaham atas banyak deret contoh', () {
    var polaBentuk = 0, polaCandle = 0, adaFibo = 0;
    for (var seed = 0; seed < 100; seed++) {
      final h = hitung(jalan(500, seed));
      cocokkan(h);
      final p = petakanTeknikalB(h);
      polaBentuk += p.bentukHarga.data!.length;
      polaCandle += p.candlestick.data!.length;
      if (p.fibo.data != null) adaFibo++;
    }
    // Penjaga: tes tidak lolos hanya karena data contohnya kosong.
    expect(polaBentuk, greaterThan(0));
    expect(polaCandle, greaterThan(0));
    expect(adaFibo, greaterThan(0));
  });

  test('paritas dengan hasilTeknikalSahamProvider', () async {
    final bar = jalan(jumlahBarChart, 7);
    final c = ProviderContainer(
      overrides: [
        waktuSekarangProvider.overrideWithValue(
          bar.last.tradeDate.add(const Duration(hours: 14)),
        ),
        dataChartProvider('UJI')
            .overrideWith((ref) => Future.value(DataChart.dari('UJI', bar))),
      ],
    );
    addTearDown(c.dispose);
    final tab = await c.read(hasilTeknikalSahamProvider('UJI').future);
    cocokkan(tab);
    expect(teks(hitung(bar)), teks(tab));
  });

  test('500 bar terakhir sama dengan 1.300 bar (S/R, Fibo, pola)', () {
    final beda = <String>[];
    for (var seed = 0; seed < 100; seed++) {
      final semua = jalan(jumlahBarChart, seed);
      // Beberapa tanggal acuan berbeda per deret.
      for (final mundur in const [0, 1, 7, 33, 100]) {
        final akhir = semua.length - mundur;
        final panjang = semua.sublist(0, akhir);
        final pendek = semua.sublist(akhir - jumlahBarAmbilAnalisaB, akhir);
        if (teks(hitung(panjang)) != teks(hitung(pendek))) {
          beda.add('seed $seed mundur $mundur');
        }
      }
    }
    expect(beda, isEmpty);
  });

  test('data kurang: "-" beserta alasan', () {
    final h = hitung(jalan(40, 1));
    final p = petakanTeknikalB(h);
    expect(p.status, FreshnessStatus.sebagian);
    expect(p.fibo.alasan, 'data kurang, 40 dari 60 bar');
    expect(p.fibo.data, isNull);
    expect(p.bentukHarga.alasan, 'data kurang, 40 dari 60 bar');
    expect(p.sr.tersedia, isTrue);
    expect(p.candlestick.tersedia, isTrue);
    expect(teks(h), contains('- Fibonacci: - (data kurang, 40 dari 60 bar).'));
  });

  test('tanpa bar: semua "-"', () {
    final h = hitungTeknikalSaham('UJI', const [], DateTime.utc(2026, 12, 16));
    final p = petakanTeknikalB(h);
    expect(p.status, FreshnessStatus.kosong);
    expect(ringkasanTeknikalB(p), '-');
  });

  test('galat kategori: "-" beserta pesannya', () {
    final h = hitung(jalan(200, 3));
    final rusak = HasilTeknikalSaham(
      kode: h.kode,
      tanggalBarTerakhir: h.tanggalBarTerakhir,
      status: FreshnessStatus.sebagian,
      hasil: {
        ...h.hasil,
        KategoriTeknikal.srPivot: const Galat(
          KategoriTeknikal.srPivot,
          pesan: galatTakTerduga,
        ),
      },
      bar: h.bar,
    );
    final p = petakanTeknikalB(rusak);
    expect(p.sr.alasan, galatTakTerduga);
    expect(p.sr.data, isNull);
    expect(p.fibo.tersedia, isTrue);
  });

  test('basi: datanya tetap dipakai, status diteruskan', () {
    final bar = jalan(200, 3);
    final h = hitungTeknikalSaham(
      'UJI',
      bar,
      bar.last.tradeDate.add(const Duration(days: 14)),
    );
    final p = petakanTeknikalB(h);
    expect(p.status, FreshnessStatus.basi);
    expect(p.sr.tersedia, isTrue);
  });

  test('dimatikan: semua "-" walau hitungannya ada', () {
    final bar = jalan(200, 3);
    final h = hitungTeknikalSaham(
      'UJI',
      bar,
      bar.last.tradeDate,
      dimatikan: true,
    );
    final p = petakanTeknikalB(h);
    expect(p.status, FreshnessStatus.dimatikan);
    expect(p.sr.alasan, 'dimatikan');
    expect(p.fibo.alasan, 'dimatikan');
    expect(p.bentukHarga.alasan, 'dimatikan');
    expect(p.candlestick.alasan, 'dimatikan');
    expect(ringkasanTeknikalB(p), '-');
  });
}
