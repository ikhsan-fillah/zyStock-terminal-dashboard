import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/detail/baris_sama_tinggi.dart';

Widget _kotak(String kunci, {double? tinggi}) =>
    Container(key: ValueKey(kunci), height: tinggi, color: Colors.blue);

Future<void> _pasang(
  WidgetTester tester, {
  required List<double?> lebar,
  required List<Widget> anak,
  double minimum = 0,
  double lebarTotal = 1000,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(1200, 800);
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: lebarTotal,
          child: SingleChildScrollView(
            child: BarisSamaTinggi(
              jarak: 6,
              lebar: lebar,
              tinggiMinimum: minimum,
              children: anak,
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('semua anak setinggi anak tertinggi', (tester) async {
    await _pasang(
      tester,
      lebar: const [200, null, 300],
      anak: [_kotak('a', tinggi: 100), _kotak('b', tinggi: 250), _kotak('c')],
    );
    for (final k in ['a', 'b', 'c']) {
      expect(tester.getSize(find.byKey(ValueKey(k))).height, 250, reason: k);
    }
    expect(tester.getSize(find.byType(BarisSamaTinggi)).height, 250);
  });

  testWidgets('lebar tetap dan sisa mengisi, dengan jarak', (tester) async {
    await _pasang(
      tester,
      lebar: const [200, null, 300],
      anak: [_kotak('a'), _kotak('b'), _kotak('c')],
    );
    expect(tester.getSize(find.byKey(const ValueKey('a'))).width, 200);
    expect(tester.getSize(find.byKey(const ValueKey('c'))).width, 300);
    expect(
      tester.getSize(find.byKey(const ValueKey('b'))).width,
      1000 - 500 - 12,
    );
    expect(tester.getTopLeft(find.byKey(const ValueKey('b'))).dx, 206);
    expect(tester.getTopLeft(find.byKey(const ValueKey('c'))).dx, 700);
  });

  testWidgets('tinggi minimum dipakai bila isi lebih pendek', (tester) async {
    await _pasang(
      tester,
      lebar: const [null, 100],
      minimum: 420,
      anak: [_kotak('a', tinggi: 60), _kotak('b', tinggi: 90)],
    );
    expect(tester.getSize(find.byKey(const ValueKey('a'))).height, 420);
  });

  testWidgets('isi lebih tinggi dari minimum tumbuh penuh', (tester) async {
    await _pasang(
      tester,
      lebar: const [null, 100],
      minimum: 420,
      anak: [_kotak('a', tinggi: 700), _kotak('b', tinggi: 90)],
    );
    expect(tester.getSize(find.byKey(const ValueKey('a'))).height, 700);
    expect(tester.getSize(find.byKey(const ValueKey('b'))).height, 700);
  });

  testWidgets('anak dengan LayoutBuilder tidak membuat galat', (tester) async {
    await _pasang(
      tester,
      lebar: const [null, 100],
      anak: [
        LayoutBuilder(
          builder: (_, batas) => SizedBox(height: batas.maxWidth / 10),
        ),
        _kotak('b', tinggi: 30),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byKey(const ValueKey('b'))).height,
      closeTo(89.4, 0.01),
    );
  });
}
