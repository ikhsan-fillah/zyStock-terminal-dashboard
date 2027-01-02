import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/features/seluler/data_detail.dart';
import 'package:zystock/features/seluler/grafik_teknikal_hp.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/pelukis_candle.dart';
import 'package:zystock/features/swing/data_swing.dart';
import 'package:zystock/features/teknikal/model_contoh_v2.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';
import 'package:zystock/ui/tema_seluler/tema_seluler.dart';
import 'package:zystock/ui/tema_seluler/warna_seluler.dart';

import 'pasang_seluler.dart';

Future<void> _bukaDetail(WidgetTester tester, String kode) async {
  await pasangSeluler(tester, ukuran: const Size(390, 844));
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(LayarDetailSeluler)))
      .read(sahamTerpilihProvider.notifier)
      .pilih(kode);
  await tester.pumpAndSettle();
}

SwingDetail _swing(StatusSentuh? status) => (
  analisa: SwingAnalisa(
    id: 's1',
    ticker: 'BBCA',
    tanggal: DateTime(2026, 11, 23),
    arah: ArahSwing.naik,
    zonaBawah: 8400,
    zonaAtas: 8600,
    sl: 8150,
    tp1: 9400,
    tp2: 9800,
  ),
  status: status == null
      ? const StatusSwingBelum()
      : StatusSwingAda(
          SwingStatus(
            swingId: 's1',
            ticker: 'BBCA',
            tanggalAcuan: DateTime(2026, 11, 23),
            status: status,
            tp1Tanggal: status == StatusSentuh.tp1Tersentuh
                ? DateTime(2026, 11, 25)
                : null,
          ),
        ),
);

Future<void> _strip(
  WidgetTester tester,
  StatusSentuh? status, {
  bool baru = false,
  double skala = 1,
}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        theme: buatTemaSeluler(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(skala)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: StripSwing(swing: _swing(status), tutup: 9250, baru: baru),
          ),
        ),
      ),
    ),
  );
}

TagSeluler _tag(WidgetTester tester, String teks) => tester.widget<TagSeluler>(
  find.ancestor(of: find.text(teks), matching: find.byType(TagSeluler)),
);

Color _latarKartu(WidgetTester tester) => tester
    .widget<Material>(
      find
          .descendant(
            of: find.byType(StripSwing),
            matching: find.byType(Material),
          )
          .first,
    )
    .color!;

void main() {
  testWidgets('MA50 digambar putih putus-putus, tanpa kunyit (TT4)', (
    tester,
  ) async {
    await _bukaDetail(tester, 'BBCA');
    final cat = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is PelukisCandle,
    );
    final kanvas = TestRecordingCanvas();
    tester.widget<CustomPaint>(cat).painter!.paint(kanvas, tester.getSize(cat));
    final garis = [
      for (final i in kanvas.invocations)
        if (i.invocation.memberName == #drawLine)
          i.invocation.positionalArguments[2] as Paint,
    ];

    // Paint menyimpan angka dalam float32: bandingkan dengan toleransi.
    bool warna(Paint p, Color c) => p.color.toARGB32() == c.toARGB32();
    expect(
      garis.where(
        (p) =>
            warna(p, WarnaSeluler.teks) && (p.strokeWidth - 1.8).abs() < 0.01,
      ),
      isNotEmpty,
    );
    expect(garis.where((p) => warna(p, WarnaSeluler.kunyit)), isEmpty);
  });

  testWidgets('legenda MA50 di kartu chart berwarna teks', (tester) async {
    await _bukaDetail(tester, 'BBCA');
    final teks = find.textContaining(RegExp(r'^MA50 '));
    final baris = find.ancestor(of: teks, matching: find.byType(Row)).first;
    final warna = [
      for (final c in tester.widgetList<Container>(
        find.descendant(of: baris, matching: find.byType(Container)),
      ))
        c.color,
    ];
    expect(warna, [WarnaSeluler.teks, WarnaSeluler.teks]);
  });

  test('Teknikal saham: hanya garis MA50 yang jadi teks (TT4, TT6)', () {
    expect(warnaGarisHp(WarnaContoh.warn, ma50: true), WarnaSeluler.teks);
    expect(warnaGarisHp(WarnaContoh.warn), WarnaSeluler.kunyit);
    expect(
      warnaGarisHp(WarnaContoh.accent, ma50: false),
      WarnaSeluler.lavender,
    );
  });

  test('kartu Teknikal saham: kunyit hanya sinyal MACD dan %D (TT4, TT6)', () {
    Color warna(KategoriTeknikal k) => warnaKartuHp(k, WarnaContoh.warn);
    expect(warna(KategoriTeknikal.bollinger), WarnaSeluler.teks2);
    expect(warna(KategoriTeknikal.volumeAtr), WarnaSeluler.teks2);
    expect(warna(KategoriTeknikal.ma), WarnaSeluler.teks);
    expect(warna(KategoriTeknikal.macd), WarnaSeluler.kunyit);
    expect(warna(KategoriTeknikal.stochRsi), WarnaSeluler.kunyit);
  });

  testWidgets('StripSwing: kartu netral, tanpa tag bila tidak perlu (TT5)', (
    tester,
  ) async {
    await _strip(tester, StatusSentuh.entryTersentuh);
    expect(_latarKartu(tester), WarnaSeluler.permukaan);
    expect(find.text('Analisa swing, 23 Nov'), findsOneWidget);
    expect(find.textContaining('Tinggal '), findsOneWidget);
    expect(find.byType(TagSeluler), findsNothing);
  });

  testWidgets('StripSwing: perlu keputusan ditandai tag kunyit, sekali', (
    tester,
  ) async {
    await _strip(tester, StatusSentuh.slTersentuh);
    expect(_latarKartu(tester), WarnaSeluler.permukaan);
    expect(find.text('Perlu keputusan'), findsOneWidget);
    expect(_tag(tester, 'Perlu keputusan').latar, WarnaSeluler.kunyit);
  });

  testWidgets('StripSwing: TP1 perlu keputusan tetap menulis jarak', (
    tester,
  ) async {
    await _strip(tester, StatusSentuh.tp1Tersentuh);
    expect(find.text('Perlu keputusan'), findsOneWidget);
    expect(find.textContaining('lagi ke TP2'), findsOneWidget);
  });

  testWidgets('StripSwing: analisa baru bertag lavender', (tester) async {
    await _strip(tester, StatusSentuh.menungguEntry, baru: true);
    expect(_tag(tester, 'Baru').latar, WarnaSeluler.lavender);
    expect(find.text('Perlu keputusan'), findsNothing);
  });

  testWidgets('StripSwing: teks 200% di 360x740 tanpa overflow', (
    tester,
  ) async {
    await _strip(tester, StatusSentuh.tp1Tersentuh, baru: true, skala: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('belum ada analisa: tidak ada kartu swing', (tester) async {
    await _bukaDetail(tester, 'BBRI');
    expect(find.byType(StripSwing), findsNothing);
  });
}
