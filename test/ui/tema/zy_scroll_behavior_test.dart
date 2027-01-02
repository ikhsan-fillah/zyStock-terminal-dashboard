// Aturan h (PUTUSAN Ikhsan 24 Des 2026): scrollbar tegak hanya bila isi
// melebihi tinggi.
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/ui/tema/zy_scroll_behavior.dart';

Future<ScrollController> _pasang(
  WidgetTester tester,
  double tinggiIsi, {
  Axis arah = Axis.vertical,
}) async {
  final c = ScrollController();
  addTearDown(c.dispose);
  await tester.pumpWidget(
    MaterialApp(
      scrollBehavior: const ZyScrollBehavior(),
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 200,
          height: 200,
          child: SingleChildScrollView(
            controller: c,
            scrollDirection: arah,
            child: SizedBox(
              width: arah == Axis.vertical ? 200 : tinggiIsi,
              height: arah == Axis.vertical ? tinggiIsi : 200,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return c;
}

final _bilah = find.byType(RawScrollbar);

void main() {
  final desktop = TargetPlatformVariant.only(TargetPlatform.windows);

  testWidgets('isi banyak: bilah terlihat tanpa digulir dan bisa ditarik', (
    tester,
  ) async {
    final c = await _pasang(tester, 1000);
    expect(_bilah, paints..rrect());
    await tester.dragFrom(
      const Offset(196, 10),
      const Offset(0, 60),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    // Menarik bilah ke bawah menggulir ke bawah.
    expect(c.offset, greaterThan(100));
  }, variant: desktop);

  testWidgets('isi sedikit: tanpa bilah dan tidak bisa digulir', (
    tester,
  ) async {
    final c = await _pasang(tester, 150);
    expect(_bilah, isNot(paints..rrect()));
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -80));
    await tester.pumpAndSettle();
    expect(c.offset, 0);
  }, variant: desktop);

  testWidgets('bilah punya ruang sendiri, hanya bila isinya melebihi tinggi', (
    tester,
  ) async {
    double lebarIsi() => tester
        .getSize(
          find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(SizedBox),
          ),
        )
        .width;
    await _pasang(tester, 150);
    expect(lebarIsi(), 200);
    await _pasang(tester, 1000);
    expect(lebarIsi(), 200 - ZyScrollBehavior.ruang);
  }, variant: desktop);

  testWidgets('gulir mendatar tetap tanpa bilah', (tester) async {
    await _pasang(tester, 1000, arah: Axis.horizontal);
    expect(_bilah, findsNothing);
  }, variant: desktop);
}
