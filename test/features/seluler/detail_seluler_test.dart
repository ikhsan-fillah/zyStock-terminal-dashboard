import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/core/seluler/detail_saham.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/seluler/data_detail.dart';
import 'package:zystock/features/seluler/data_ihsg_seluler.dart';
import 'package:zystock/features/seluler/grafik_candle.dart';
import 'package:zystock/features/seluler/layar_chart_penuh.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/lembar_cari.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';
import 'package:zystock/ui/tema_seluler/tema_seluler.dart';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:zystock/features/utama/chart/data_chart_siang.dart';

import 'pasang_seluler.dart';
import 'tiruan_seluler.dart';

const _ukuran = [Size(360, 800), Size(412, 915)];
const _skala = [1.0, 1.3, 2.0];

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LayarDetailSeluler)));

/// Membuka tab Detail dengan saham [kode].
Future<ProviderContainer> _buka(
  WidgetTester tester, {
  String kode = 'BBCA',
  Size ukuran = const Size(412, 915),
  double skala = 1,
  List<Override> overrides = const [],
}) async {
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skala,
    overrides: overrides,
  );
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  final wadah = _wadah(tester);
  wadah.read(sahamTerpilihProvider.notifier).pilih(kode);
  await tester.pumpAndSettle();
  return wadah;
}

Future<void> _tampilkan(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    150,
    scrollable: find.byType(Scrollable).first,
    maxScrolls: 200, // MT1, MF1: layar Detail lebih panjang.
  );
  // Di tengah layar: tidak tertutup kepala kecil di atas maupun dock.
  await Scrollable.ensureVisible(tester.element(f), alignment: 0.5);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('kepala, chart, dan label pembaca layar', (tester) async {
    await _buka(tester);
    expect(find.text('BBCA'), findsWidgets);
    expect(find.textContaining('Nama emiten'), findsNothing); // JS5
    expect(find.byType(GrafikCandle), findsOneWidget);
    expect(find.text('Candle harian, 60 bar'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(r'^BBCA, tutup [\d.]+, (naik|turun|tetap) .* persen, data '),
      ),
      findsOneWidget,
    );
    // HP hanya membaca (K3).
    expect(find.textContaining('Tambah'), findsNothing);
    // Disembunyikan sampai A7 dan A8.
    expect(find.text('Teknikal ringkas'), findsNothing);
    expect(find.text('Lebih dalam'), findsNothing);
  });

  testWidgets('IHSG bisa dibuka di Detail', (tester) async {
    await _buka(tester, kode: kodeIhsgYahoo);
    expect(find.text('Indeks Harga Saham Gabungan'), findsOneWidget);
    expect(find.byType(GrafikCandle), findsOneWidget);
  });

  testWidgets('geser, cubit, tekan lama, ketuk dua kali', (tester) async {
    final wadah = await _buka(tester);
    await _tampilkan(tester, find.byType(GrafikCandle));
    final tengah = tester.getCenter(find.byType(GrafikCandle));
    JendelaChart jendela() => wadah.read(jendelaDetailProvider);

    // SC1: satu jari mendatar menyusur, bukan menggeser chart.
    await tester.timedDrag(
      find.byType(GrafikCandle),
      const Offset(160, 0),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
    expect(jendela(), const JendelaChart());

    // Geser tegak di atas chart tetap menggulir halaman, bukan chart.
    final geser = jendela().geser;
    final sebelum = tester.getTopLeft(find.byType(GrafikCandle)).dy;
    await tester.timedDrag(
      find.byType(GrafikCandle),
      const Offset(0, 120),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
    expect(jendela().geser, geser);
    expect(
      tester.getTopLeft(find.byType(GrafikCandle)).dy,
      greaterThan(sebelum),
    );
    await _tampilkan(tester, find.byType(GrafikCandle));

    // Cubit melebar: candle lebih sedikit.
    final a = await tester.startGesture(
      tengah - const Offset(30, 0),
      pointer: 1,
    );
    final b = await tester.startGesture(
      tengah + const Offset(30, 0),
      pointer: 2,
    );
    for (var i = 0; i < 6; i++) {
      await a.moveBy(const Offset(-12, 0));
      await b.moveBy(const Offset(12, 0));
      await tester.pump();
    }
    await a.up();
    await b.up();
    await tester.pumpAndSettle();
    expect(jendela().lebar, lessThan(60));

    // Ketuk dua kali kembali ke awal.
    await tester.tapAt(tengah);
    await tester.pump(kDoubleTapMinTime);
    await tester.tapAt(tengah);
    await tester.pumpAndSettle();
    expect(jendela(), const JendelaChart());

    // Tekan lama lalu geser: garis silang mengikuti, hilang saat dilepas.
    final g = await tester.startGesture(tengah);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    final pertama = wadah.read(silangDetailProvider);
    expect(pertama, isNotNull);
    await g.moveBy(const Offset(-80, 0));
    await tester.pump();
    expect(wadah.read(silangDetailProvider), lessThan(pertama!));
    await g.up();
    await tester.pumpAndSettle();
    expect(wadah.read(silangDetailProvider), isNull);
    expect(jendela(), const JendelaChart(), reason: 'silang tidak menggeser');
  });

  testWidgets('muat bertahap: 250 lalu 500, tidak beruntun', (tester) async {
    // MC4: muat bertahap hanya jalan bila riwayat panjang gagal.
    final wadah = await _buka(
      tester,
      overrides: [
        dataChartSiangProvider.overrideWith(
          (ref, kode) => throw StateError('riwayat panjang gagal'),
        ),
      ],
    );
    expect(wadah.read(dataDetailProvider('BBCA')).value!.diminta, 250);
    wadah
        .read(jendelaDetailProvider.notifier)
        .atur(const JendelaChart(geser: 185));
    await tester.pumpAndSettle();
    expect(wadah.read(jumlahBarDetailProvider)['BBCA'], 500);
    expect(wadah.read(dataDetailProvider('BBCA')).value!.diminta, 500);
    // Jendela tetap menunjuk bar yang sama dihitung dari kanan.
    expect(wadah.read(jendelaDetailProvider).geser, 185);
  });

  testWidgets('semua indikator menyala tanpa overflow', (tester) async {
    for (final ukuran in _ukuran) {
      for (final skala in _skala) {
        await _buka(tester, ukuran: ukuran, skala: skala);
        for (final nama in ['Bollinger', 'MACD', 'Stoch RSI', 'S/R']) {
          final tombol = find.bySemanticsLabel(nama);
          await _tampilkan(tester, tombol);
          await tester.tap(tombol);
          await tester.pumpAndSettle();
        }
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, -4000),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$ukuran x$skala');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('lembar cari menolak kode salah dan hanya memilih', (
    tester,
  ) async {
    final wadah = await _buka(tester);
    await tester.tap(find.bySemanticsLabel('Ganti saham'));
    await tester.pumpAndSettle();
    expect(find.byType(LembarCari), findsOneWidget);
    expect(find.text('Disematkan'), findsOneWidget);
    expect(find.textContaining('Tambah'), findsNothing);

    final kolom = find.byType(TextField);
    for (final salah in ['AB1', 'ABCDE', 'B-CA']) {
      await tester.enterText(kolom, salah);
      await tester.pump();
      expect(find.text(pesanKodeTidakValid), findsOneWidget, reason: salah);
    }
    await tester.enterText(kolom, 'BB');
    await tester.pump();
    expect(find.text(pesanKodeTidakValid), findsNothing);
    expect(find.text('Watchlist, cocok dengan "BB"'), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text(pesanKodeTidakValid), findsOneWidget);
    expect(find.byType(LembarCari), findsOneWidget);

    await tester.enterText(kolom, 'ihsg');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.byType(LembarCari), findsNothing);
    expect(wadah.read(sahamTerpilihProvider), kodeIhsgYahoo);
  });

  testWidgets('kode tanpa data harga ditolak', (tester) async {
    await pasangSeluler(
      tester,
      overrides: [
        hargaRepositoryProvider.overrideWithValue(HargaTiruan(bar: [])),
      ],
    );
    await tester.tap(tombolTab('Detail'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Ganti saham'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ZZZZ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text(pesanTidakAdaData('ZZZZ')), findsOneWidget);
  });

  testWidgets('lembar cari tanpa overflow pada teks besar', (tester) async {
    for (final skala in _skala) {
      await _buka(tester, ukuran: const Size(360, 800), skala: skala);
      await tester.tap(find.bySemanticsLabel('Ganti saham'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'x$skala');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('kepala: lima status tanpa overflow; null menjadi -', (
    tester,
  ) async {
    for (final ukuran in _ukuran) {
      for (final skala in _skala) {
        tester.view.physicalSize = ukuran;
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = skala;
        for (final status in FreshnessStatus.values) {
          final kosong = status == FreshnessStatus.kosong;
          await tester.pumpWidget(
            ProviderScope(
              child: MaterialApp(
                theme: buatTemaSeluler(),
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: KepalaSaham(
                      kode: 'BBCA',
                      ringkasan: RingkasanIhsg(
                        status: status,
                        tanggal: kosong ? null : jumat,
                        tutup: kosong ? null : 12550,
                        selisih: kosong ? null : -1250,
                        persen: kosong ? null : -9.07,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          expect(find.text(namaStatus(status)), findsOneWidget);
          if (kosong) {
            expect(find.text('-'), findsWidgets);
            expect(find.text('Tanggal data -'), findsOneWidget);
          }
          expect(tester.takeException(), isNull, reason: '$status x$skala');
        }
      }
    }
    tester.view.reset();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });

  testWidgets('layar penuh: miring dan tegak tanpa overflow', (tester) async {
    for (final ukuran in const [
      Size(844, 390),
      Size(800, 360),
      Size(360, 800),
    ]) {
      for (final skala in _skala) {
        final wadah = await _buka(tester, ukuran: ukuran, skala: skala);
        final tombol = find.bySemanticsLabel('Chart layar penuh');
        await _tampilkan(tester, tombol);
        await tester.tap(tombol);
        await tester.pumpAndSettle();
        expect(find.byType(LayarChartPenuh), findsOneWidget);
        // MC1: tombol sama dengan kartu; baris tombol digeser ke samping.
        for (final nama in ['MACD', 'Stoch RSI', '1T']) {
          await tester.ensureVisible(find.bySemanticsLabel(nama).last);
          await tester.pumpAndSettle();
          await tester.tap(find.bySemanticsLabel(nama).last);
          await tester.pumpAndSettle();
        }
        // MC3: layar penuh punya jendela sendiri.
        expect(wadah.read(jendelaPenuhProvider).lebar, 250);
        expect(tester.takeException(), isNull, reason: '$ukuran x$skala');
        await tester.tap(find.bySemanticsLabel('Tutup chart layar penuh'));
        await tester.pumpAndSettle();
        expect(find.byType(LayarChartPenuh), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    }
  });
}
