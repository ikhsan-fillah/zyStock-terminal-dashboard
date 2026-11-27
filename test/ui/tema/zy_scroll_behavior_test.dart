import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/ui/tema/zy_scroll_behavior.dart';

void main() {
  testWidgets('scrollbar muncul saat digulir lalu hilang saat diam', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        scrollBehavior: ZyScrollBehavior(),
        home: SingleChildScrollView(child: SizedBox(height: 4000)),
      ),
    );
    final bar = find.byType(RawScrollbar);
    expect(bar, isNot(paints..rrect()));

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -200),
    );
    await tester.pump();
    await tester.pump(ZyScrollBehavior.lamaPudar);
    expect(bar, paints..rrect());

    await tester.pump(ZyScrollBehavior.jedaPudar);
    await tester.pumpAndSettle();
    expect(bar, isNot(paints..rrect()));
  });

  for (final (tinggi, lebar) in const [(4000.0, 792.0), (100.0, 800.0)]) {
    testWidgets('isi setinggi $tinggi: lebar isi $lebar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          scrollBehavior: const ZyScrollBehavior(),
          home: SingleChildScrollView(
            child: SizedBox(key: const ValueKey('isi'), height: tinggi),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byKey(const ValueKey('isi'))).width, lebar);
    });
  }

  testWidgets('RuangGulirTetap menyisihkan ruang walau isi pendek', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        scrollBehavior: ZyScrollBehavior(),
        home: RuangGulirTetap(
          child: SingleChildScrollView(
            child: SizedBox(key: ValueKey('isi'), height: 100),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byKey(const ValueKey('isi'))).width, 792);
  });
}
