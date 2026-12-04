import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/features/shell/saham_terpilih.dart';
import 'package:zystock/features/swing/jurnal/data_jurnal.dart';
import 'package:zystock/features/swing/jurnal/panel_berjalan_jurnal.dart';
import 'package:zystock/features/swing/jurnal/panel_riwayat_jurnal.dart';
import 'package:zystock/features/swing/layar_swing.dart';

import '../../../core/swing/jurnal/fixture_jurnal.dart';
import 'pasang_jurnal.dart';

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LayarSwing)));

Future<void> _klik(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  test('teks berjalan: batas hari hanya untuk MENUNGGU', () {
    final d = fixtureJurnal();
    final menunggu = d.firstWhere(
      (b) => b.status == StatusSentuh.menungguEntry,
    );
    expect(teksBerjalan(menunggu), contains('hari ke 7 dari 10'));
    for (final s in [StatusSentuh.entryTersentuh, StatusSentuh.tp1Tersentuh]) {
      final teks = teksBerjalan(d.firstWhere((b) => b.status == s));
      expect(teks, isNot(contains('dari 10')), reason: s.name);
      expect(teks, contains('hari ke'), reason: s.name);
    }
  });

  testWidgets('saringan dan kotak kode mengubah jumlah baris', (tester) async {
    await pasangJurnal(tester);
    expect(find.textContaining('Menampilkan 40 dari 40'), findsOneWidget);
    final sl = find.descendant(
      of: find.byKey(const ValueKey('saring-status')),
      matching: find.text('SL'),
    );
    await _klik(tester, sl);
    final status = _wadah(tester).read(saringJurnalProvider).status;
    expect(status.label, 'SL');
    expect(find.textContaining('Menampilkan 40 dari 40'), findsNothing);

    await _klik(
      tester,
      find.descendant(
        of: find.byKey(const ValueKey('saring-status')),
        matching: find.text('Semua'),
      ),
    );
    await tester.enterText(
      find.descendant(
        of: find.byType(PanelRiwayatJurnal),
        matching: find.byType(TextField),
      ),
      'bbca',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Menampilkan 10 dari 40'), findsOneWidget);
  });

  testWidgets('judul kolom mengurutkan', (tester) async {
    await pasangJurnal(tester);
    await _klik(tester, find.text('KODE'));
    expect(find.text('KODE ▲'), findsOneWidget);
    await _klik(tester, find.text('KODE ▲'));
    expect(find.text('KODE ▼'), findsOneWidget);
  });

  testWidgets('klik baris memilih saham dan membuka sub tab Analisa', (
    tester,
  ) async {
    await pasangJurnal(tester);
    final baris = find.bySemanticsLabel(RegExp(r'^Buka analisa MMIX \d'));
    await tester.ensureVisible(baris.first);
    await tester.pumpAndSettle();
    await tester.tap(baris.first);
    await tester.pumpAndSettle();
    expect(_wadah(tester).read(sahamTerpilihProvider), 'MMIX');
    expect(find.byType(PanelRiwayatJurnal), findsNothing);
  });
}
