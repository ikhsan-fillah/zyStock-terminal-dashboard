import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/ui/komponen/zy_change_text.dart';
import 'package:zystock/ui/tema/zy_colors.dart';

Widget _bungkus(Widget anak) =>
    MaterialApp(home: Scaffold(body: Center(child: anak)));

void main() {
  group('ZyArah.dari', () {
    test('positif, negatif, nol, null', () {
      expect(ZyArah.dari(1.2), ZyArah.naik);
      expect(ZyArah.dari(-0.01), ZyArah.turun);
      expect(ZyArah.dari(0), ZyArah.nol);
      expect(ZyArah.dari(null), ZyArah.kosong);
      expect(ZyArah.dari(double.nan), ZyArah.kosong);
    });
  });

  testWidgets('naik: simbol ▲, tanda +, hijau', (tester) async {
    await tester.pumpWidget(_bungkus(
        const ZyChangeText(arah: ZyArah.naik, besaran: '1,25%')));
    final teks = tester.widget<Text>(find.byType(Text));
    expect(teks.data, '▲ +1,25%');
    expect(teks.style?.color, ZyColors.up);
  });

  testWidgets('turun: simbol ▼, minus sebenarnya U+2212, merah',
      (tester) async {
    await tester.pumpWidget(_bungkus(
        const ZyChangeText(arah: ZyArah.turun, besaran: '0,80%')));
    final teks = tester.widget<Text>(find.byType(Text));
    expect(teks.data, '▼ −0,80%');
    expect(teks.data, isNot(contains('-')));
    expect(teks.style?.color, ZyColors.down);
  });

  testWidgets('nol sungguhan: ◆ abu, tanpa tanda', (tester) async {
    await tester.pumpWidget(_bungkus(
        const ZyChangeText(arah: ZyArah.nol, besaran: '0,00%')));
    final teks = tester.widget<Text>(find.byType(Text));
    expect(teks.data, '◆ 0,00%');
    expect(teks.style?.color, ZyColors.dim);
  });

  testWidgets('tidak ada data: "-", bukan 0', (tester) async {
    await tester.pumpWidget(
        _bungkus(const ZyChangeText(arah: ZyArah.kosong)));
    final teks = tester.widget<Text>(find.byType(Text));
    expect(teks.data, '-');
  });

  testWidgets('Semantics menyebut arah dengan kata', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_bungkus(
        const ZyChangeText(arah: ZyArah.turun, besaran: '0,80%')));
    expect(find.bySemanticsLabel('turun 0,80%'), findsOneWidget);
    handle.dispose();
  });
}
