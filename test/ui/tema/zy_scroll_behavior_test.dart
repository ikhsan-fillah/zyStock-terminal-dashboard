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
}
