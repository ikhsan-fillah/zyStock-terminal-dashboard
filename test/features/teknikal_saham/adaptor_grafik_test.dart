import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/indikator/indikator.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/teknikal/logika_teknikal.dart';
import 'package:zystock/features/teknikal_saham/adaptor/adaptor_grafik.dart';
import 'package:zystock/features/teknikal_saham/domain/bantu_deret.dart';
import 'package:zystock/features/teknikal_saham/domain/hitung_teknikal_saham.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';

import 'bantu_bar.dart';

List<PriceBar> jalan(int n, int seed, {double awal = 1000}) {
  final r = math.Random(seed);
  var harga = awal;
  return [
    for (var i = 0; i < n; i++)
      () {
        final buka = harga;
        harga *= 1 + (r.nextDouble() - 0.48) * 0.04 + 0.01 * math.sin(i / 9);
        return bar(
          i,
          harga,
          open: buka,
          high: math.max(buka, harga) * (1 + r.nextDouble() * 0.01),
          low: math.min(buka, harga) * (1 - r.nextDouble() * 0.01),
          volume: 500000 + r.nextInt(1000000),
        );
      }(),
  ];
}

HasilTeknikalSaham hitung(List<PriceBar> b) =>
    hitungTeknikalSaham('UJI', b, b.last.tradeDate);

void main() {
  final b = jalan(200, 11);
  final h = hitung(b);
  final tutup = tutupDari(h.bar);

  test('jumlah bar: 60, Candlestick 30', () {
    for (final k in KategoriTeknikal.values) {
      final g = adaptorGrafik(h, k)!;
      expect(
        g.grafik.bar.length,
        k == KategoriTeknikal.candlestick ? 30 : 60,
        reason: k.name,
      );
      expect(g.grafik.bar.last.c, h.bar.last.close);
    }
    final c = adaptorGrafik(h, KategoriTeknikal.candlestick)!;
    final m = adaptorGrafik(h, KategoriTeknikal.ma)!;
    expect(c.grafik.tinggiHarga, greaterThan(m.grafik.tinggiHarga));
  });

  test('rentang harga mengisi grafik dengan ruang 6% di atas dan bawah', () {
    for (final k in KategoriTeknikal.values) {
      final g = adaptorGrafik(h, k)!.grafik;
      final skala = SkalaHargaLog(
        skalaLog: g.skalaLog,
        tengahLog: g.tengahLog,
        atas: 0,
        tinggi: g.tinggiHarga,
      );
      final atas = g.bar.map((e) => e.h).reduce(math.max);
      final bawah = g.bar.map((e) => e.l).reduce(math.min);
      final yAtas = skala.y(atas), yBawah = skala.y(bawah);
      expect(yAtas / g.tinggiHarga, greaterThanOrEqualTo(0.06 - 1e-9));
      expect(yBawah / g.tinggiHarga, lessThanOrEqualTo(0.94 + 1e-9));
    }
    // Kartu polos (tanpa garis indikator): tepat 6%.
    final g = adaptorGrafik(h, KategoriTeknikal.candlestick)!.grafik;
    final skala = SkalaHargaLog(
      skalaLog: g.skalaLog,
      tengahLog: g.tengahLog,
      atas: 0,
      tinggi: g.tinggiHarga,
    );
    final atas = g.bar.map((e) => e.h).reduce(math.max);
    expect(skala.y(atas) / g.tinggiHarga, closeTo(0.06, 1e-9));
  });

  test(
    'Stoch RSI: panelBawah dengan %K dan %D hasil hitung app, plus volume',
    () {
      final g = adaptorGrafik(h, KategoriTeknikal.stochRsi)!;
      final st = stochRsi(tutup);
      expect(g.grafik.panelBawah, isNotNull);
      expect(g.grafik.panelBawah!.judul, 'Stoch RSI');
      expect(g.grafik.tinggiVolume, greaterThan(0));
      expect(g.deret.panel[0], st.k.sublist(tutup.length - 60));
      expect(g.deret.panel[1], st.d.sublist(tutup.length - 60));
      expect(g.grafik.panelBawah!.acuanGaris.map((a) => a.nilai), [80, 20]);
    },
  );

  test('MACD: garis dan sinyal hasil hitung app', () {
    final g = adaptorGrafik(h, KategoriTeknikal.macd)!;
    final m = macd(tutup);
    expect(g.deret.panel[0], m.garis.sublist(tutup.length - 60));
    expect(g.deret.panel[1], m.sinyal.sublist(tutup.length - 60));
    final p = g.grafik.panelBawah!;
    expect(p.min, lessThan(0));
    expect(p.maks, greaterThan(0));
  });

  test('MA dan Bollinger: garis dan pita dari fungsi app', () {
    final ma = adaptorGrafik(h, KategoriTeknikal.ma)!;
    expect(ma.deret.garis[0], sma(tutup, 20).sublist(tutup.length - 60));
    expect(ma.deret.garis[1], sma(tutup, 50).sublist(tutup.length - 60));
    final bb = adaptorGrafik(h, KategoriTeknikal.bollinger)!;
    final ref = bollinger(tutup);
    expect(bb.deret.pitaAtas, ref.atas.sublist(tutup.length - 60));
    expect(bb.deret.pitaBawah, ref.bawah.sublist(tutup.length - 60));
    expect(bb.grafik.pita, isNotNull);
  });

  test('Volume: blok volume dengan rata-rata 20 bar', () {
    final g = adaptorGrafik(h, KategoriTeknikal.volumeAtr)!;
    expect(g.grafik.tinggiVolume, greaterThan(0));
    final v = h.bar.last.volume!.toDouble();
    expect(g.grafik.bar.last.v, v);
    final rata =
        h.bar
            .sublist(h.bar.length - 20)
            .fold<double>(0, (a, e) => a + e.volume!) /
        20;
    expect(g.deret.garisVolume!.last, closeTo(rata, 1e-6));
  });

  test('kartu tanpa nilai tidak bergambar: DataKurang dan Galat', () {
    final pendek = hitung(jalan(40, 3));
    expect(adaptorGrafik(pendek, KategoriTeknikal.ma), isNull);
    final datar = hitung(dariTutup(List.filled(130, 100.0)));
    final galat = datar.hasil.entries.firstWhere((e) => e.value is Galat);
    expect(adaptorGrafik(datar, galat.key), isNull);
  });

  test('semua kategori bergambar untuk saham normal; hanya anotasi hasil', () {
    for (final k in KategoriTeknikal.values) {
      expect(adaptorGrafik(h, k), isNotNull, reason: k.name);
    }
  });

  test('level di luar rentang tidak digambar dan dihitung', () {
    // Harga naik tajam: level support lama jauh di bawah rentang 60 bar.
    final naik = <PriceBar>[
      for (var i = 0; i < 200; i++)
        bar(
          i,
          i < 100 ? 100 + (i % 7).toDouble() : 100 + (i - 100) * 3.0,
          volume: 1000,
        ),
    ];
    final hasil = hitung(naik);
    for (final k in [KategoriTeknikal.srPivot, KategoriTeknikal.fibo]) {
      final g = adaptorGrafik(hasil, k);
      if (g == null) continue;
      final lo = g.grafik.bar.map((e) => e.l).reduce(math.min);
      final hi = g.grafik.bar.map((e) => e.h).reduce(math.max);
      for (final l in g.grafik.garisLevel) {
        expect(l.harga, inInclusiveRange(lo, hi));
      }
      final kondisi = hasil.hasil[k];
      if (kondisi is Cocok) {
        final total = kondisi.kondisi.fold<int>(
          0,
          (a, e) => a + e.overlay.level.length,
        );
        expect(g.grafik.garisLevel.length + g.levelDiLuar, total);
      }
    }
    expect(teksLevelDiLuar(0), isNull);
    expect(teksLevelDiLuar(1), '1 level di luar tampilan');
    expect(teksLevelDiLuar(2), '2 level di luar tampilan');
  });

  test('model grafik dibuat dari kode, tanpa parser JSON', () {
    final g = adaptorGrafik(h, KategoriTeknikal.stochRsi)!;
    expect(g.grafik.barPemanasan, isEmpty);
    expect(g.grafik.garis, isEmpty);
    expect(g.legenda.map((l) => l.teks), ['%K', '%D']);
  });
}
