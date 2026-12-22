import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/teknikal/painter_grafik_v2.dart';
import 'package:zystock/features/teknikal_saham/domain/hitung_teknikal_saham.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';
import 'package:zystock/features/teknikal_saham/tampilan/kartu_kategori.dart';
import 'package:zystock/features/teknikal_saham/tampilan/tag_arah.dart';
import 'package:zystock/features/teknikal_saham/teks/teks_teknikal.dart';

import 'bantu_bar.dart';

List<PriceBar> jalan(int n, int seed) {
  final r = math.Random(seed);
  var harga = 1000.0;
  return [
    for (var i = 0; i < n; i++)
      () {
        final buka = harga;
        harga *= 1 + (r.nextDouble() - 0.48) * 0.04 + 0.01 * math.sin(i / 9);
        return bar(
          i,
          harga,
          open: buka,
          high: math.max(buka, harga) * 1.004,
          low: math.min(buka, harga) * 0.996,
          volume: 500000 + r.nextInt(1000000),
        );
      }(),
  ];
}

HasilTeknikalSaham dasar() {
  final b = jalan(200, 21);
  return hitungTeknikalSaham('UJI', b, b.last.tradeDate);
}

/// Hasil dengan [kategori] diganti [pengganti].
HasilTeknikalSaham ganti(
  HasilTeknikalSaham h,
  KategoriTeknikal kategori,
  HasilKategori pengganti,
) => HasilTeknikalSaham(
  kode: h.kode,
  tanggalBarTerakhir: h.tanggalBarTerakhir,
  status: h.status,
  hasil: {...h.hasil, kategori: pengganti},
  bar: h.bar,
);

Widget bungkus(Widget anak, {double lebar = 420}) => MaterialApp(
  home: Scaffold(
    body: SingleChildScrollView(
      child: SizedBox(width: lebar, child: anak),
    ),
  ),
);

final Finder painterV2 = find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is PainterGrafikV2,
);

void main() {
  final h = dasar();

  testWidgets(
    'Cocok: judul, tag arah, chart, baris label-nilai, catatan kaki',
    (tester) async {
      await tester.pumpWidget(
        bungkus(KartuKategori(hasil: h, kategori: KategoriTeknikal.stochRsi)),
      );
      expect(find.text('STOCH RSI 14·14·3·3'), findsOneWidget);
      expect(find.byType(TagArah), findsWidgets);
      expect(find.text('%K'), findsWidgets);
      expect(find.text(catatanKaki(KategoriTeknikal.stochRsi)), findsOneWidget);
      // Chart digambar painter v2 yang sama dengan tab edukasi.
      expect(painterV2, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Cocok: kondisi pola menampilkan keyakinan, syarat, dan wajib', (
    tester,
  ) async {
    final b = jalan(150, 5);
    final akhir = b.last;
    b[b.length - 1] = bar(
      b.length - 1,
      akhir.open! + 0.1,
      open: akhir.open,
      high: akhir.open! + 10,
      low: akhir.open! - 10,
      volume: 1000,
    );
    final hasil = hitungTeknikalSaham('UJI', b, b.last.tradeDate);
    await tester.pumpWidget(
      bungkus(
        KartuKategori(hasil: hasil, kategori: KategoriTeknikal.candlestick),
      ),
    );
    final cocok = hasil.hasil[KategoriTeknikal.candlestick]! as Cocok;
    final pertama = cocok.kondisi.first;
    expect(find.text(judulKondisi(pertama.jenis)), findsOneWidget);
    expect(find.text('Keyakinan tinggi'), findsWidgets);
    final syarat = pertama.syarat.first;
    expect(
      find.textContaining(
        '${syarat.terpenuhi ? '\u2713' : '\u2717'} ${teksSyarat(syarat.kunci)}',
      ),
      findsWidgets,
    );
    expect(find.textContaining('(wajib)'), findsWidgets);
  });

  testWidgets('TidakAda: kalimat "tidak ada" dan chart polos', (tester) async {
    final hasil = ganti(
      h,
      KategoriTeknikal.fibo,
      const TidakAda(KategoriTeknikal.fibo),
    );
    await tester.pumpWidget(
      bungkus(KartuKategori(hasil: hasil, kategori: KategoriTeknikal.fibo)),
    );
    expect(find.text(kalimatTidakAda(KategoriTeknikal.fibo)), findsOneWidget);
    expect(find.text('TIDAK ADA'), findsOneWidget);
    expect(find.byType(TagArah), findsNothing);
    expect(painterV2, findsOneWidget);
  });

  testWidgets('DataKurang: "n dari m bar", nilai "-", tanpa chart', (
    tester,
  ) async {
    final b = jalan(40, 7);
    final hasil = hitungTeknikalSaham('UJI', b, b.last.tradeDate);
    await tester.pumpWidget(
      bungkus(KartuKategori(hasil: hasil, kategori: KategoriTeknikal.ma)),
    );
    expect(find.text('Data kurang: 40 dari 50 bar.'), findsOneWidget);
    expect(find.text('DATA KURANG'), findsOneWidget);
    expect(find.text('-'), findsOneWidget);
    expect(painterV2, findsNothing);
  });

  testWidgets('Galat: kalimat dalam kartu kosong', (tester) async {
    final hasil = ganti(
      h,
      KategoriTeknikal.macd,
      const Galat(KategoriTeknikal.macd, pesan: galatTakTerduga),
    );
    await tester.pumpWidget(
      bungkus(KartuKategori(hasil: hasil, kategori: KategoriTeknikal.macd)),
    );
    expect(
      find.text('Tidak bisa dihitung: perhitungan kategori ini gagal.'),
      findsOneWidget,
    );
    expect(find.text('KOSONG'), findsOneWidget);
    expect(painterV2, findsNothing);
  });

  testWidgets('basi: diredupkan dan menulis tanggal hitung', (tester) async {
    await tester.pumpWidget(
      bungkus(
        KartuKategori(
          hasil: h,
          kategori: KategoriTeknikal.ma,
          tanggalHitung: DateTime.utc(2026, 11, 25),
          diredupkan: true,
        ),
      ),
    );
    expect(find.text('Dihitung dari bar 25 Nov'), findsOneWidget);
    final opasitas = tester.widget<Opacity>(find.byType(Opacity));
    expect(opasitas.opacity, lessThan(1));
  });

  testWidgets('kartu Bentuk harga memuat catatan daftar belum lengkap', (
    tester,
  ) async {
    await tester.pumpWidget(
      bungkus(KartuKategori(hasil: h, kategori: KategoriTeknikal.bentukHarga)),
    );
    expect(find.text(catatanBentukBelumLengkap), findsOneWidget);
  });

  testWidgets('tiap kategori tampil tanpa overflow di 420 dan 300 px', (
    tester,
  ) async {
    for (final lebar in [420.0, 300.0]) {
      for (final k in KategoriTeknikal.values) {
        await tester.pumpWidget(
          bungkus(
            KartuKategori(hasil: h, kategori: k),
            lebar: lebar,
          ),
        );
        expect(tester.takeException(), isNull, reason: '${k.name} @$lebar');
      }
    }
  });

  testWidgets('Semantics: label kartu memuat judul dan arah', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      bungkus(KartuKategori(hasil: h, kategori: KategoriTeknikal.macd)),
    );
    final cocok = h.hasil[KategoriTeknikal.macd]! as Cocok;
    expect(
      find.bySemanticsLabel(
        RegExp('MACD 12·26·9, ${RegExp.escape(teksArah(cocok.arahKategori))}'),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });
}
