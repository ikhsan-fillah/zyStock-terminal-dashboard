// Menu busur yang terpasang di tombol Tanya dock (BS1, BS3, BS4). Isi karangan.
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/seluler/busur.dart';
import 'package:zystock/data/models/permintaan_analisa.dart';
import 'package:zystock/data/repositories/chat_hp_repository_contoh.dart';
import 'package:zystock/data/repositories/permintaan_analisa_repository.dart';
import 'package:zystock/data/repositories/providers_chat_hp.dart';
import 'package:zystock/features/seluler/data_permintaan_hp.dart';
import 'package:zystock/features/seluler/layar_chat_hp.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/lembar_cari.dart';
import 'package:zystock/features/seluler/panel_minta_analisa_hp.dart';
import 'package:zystock/features/seluler/tombol_tanya_hp.dart';

import 'pasang_seluler.dart';

class _Antrean implements PermintaanAnalisaRepository {
  @override
  Future<List<PermintaanAnalisa>> terbaru(DateTime sejak) async => const [];

  @override
  Future<String> kirim(String ticker) async => 'x';

  @override
  Future<void> batalkan(String id) async {}
}

Future<void> _pasang(WidgetTester tester) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await pasangSeluler(
    tester,
    overrides: [
      chatHpRepositoryProvider.overrideWithValue(ChatHpRepositoryContoh()),
      permintaanAnalisaRepositoryProvider.overrideWithValue(_Antrean()),
    ],
  );
}

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(TombolTanyaHp).first));

Offset _pusat(WidgetTester tester) =>
    tester.getCenter(find.byType(TombolTanyaHp).first);

/// Tahan tombol Tanya, lepas, lalu ketuk butir ke-[i].
Future<void> _pilihButir(WidgetTester tester, int i) async {
  final pusat = _pusat(tester);
  await tester.longPressAt(pusat);
  await tester.pumpAndSettle();
  expect(find.text('Cari saham'), findsOneWidget);
  final (dx, dy) = posisiBusur(i);
  await tester.tapAt(pusat + Offset(dx, dy));
  await tester.pumpAndSettle();
}

Future<void> _cari(WidgetTester tester, String kode) async {
  expect(find.byType(LembarCari), findsOneWidget);
  await tester.enterText(find.byType(TextField), kode);
  await tester.testTextInput.receiveAction(TextInputAction.search);
  await tester.pumpAndSettle();
}

void _panelTampak(WidgetTester tester) {
  expect(find.byType(LayarDetailSeluler), findsOneWidget);
  final atas = tester.getTopLeft(find.byType(PanelMintaAnalisaHp)).dy;
  expect(atas, inInclusiveRange(0, 700));
}

void main() {
  testWidgets('tahan membuka busur; ketuk tombol menutup tanpa membuka chat', (
    tester,
  ) async {
    await _pasang(tester);
    final pusat = _pusat(tester);
    await tester.longPressAt(pusat);
    await tester.pumpAndSettle();
    expect(find.text('Cari saham'), findsOneWidget);
    expect(find.byType(LayarChatHp), findsNothing);
    await tester.tapAt(pusat);
    await tester.pumpAndSettle();
    expect(find.text('Cari saham'), findsNothing);
    expect(find.byType(LayarChatHp), findsNothing);
  });

  testWidgets('Tanya Claude membuka chat', (tester) async {
    await _pasang(tester);
    await _pilihButir(tester, 2);
    expect(find.byType(LayarChatHp), findsOneWidget);
  });

  testWidgets('Cari saham: lembar Cari, lalu Detail saham itu', (tester) async {
    await _pasang(tester);
    await _pilihButir(tester, 0);
    await _cari(tester, 'BBCA');
    expect(find.byType(LayarDetailSeluler), findsOneWidget);
    expect(_wadah(tester).read(sahamTerpilihProvider), 'BBCA');
  });

  testWidgets('Minta analisa: bagian analisa saham terpilih', (tester) async {
    await _pasang(tester);
    _wadah(tester).read(sahamTerpilihProvider.notifier).pilih('BBCA');
    await _pilihButir(tester, 1);
    expect(find.byType(LembarCari), findsNothing);
    _panelTampak(tester);
    // Dipakai lagi dari Detail yang sudah digulir ke atas.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await tester.pumpAndSettle();
    await _pilihButir(tester, 1);
    _panelTampak(tester);
  });

  testWidgets('Minta analisa saat saham terpilih IHSG: cari dulu', (
    tester,
  ) async {
    await _pasang(tester);
    await _pilihButir(tester, 1);
    await _cari(tester, 'BBCA');
    _panelTampak(tester);
  });

  testWidgets('pembaca layar: aksi "Buka menu pintas" (BS4)', (tester) async {
    await _pasang(tester);
    final data = tester
        .getSemantics(find.bySemanticsLabel('Tanya Claude'))
        .getSemanticsData();
    final aksi = [
      for (final id in data.customSemanticsActionIds ?? const <int>[])
        CustomSemanticsAction.getAction(id)!.label,
    ];
    expect(aksi, ['Buka menu pintas']);
    tester
        .renderObject(find.bySemanticsLabel('Tanya Claude'))
        .owner!
        .semanticsOwner!
        .performAction(
          tester.getSemantics(find.bySemanticsLabel('Tanya Claude')).id,
          SemanticsAction.customAction,
          data.customSemanticsActionIds!.single,
        );
    await tester.pumpAndSettle();
    expect(find.text('Cari saham'), findsOneWidget);
  });
}
