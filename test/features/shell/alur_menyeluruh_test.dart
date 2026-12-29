import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/shell/bar_status.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/berita/layar_berita.dart';
import 'package:zystock/features/detail/layar_detail.dart';
import 'package:zystock/features/ihsg/layar_ihsg.dart';
import 'package:zystock/features/ihsg/panel_chart_ihsg.dart';
import 'package:zystock/features/swing/layar_swing.dart';
import 'package:zystock/features/swing/panel_hasil_analisa.dart';

import 'fake_harga.dart';

/// P15 tugas 4: uji integrasi tipis tanpa jaringan. Repositori contoh, alur
/// Utama (IHSG pertama) -> pilih BBCA -> Detail -> salin permintaan swing ->
/// Berita. Tidak boleh ada exception di langkah mana pun.
Future<void> _ketik(WidgetTester tester, String teks) async {
  await tester.enterText(find.byType(TextField).first, teks);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull, reason: 'setelah "$teks"');
}

void main() {
  testWidgets('Utama -> BBCA -> Detail -> salin swing -> Berita', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    String? disalin;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          disalin = (call.arguments as Map)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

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
        ],
        child: const ZyStockApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'buka aplikasi');

    // 1. Utama dibuka pada IHSG.
    // DD52. Panel chart IHSG tanpa judul.
    expect(find.byType(PanelChartIhsg), findsOneWidget);
    expect(find.byType(BarStatus), findsOneWidget);

    // 2. Pilih BBCA.
    await _ketik(tester, 'BBCA');
    // N11: kode saham membuka Detail saham.
    expect(find.byType(LayarDetail), findsOneWidget);

    // 3. Detail.
    await _ketik(tester, 'DETAIL BBCA');
    expect(find.byType(LayarDetail), findsOneWidget);
    expect(find.text('Indikator'), findsOneWidget);

    // 4. Swing, salin permintaan.
    await _ketik(tester, 'SWING BBCA');
    expect(find.byType(LayarSwing), findsOneWidget);
    // Tombol header kini "Analisa naik tinggi"; salin permintaan lewat "cara
    // lama" di dialog Analisa dengan Claude.
    await tester.tap(
      find.descendant(
        of: find.byType(PanelAnalisa),
        matching: find.text('Analisa dengan Claude'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salin permintaan (cara lama)'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'salin permintaan');
    expect(disalin, isNotNull);
    expect(disalin, contains('BBCA'));
    expect(find.text('Tersalin ke clipboard ✓'), findsOneWidget);

    // 5. Berita.
    await _ketik(tester, 'NEWS BBCA');
    expect(find.byType(LayarBerita), findsOneWidget);
    // Judul panel; tab atas dan bar status juga menulis "Berita".
    expect(
      find.descendant(
        of: find.byType(LayarBerita),
        matching: find.text('Daftar berita'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull, reason: 'halaman berita');

    // 6. Perintah IHSG.
    await _ketik(tester, 'IHSG');
    expect(find.byType(LayarIhsg), findsOneWidget);
  });
}
