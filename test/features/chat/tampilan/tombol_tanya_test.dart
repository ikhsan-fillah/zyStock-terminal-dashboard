// Tombol "Tanya" di kepala panel (tahap D5, dipindah 24 Des), app mode sample.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/chat/panel_chat.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/chat/providers_chat.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/tab_detail.dart';
import 'package:zystock/features/shell/router.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/chat/tampilan/tombol_tanya.dart';
import 'package:zystock/features/detail/panel_kanan_detail.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';

import '../../shell/fake_harga.dart';

Finder _tanya(PanelChat panel) =>
    find.byKey(Key('tanya-${panel.name}'), skipOffstage: false);

final _tanyaSaham = find.byKey(const Key('tanya-saham'), skipOffstage: false);

Future<ProviderContainer> _buka(
  WidgetTester tester,
  String rute, {
  Size ukuran = const Size(1440, 900),
}) async {
  final ruteLama = rutAwalUji;
  rutAwalUji = rute;
  addTearDown(() => rutAwalUji = ruteLama);
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(
          const AppConfig(
            supabaseUrl: '',
            supabasePublishableKey: '',
            modeMentah: 'sample',
          ),
        ),
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        teksSistemChatProvider.overrideWith((ref) async => 'sistem'),
      ],
      child: const ZyStockApp(),
    ),
  );
  await tester.pumpAndSettle();
  final wadah = ProviderScope.containerOf(
    tester.element(find.byKey(const Key('tombol-chat'))),
  );
  wadah.read(sahamTerpilihProvider.notifier).pilih('BBCA');
  await tester.pumpAndSettle();
  return wadah;
}

Future<void> _ketuk(WidgetTester tester, PanelChat panel) async {
  await tester.ensureVisible(_tanya(panel));
  await tester.pumpAndSettle();
  await tester.tap(_tanya(panel));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('kepala panel sempit: judul terpotong, tombol tidak meluap', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Center(
            child: SizedBox(
              width: 120,
              child: ZyPanel(
                judul: 'Status data hari ini',
                aksi: AksiDenganTanya(PanelChat.statusData),
                child: SizedBox(height: 10),
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(_tanya(PanelChat.statusData), findsOneWidget);
  });

  for (final ukuran in const [Size(1440, 900), Size(1280, 720)]) {
    testWidgets('Detail ${ukuran.width.toInt()}: satu "Tanya" di kepala panel '
        'kanan (DD65), tanpa overflow', (tester) async {
      final wadah = await _buka(tester, rutDetail, ukuran: ukuran);
      expect(_tanyaSaham, findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(PanelKananDetail),
          matching: _tanyaSaham,
        ),
        findsOneWidget,
      );
      for (final p in PanelChat.values) {
        expect(_tanya(p), findsNothing);
      }
      wadah.read(tabDetailProvider.notifier).pilih(TabDetail.analisa);
      await tester.pumpAndSettle();
      expect(_tanya(PanelChat.statusData), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('"Tanya" di panel kanan membuka chat saham itu', (tester) async {
    await _buka(tester, rutDetail);
    await tester.tap(_tanyaSaham);
    await tester.pumpAndSettle();
    expect(find.text('Mau tanya apa soal BBCA?'), findsOneWidget);
    expect(find.text('Tanya tentang BBCA'), findsOneWidget);
    expect(find.text('Data BBCA'), findsOneWidget);
  });

  testWidgets('tombol mengambang di Detail: chat umum', (tester) async {
    await _buka(tester, rutDetail);
    await tester.tap(find.byKey(const Key('tombol-chat')));
    await tester.pumpAndSettle();
    expect(find.text('Tanya apa saja soal saham'), findsOneWidget);
    expect(find.text('Data BBCA'), findsNothing);
  });

  testWidgets('IHSG: hanya Status data yang punya "Tanya"', (tester) async {
    await _buka(tester, rutIhsg);
    expect(_tanya(PanelChat.statusData), findsOneWidget);
    expect(_tanyaSaham, findsNothing);
    await _ketuk(tester, PanelChat.statusData);
    expect(find.text('Panel Status data hari ini'), findsOneWidget);
    expect(find.text('Tanya tentang IHSG'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
