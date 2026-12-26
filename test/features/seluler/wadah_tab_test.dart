import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';
import 'package:zystock/features/seluler/gulir_tab.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/layar_ihsg_seluler.dart';

import 'pasang_seluler.dart';

void main() {
  testWidgets('tab yang ditinggal tidak digambar, berhenti beranimasi, dan '
      'posisi gulirnya tetap (KM2)', (tester) async {
    await pasangSeluler(tester);
    final wadah = ProviderScope.containerOf(
      tester.element(find.byType(DockSeluler)),
    );
    final gulir = wadah.read(pengendaliGulirTabProvider(tabIhsg));
    gulir.jumpTo(200);
    await tester.pumpAndSettle();

    await tester.tap(tombolTab('Detail'));
    await tester.pumpAndSettle();

    expect(find.byType(LayarDetailSeluler), findsOneWidget);
    expect(find.byType(LayarIhsgSeluler), findsNothing);
    final ihsg = find.byType(LayarIhsgSeluler, skipOffstage: false);
    expect(ihsg, findsOneWidget);
    expect(TickerMode.valuesOf(tester.element(ihsg)).enabled, isFalse);

    await tester.tap(tombolTab('IHSG'));
    await tester.pumpAndSettle();

    expect(gulir.offset, 200);
    expect(
      TickerMode.valuesOf(tester.element(find.byType(LayarIhsgSeluler)))
          .enabled,
      isTrue,
    );
  });
}
