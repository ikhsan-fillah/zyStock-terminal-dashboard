import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';
import 'package:zystock/features/seluler/gulir_tab.dart';
import 'package:zystock/features/seluler/navigasi_detail.dart';
import 'package:zystock/features/seluler/pil_ke_atas.dart';

import 'pasang_seluler.dart';

ScrollController _gulir(WidgetTester tester, int tab) =>
    ProviderScope.containerOf(tester.element(find.byType(DockSeluler)))
        .read(pengendaliGulirTabProvider(tab));

/// Menyeret daftar tab aktif; [dy] negatif = menggulir turun.
Future<void> _seret(WidgetTester tester, double dy) async {
  await tester.dragFrom(const Offset(180, 400), Offset(0, dy));
  await tester.pumpAndSettle();
}

/// Menggulir turun sampai lewat [batas] px.
Future<void> _turun(WidgetTester tester, int tab, double batas) async {
  for (var i = 0; i < 20 && _gulir(tester, tab).offset <= batas; i++) {
    await _seret(tester, -600);
  }
  expect(_gulir(tester, tab).offset, greaterThan(batas));
}

final _pil = find.byKey(kunciPilKeAtas);

void main() {
  testWidgets('muncul saat naik dari lebih dari 900 px, hilang saat turun '
      '(DK7)', (tester) async {
    await pasangSeluler(tester);
    expect(_pil, findsNothing);

    await _turun(tester, tabIhsg, 1400);
    expect(_pil, findsNothing);
    await _seret(tester, 200);
    expect(_pil, findsOneWidget);
    expect(tester.getSize(_pil).height, 44);

    await _seret(tester, -100);
    expect(_pil, findsNothing);
  });

  testWidgets('naik dari bawah 900 px: tidak muncul', (tester) async {
    await pasangSeluler(tester);
    await _seret(tester, -600);
    expect(_gulir(tester, tabIhsg).offset, lessThan(batasPilKeAtas));

    await _seret(tester, 200);

    expect(_pil, findsNothing);
  });

  testWidgets('ketuk pil menggulir ke puncak lalu pil hilang', (tester) async {
    await pasangSeluler(tester);
    await _turun(tester, tabIhsg, 1400);
    await _seret(tester, 200);

    await tester.tap(_pil);
    await tester.pumpAndSettle();

    expect(_gulir(tester, tabIhsg).offset, 0);
    expect(_pil, findsNothing);
  });

  testWidgets('di Detail pil berada di bawah bilah menempel', (tester) async {
    await pasangSeluler(tester);
    await tester.tap(tombolTab('Detail'));
    await tester.pumpAndSettle();
    // Saham (bukan IHSG) punya bagian yang cukup panjang.
    ProviderScope.containerOf(
      tester.element(find.byType(DockSeluler)),
    ).read(sahamTerpilihProvider.notifier).pilih('BBCA');
    await tester.pumpAndSettle();
    await _turun(tester, tabDetail, 1400);
    await _seret(tester, 200);

    expect(_pil, findsOneWidget);
    expect(
      tester.getTopLeft(_pil).dy,
      greaterThanOrEqualTo(
        tester.getBottomLeft(find.byType(BilahDetailMenempel)).dy,
      ),
    );
  });

  testWidgets('ganti tab bergetar pilih; tab aktif tidak', (tester) async {
    final getar = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (c) async {
        if (c.method == 'HapticFeedback.vibrate') getar.add(c.arguments);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await pasangSeluler(tester);

    await tester.tap(tombolTab('Analisa'));
    await tester.pumpAndSettle();
    await tester.tap(tombolTab('Analisa'));
    await tester.pumpAndSettle();

    expect(getar, ['HapticFeedbackType.selectionClick']);
  });

  testWidgets('isi terakhir tidak tertutup dock', (tester) async {
    await pasangSeluler(tester);
    final c = _gulir(tester, tabIhsg);
    for (var i = 0; i < 40 && c.offset < c.position.maxScrollExtent; i++) {
      c.jumpTo(c.position.maxScrollExtent);
      await tester.pumpAndSettle();
    }

    final daftar = tester.widget<ListView>(find.byType(ListView).first);
    final ruang = daftar.padding!.resolve(TextDirection.ltr).bottom;
    final dock = tester.getRect(find.byType(DockSeluler));
    expect(ruang, greaterThanOrEqualTo(800 - dock.top));
  });
}
