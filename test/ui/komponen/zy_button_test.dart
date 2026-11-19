import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/ui/komponen/zy_button.dart';
import 'package:zystock/ui/komponen/zy_icon_button.dart';
import 'package:zystock/ui/komponen/zy_toggle_group.dart';
import 'package:zystock/ui/tema/zy_colors.dart';

Widget _bungkus(Widget anak) =>
    MaterialApp(home: Scaffold(body: Center(child: anak)));

/// Cari DecoratedBox foreground yang menggambar cincin fokus aksen 2 px.
bool _adaCincinFokus(WidgetTester tester) {
  return tester
      .widgetList<DecoratedBox>(find.byType(DecoratedBox))
      .where((d) => d.position == DecorationPosition.foreground)
      .any((d) {
    final dekor = d.decoration;
    if (dekor is! BoxDecoration) return false;
    final border = dekor.border;
    return border is Border &&
        border.top.color == ZyColors.accent &&
        border.top.width == 2;
  });
}

void main() {
  testWidgets('lebar tombol mengikuti isi, tidak melebar', (tester) async {
    await tester.pumpWidget(
        _bungkus(Column(children: [ZyButton(label: 'Ok', onPressed: () {})])));
    expect(tester.getSize(find.byType(ZyButton)).width, lessThan(100));
  });

  testWidgets('fokus keyboard menampilkan cincin aksen 2 px dan Enter menekan',
      (tester) async {
    var ditekan = 0;
    await tester.pumpWidget(
        _bungkus(ZyButton(label: 'Ok', onPressed: () => ditekan++)));
    expect(_adaCincinFokus(tester), isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_adaCincinFokus(tester), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(ditekan, 1);
  });

  testWidgets('tombol nonaktif tidak bisa ditekan dan tidak bisa difokus',
      (tester) async {
    await tester.pumpWidget(
        _bungkus(const ZyButton(label: 'Mati', onPressed: null)));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_adaCincinFokus(tester), isFalse);
  });

  testWidgets('target klik minimum 20 px, termasuk tombol kecil',
      (tester) async {
    await tester.pumpWidget(_bungkus(Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ZyButton(label: 'k', kecil: true, onPressed: () {}),
        ZyIconButton(
            ikon: Icons.close, semanticLabel: 'Tutup', onPressed: () {}),
      ],
    )));
    for (final f in [find.byType(ZyButton), find.byType(ZyIconButton)]) {
      final ukuran = tester.getSize(f);
      expect(ukuran.height, greaterThanOrEqualTo(20));
      expect(ukuran.width, greaterThanOrEqualTo(20));
    }
  });

  testWidgets('tombol ikon punya label Semantics', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_bungkus(ZyIconButton(
        ikon: Icons.close,
        semanticLabel: 'Hapus BBCA dari watchlist',
        onPressed: () {})));
    expect(find.bySemanticsLabel('Hapus BBCA dari watchlist'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('ZyToggleGroup: Semantics selected mengikuti nilai',
      (tester) async {
    final handle = tester.ensureSemantics();
    var nilai = 'a';
    await tester.pumpWidget(StatefulBuilder(
      builder: (context, setState) => _bungkus(ZyToggleGroup<String>(
        items: const [ZyToggleItem('a', 'Satu'), ZyToggleItem('b', 'Dua')],
        value: nilai,
        onChanged: (v) => setState(() => nilai = v),
      )),
    ));
    expect(
        tester.getSemantics(find.byType(ZyButton).first),
        isSemantics(
            isButton: true, hasSelectedState: true, isSelected: true));
    expect(
        tester.getSemantics(find.byType(ZyButton).last),
        isSemantics(
            isButton: true, hasSelectedState: true, isSelected: false));
    await tester.tap(find.text('Dua'));
    await tester.pump();
    expect(nilai, 'b');
    handle.dispose();
  });
}
