import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/features/shell/layar_galeri.dart';
import 'package:zystock/ui/komponen/zy_tag.dart';
import 'package:zystock/ui/tema/zy_scroll_behavior.dart';
import 'package:zystock/ui/tema/zy_theme.dart';

Future<void> _tampilkan(WidgetTester tester, Size ukuran) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: buatTemaZy(),
    scrollBehavior: const ZyScrollBehavior(),
    home: const LayarGaleri(),
  ));
  await tester.pumpAndSettle();
}

void main() {
  for (final ukuran in const [Size(1440, 900), Size(1100, 700)]) {
    testWidgets('galeri tanpa overflow di ${ukuran.width.toInt()}x'
        '${ukuran.height.toInt()}', (tester) async {
      await _tampilkan(tester, ukuran);
      expect(tester.takeException(), isNull);

      // Semua varian tag dan semua status tampil.
      for (final v in ZyTagVarian.values) {
        expect(find.text(v.labelBawaan), findsWidgets, reason: v.name);
      }
      for (final s in FreshnessStatus.values) {
        expect(find.text('${s.ikon} ${s.label}'), findsWidgets,
            reason: s.name);
      }
    });
  }

  testWidgets('tidak ada Scrollbar di galeri', (tester) async {
    await _tampilkan(tester, const Size(1440, 900));
    expect(find.byType(Scrollbar), findsNothing);
  });

  testWidgets('halaman galeri tetap bisa digulir tanpa scrollbar',
      (tester) async {
    await _tampilkan(tester, const Size(1100, 700));
    // Scrollable terluar = halaman galeri (panel "ZyPanel gulir" bersarang).
    final luar = find.byType(Scrollable).first;
    final posisi = tester.state<ScrollableState>(luar).position;
    expect(posisi.maxScrollExtent, greaterThan(0));
    await tester.drag(luar, const Offset(0, -200),
        kind: PointerDeviceKind.mouse);
    await tester.pump();
    expect(posisi.pixels, greaterThan(0));
  });
}
