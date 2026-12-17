import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/utama/chart/chart_harga.dart';

Future<void> _pasang(WidgetTester tester, {bool zoom = true}) async {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        hargaRepositoryProvider.overrideWithValue(
          const HargaRepositoryContoh(),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 956,
              child: ChartHarga(
                kode: 'BBCA',
                denganBollinger: true,
                denganZoom: zoom,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _scroll(WidgetTester tester, double dy) async {
  final pusat = tester.getCenter(
    find.byKey(const ValueKey('area-gambar-chart')),
  );
  final p = TestPointer(1, PointerDeviceKind.mouse);
  await tester.sendEventToBinding(p.hover(pusat));
  await tester.sendEventToBinding(p.scroll(Offset(0, dy)));
  await tester.pump();
}

/// Apakah segmen berlabel [label] ditandai terpilih (Semantics selected).
bool _dipilih(WidgetTester tester, String label) {
  final semantik = find.ancestor(
    of: find.text(label),
    matching: find.byType(Semantics),
  );
  return tester
      .widgetList<Semantics>(semantik)
      .any((s) => s.properties.selected == true);
}

String _terlihat(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('teks-hari-terlihat'))).data!;

void main() {
  testWidgets('awal: 90H terpilih dan 90 hari bursa terlihat', (tester) async {
    await _pasang(tester);
    expect(_terlihat(tester), '90 hari bursa terlihat');
    expect(_dipilih(tester, '90H'), isTrue);
    expect(_dipilih(tester, '60H'), isFalse);
    expect(find.text('30H'), findsOneWidget);
    expect(find.text('120H'), findsOneWidget);
  });

  testWidgets('scroll naik menyempitkan; penanda chip hilang (custom)', (
    tester,
  ) async {
    await _pasang(tester);
    await _scroll(tester, -20);
    expect(_terlihat(tester), '77 hari bursa terlihat');
    for (final c in ['30H', '60H', '90H', '120H']) {
      expect(_dipilih(tester, c), isFalse, reason: c);
    }
  });

  testWidgets('klik chip mana pun kembali ke preset', (tester) async {
    await _pasang(tester);
    await _scroll(tester, -20);
    await tester.tap(find.text('60H'));
    await tester.pump();
    expect(_terlihat(tester), '60 hari bursa terlihat');
    expect(_dipilih(tester, '60H'), isTrue);
  });

  testWidgets('zoom berhenti di batas 15 dan 140 hari bursa', (tester) async {
    await _pasang(tester);
    for (var i = 0; i < 30; i++) {
      await _scroll(tester, -20);
    }
    expect(_terlihat(tester), '15 hari bursa terlihat');
    await _scroll(tester, -20);
    expect(_terlihat(tester), '15 hari bursa terlihat');

    for (var i = 0; i < 30; i++) {
      await _scroll(tester, 20);
    }
    expect(_terlihat(tester), '140 hari bursa terlihat');
    await _scroll(tester, 20);
    expect(_terlihat(tester), '140 hari bursa terlihat');
  });

  testWidgets('S/R menyala dan Fibo mati sejak awal; keduanya bisa dibalik', (
    tester,
  ) async {
    await _pasang(tester);
    expect(_dipilih(tester, 'S/R'), isTrue);
    expect(_dipilih(tester, 'Fibo'), isFalse);
    await tester.tap(find.text('Fibo'));
    await tester.pump();
    expect(_dipilih(tester, 'Fibo'), isTrue);
    await tester.tap(find.text('S/R'));
    await tester.pump();
    expect(_dipilih(tester, 'S/R'), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tanpa mode zoom (Utama): tidak ada chip 30H, S/R, atau teks', (
    tester,
  ) async {
    await _pasang(tester, zoom: false);
    expect(find.text('30H'), findsNothing);
    expect(find.text('S/R'), findsNothing);
    expect(find.byKey(const ValueKey('teks-hari-terlihat')), findsNothing);
    expect(find.text('1Y'), findsOneWidget);
  });
}
