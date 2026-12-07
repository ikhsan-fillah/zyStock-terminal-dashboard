import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/features/seluler/layar_pengaturan.dart';
import 'package:zystock/features/seluler/layar_ringkasan.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';
import 'package:zystock/features/seluler/layar_analisa_seluler.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/layar_ihsg_seluler.dart';

import 'pasang_seluler.dart';

/// Mencatat permintaan keluar app (`SystemNavigator.pop`).
List<String> _pantauKeluar(WidgetTester tester) {
  final panggilan = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'SystemNavigator.pop') panggilan.add(call.method);
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return panggilan;
}

Future<void> _keTab(WidgetTester tester, String nama) async {
  await tester.tap(tombolTab(nama));
  await tester.pumpAndSettle();
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('mode sample: tiga tab, mulai di IHSG, tanpa jaringan', (
    tester,
  ) async {
    await pasangSeluler(tester);

    expect(find.byType(DockSeluler), findsOneWidget);
    for (final nama in ['IHSG', 'Detail', 'Analisa']) {
      expect(tombolTab(nama), findsWidgets, reason: nama);
    }
    expect(find.byType(LayarIhsgSeluler), findsOneWidget);
    expect(find.byType(LayarDetailSeluler), findsNothing);
    expect(find.text('Data contoh'), findsOneWidget);
    expect(find.text('Masuk'), findsNothing);
  });

  testWidgets(
    'back dari Detail dan Analisa kembali ke IHSG, app tidak keluar',
    (tester) async {
      final keluar = _pantauKeluar(tester);
      await pasangSeluler(tester);

      await _keTab(tester, 'Detail');
      expect(find.byType(LayarDetailSeluler), findsOneWidget);
      await _back(tester);
      expect(find.byType(LayarIhsgSeluler), findsOneWidget);
      expect(find.byType(LayarDetailSeluler), findsNothing);

      await _keTab(tester, 'Analisa');
      expect(find.byType(LayarAnalisaSeluler), findsOneWidget);
      await _back(tester);
      expect(find.byType(LayarIhsgSeluler), findsOneWidget);
      expect(keluar, isEmpty);
    },
  );

  testWidgets('back di IHSG keluar dari app', (tester) async {
    final keluar = _pantauKeluar(tester);
    await pasangSeluler(tester);

    await _back(tester);
    expect(keluar, ['SystemNavigator.pop']);
  });

  testWidgets('Android diberi tahu bahwa back di Detail ditangani app', (
    tester,
  ) async {
    // Back prediktif: sistem hanya mengirim back ke app bila diberi tahu.
    final status = <bool>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          status.add(call.arguments as bool);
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
    // Flutter baru melapor setelah app berstatus resumed.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pasangSeluler(tester);

    await _keTab(tester, 'Detail');
    expect(status, isNotEmpty);
    expect(status.last, isTrue);

    await _keTab(tester, 'IHSG');
    expect(status.last, isFalse);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));

  testWidgets('menggeser layar tidak memindahkan tab (R18)', (tester) async {
    await pasangSeluler(tester);

    await tester.fling(
      find.byType(LayarIhsgSeluler),
      const Offset(-300, 0),
      1500,
    );
    await tester.pumpAndSettle();
    expect(find.byType(LayarIhsgSeluler), findsOneWidget);
    expect(find.byType(LayarDetailSeluler), findsNothing);
  });

  testWidgets('tanpa tombol yang belum berfungsi di bar atas', (tester) async {
    await pasangSeluler(tester);

    // Cari baru dikerjakan di A6.
    expect(find.bySemanticsLabel(RegExp('Cari')), findsNothing);

    // Lonceng dan roda gigi ada sejak A3 dan harus membuka layarnya.
    await tester.tap(find.bySemanticsLabel(RegExp('^Ringkasan malam')));
    await tester.pumpAndSettle();
    expect(find.byType(LayarRingkasan), findsOneWidget);
    expect(find.byType(DockSeluler), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.byType(LayarPengaturan), findsOneWidget);
    expect(find.byType(DockSeluler), findsNothing);
  });

  testWidgets('konfigurasi kosong: layar galat menyebut nama variabel', (
    tester,
  ) async {
    await pasangSeluler(
      tester,
      config: const AppConfig(
        supabaseUrl: '',
        supabasePublishableKey: '',
        modeMentah: '',
      ),
    );

    expect(find.text('Konfigurasi belum diisi'), findsOneWidget);
    expect(find.textContaining('SUPABASE_URL'), findsOneWidget);
    expect(find.byType(DockSeluler), findsNothing);
  });

  for (final ukuran in const [Size(360, 800), Size(412, 915)]) {
    for (final skala in const [1.0, 1.3, 2.0]) {
      testWidgets('tiga tab tanpa overflow pada ${ukuran.width.toInt()}x'
          '${ukuran.height.toInt()} teks ${skala}x', (tester) async {
        await pasangSeluler(tester, ukuran: ukuran, skalaTeks: skala);
        expect(tester.takeException(), isNull);
        for (final nama in ['Detail', 'Analisa', 'IHSG']) {
          await _keTab(tester, nama);
          expect(tester.takeException(), isNull, reason: nama);
        }
        // Dock tidak menutupi seluruh layar dan tetap di dalamnya.
        final kotak = tester.getRect(find.byType(DockSeluler));
        expect(kotak.bottom, lessThanOrEqualTo(ukuran.height));
        expect(kotak.height, lessThan(ukuran.height / 4));
      });
    }
  }

  testWidgets('teks 200%: dock tinggal ikon, nama tab tetap dibacakan', (
    tester,
  ) async {
    await pasangSeluler(tester, skalaTeks: 2);

    expect(
      find.descendant(
        of: find.byType(DockSeluler),
        matching: find.text('Analisa'),
      ),
      findsNothing,
    );
    expect(tombolTab('Analisa'), findsWidgets);
  });

  testWidgets('tab aktif ditandai terpilih untuk pembaca layar', (
    tester,
  ) async {
    final pegangan = tester.ensureSemantics();
    await pasangSeluler(tester);

    expect(
      tester.getSemantics(tombolTab('IHSG').last),
      matchesSemantics(
        label: 'IHSG',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
        // InkWell di dalamnya dikecualikan, jadi tidak ada aksi lain.
      ),
    );
    pegangan.dispose();
  });

  testWidgets('ProviderScope akar tetap satu', (tester) async {
    await pasangSeluler(tester);
    expect(find.byType(ProviderScope), findsOneWidget);
  });
}
