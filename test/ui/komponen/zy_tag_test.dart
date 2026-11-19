import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/ui/komponen/zy_status_tag.dart';
import 'package:zystock/ui/komponen/zy_tag.dart';
import 'package:zystock/ui/tema/zy_colors.dart';

Widget _bungkus(Widget anak) =>
    MaterialApp(home: Scaffold(body: Center(child: anak)));

void main() {
  testWidgets('setiap varian tag menampilkan teks bawaannya', (tester) async {
    for (final v in ZyTagVarian.values) {
      await tester.pumpWidget(_bungkus(ZyTag(v)));
      expect(find.text(v.labelBawaan), findsOneWidget, reason: v.name);
    }
  });

  testWidgets('tinggi tag 16 px', (tester) async {
    await tester.pumpWidget(_bungkus(const ZyTag(ZyTagVarian.segar)));
    expect(tester.getSize(find.byType(ZyTag)).height, 16);
  });

  testWidgets('warna teks tag segar sesuai palet', (tester) async {
    await tester.pumpWidget(_bungkus(const ZyTag(ZyTagVarian.segar)));
    final teks = tester.widget<Text>(find.text('SEGAR'));
    expect(teks.style?.color, ZyColors.tagSegarFg);
  });

  testWidgets('belumDinilai memakai tanda tanya di teks', (tester) async {
    await tester.pumpWidget(_bungkus(const ZyTag(ZyTagVarian.belumDinilai)));
    expect(find.text('? BELUM DINILAI'), findsOneWidget);
  });

  testWidgets('ZyStatusTag: ikon bentuk plus label untuk tiap status',
      (tester) async {
    for (final s in FreshnessStatus.values) {
      await tester.pumpWidget(_bungkus(ZyStatusTag(s)));
      expect(find.text('${s.ikon} ${s.label}'), findsOneWidget,
          reason: s.name);
    }
  });

  test('pemetaan status ke varian tidak kembar untuk status berbeda makna', () {
    expect(ZyStatusTag.varianUntuk(FreshnessStatus.segar), ZyTagVarian.segar);
    expect(ZyStatusTag.varianUntuk(FreshnessStatus.basi), ZyTagVarian.basi);
    expect(ZyStatusTag.varianUntuk(FreshnessStatus.dimatikan),
        ZyTagVarian.dimatikan);
  });
}
