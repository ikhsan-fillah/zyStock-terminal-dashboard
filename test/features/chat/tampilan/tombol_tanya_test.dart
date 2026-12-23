// Tombol "Tanya" di kepala panel (tahap D5), di app utuh mode sample.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/chat/panel_chat.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/chat/providers_chat.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/panel_teknikal_detail.dart';
import 'package:zystock/features/detail/tab_detail.dart';
import 'package:zystock/features/shell/router.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/chat/tampilan/tombol_tanya.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';

import '../../shell/fake_harga.dart';

Finder _tanya(PanelChat panel) =>
    find.byKey(Key('tanya-${panel.name}'), skipOffstage: false);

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
    testWidgets('Detail ${ukuran.width.toInt()}: Teknikal, Broker summary, dan '
        'Skor ML punya "Tanya" tanpa overflow', (tester) async {
      final wadah = await _buka(tester, rutDetail, ukuran: ukuran);
      expect(_tanya(PanelChat.teknikal), findsOneWidget);
      expect(_tanya(PanelChat.broker), findsOneWidget);
      wadah.read(tabDetailProvider.notifier).pilih(TabDetail.analisa);
      await tester.pumpAndSettle();
      expect(_tanya(PanelChat.skorMl), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('"Tanya" membuka chat saham itu dengan chip panel', (
    tester,
  ) async {
    await _buka(tester, rutDetail);
    await _ketuk(tester, PanelChat.broker);
    expect(find.text('Panel Broker summary'), findsOneWidget);
    expect(find.text('Mau tanya apa soal panel ini?'), findsOneWidget);
    expect(find.text('Tanya tentang BBCA'), findsOneWidget);
  });

  testWidgets('IHSG: hanya Status data yang punya "Tanya"', (tester) async {
    await _buka(tester, rutIhsg);
    expect(_tanya(PanelChat.statusData), findsOneWidget);
    expect(find.byType(PanelTeknikalDetail), findsOneWidget);
    expect(_tanya(PanelChat.teknikal), findsNothing);
    await _ketuk(tester, PanelChat.statusData);
    expect(find.text('Panel Status data hari ini'), findsOneWidget);
    expect(find.text('Tanya tentang IHSG'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
