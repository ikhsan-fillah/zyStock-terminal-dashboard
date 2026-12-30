import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/analisa_b/deteksi_claude.dart';
import 'package:zystock/data/analisa_b/pengaturan_claude.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/chat_hp/pekerja_chat_hp.dart';
import 'package:zystock/features/shell/bar_status.dart';

import 'fake_harga.dart';

const _ada = InfoClaude(path: r'C:\alat\claude.exe', versi: '2.1.347');

/// Deteksi tiruan yang mencatat path pengaturan yang diterima.
class _Deteksi implements DeteksiClaude {
  _Deteksi(this.hasil, {this.tahan});

  InfoClaude hasil;
  final Completer<void>? tahan;
  final path = <String?>[];

  @override
  Future<InfoClaude> deteksi({String? pathPengaturan}) async {
    path.add(pathPengaturan);
    await tahan?.future;
    return hasil;
  }
}

Future<void> _pasang(
  WidgetTester tester,
  DeteksiClaude deteksi, {
  List<Override> tambahan = const [],
  double lebar = 1920,
}) async {
  tester.view.physicalSize = Size(lebar, 400);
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
        deteksiClaudeProvider.overrideWithValue(deteksi),
        ...tambahan,
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: Align(alignment: Alignment.bottomLeft, child: BarStatus()),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('memuat lalu siap; tag berupa bentuk dan kata', (tester) async {
    final tahan = Completer<void>();
    await _pasang(tester, _Deteksi(_ada, tahan: tahan));
    await tester.pump();
    expect(find.text('Claude Code'), findsOneWidget);
    expect(find.text('… MEMUAT'), findsWidgets);

    tahan.complete();
    await tester.pumpAndSettle();
    expect(find.text('● SIAP'), findsOneWidget);
    expect(find.text('0/10 hari ini'), findsOneWidget);
    // Enam sumber data tetap ada.
    for (final nama in [
      'Harga',
      'ML',
      'Broker',
      'Berita',
      'Analisa Claude',
      'Status swing',
    ]) {
      expect(find.text(nama), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('bar sempit: keterangan pindah ke tooltip', (tester) async {
    await _pasang(tester, _Deteksi(_ada), lebar: 1280);
    await tester.pumpAndSettle();
    expect(find.text('● SIAP'), findsOneWidget);
    expect(find.text('0/10 hari ini'), findsNothing);
    expect(find.textContaining('Flutter '), findsNothing);
    expect(
      find.byWidgetPredicate(
        (w) => w is Tooltip && (w.message ?? '').startsWith('0/10 hari ini'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('tidak ditemukan: TIDAK ADA', (tester) async {
    await _pasang(tester, _Deteksi(InfoClaude.tidakAda));
    await tester.pumpAndSettle();
    expect(find.text('○ TIDAK ADA'), findsOneWidget);
    expect(find.text('claude.exe tidak ditemukan'), findsOneWidget);
  });

  testWidgets('dialog: tolak path salah, simpan, deteksi ulang, hapus', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferensi = await SharedPreferences.getInstance();
    final deteksi = _Deteksi(InfoClaude.tidakAda);
    await _pasang(
      tester,
      deteksi,
      tambahan: [
        pengaturanClaudeSumberProvider.overrideWithValue(
          PengaturanClaude(preferensi),
        ),
        adaBerkasClaudeProvider.overrideWithValue((p) => p == _ada.path),
      ],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Claude Code'));
    await tester.pumpAndSettle();
    expect(find.text('Lokasi Claude Code'), findsOneWidget);
    expect(find.text('Dipakai sekarang: -'), findsOneWidget);

    await tester.enterText(find.byType(TextField), r'C:\alat\claude.cmd');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Harus berkas .exe'), findsOneWidget);

    await tester.enterText(find.byType(TextField), r'C:\alat\node.exe');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('✗ Nama berkasnya harus claude.exe.'), findsOneWidget);
    expect(preferensi.containsKey(kunciPathClaude), isFalse);

    await tester.enterText(find.byType(TextField), r'C:\tidak\claude.exe');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('✗ Berkas tidak ditemukan.'), findsOneWidget);
    expect(preferensi.containsKey(kunciPathClaude), isFalse);

    deteksi.hasil = _ada;
    await tester.enterText(find.byType(TextField), '"${_ada.path}"');
    await tester.tap(find.text('Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Lokasi Claude Code'), findsNothing);
    expect(preferensi.getString(kunciPathClaude), _ada.path);
    expect(deteksi.path.last, _ada.path);
    expect(find.text('● SIAP'), findsOneWidget);

    await tester.tap(find.text('Claude Code'));
    await tester.pumpAndSettle();
    expect(
      find.text('Dipakai sekarang: ${_ada.path} (v2.1.347)'),
      findsOneWidget,
    );
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(preferensi.containsKey(kunciPathClaude), isFalse);
    expect(deteksi.path.last, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('saklar terima dari HP: mati bawaan, tersimpan, ada penanda', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferensi = await SharedPreferences.getInstance();
    await _pasang(
      tester,
      _Deteksi(_ada),
      tambahan: [
        pengaturanClaudeSumberProvider.overrideWithValue(
          PengaturanClaude(preferensi),
        ),
      ],
    );
    await tester.pumpAndSettle();
    // Mati bawaannya: tidak ada penanda HP.
    expect(find.text('● HP AKTIF'), findsNothing);

    await tester.tap(find.text('Claude Code'));
    await tester.pumpAndSettle();
    final saklar = find.byKey(const ValueKey('saklar-terima-hp'));
    expect(tester.widget<CheckboxListTile>(saklar).value, isFalse);
    expect(find.text('Terima permintaan dari HP'), findsOneWidget);
    // Saklar yang sama menyalakan chat (CP6).
    expect(find.textContaining('chat dari HP'), findsOneWidget);

    await tester.tap(saklar);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(saklar).value, isTrue);
    expect(preferensi.getBool(kunciTerimaHp), isTrue);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('● HP AKTIF'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('penanda DARI HP selama permintaan HP dikerjakan', (
    tester,
  ) async {
    await _pasang(tester, _Deteksi(_ada));
    await tester.pumpAndSettle();
    final k = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    k.read(terimaDariHpProvider.notifier).atur(terima: true);
    k.read(permintaanHpAktifProvider.notifier).atur('r1');
    await tester.pumpAndSettle();
    expect(find.text('▶ DARI HP'), findsOneWidget);
    expect(find.text('● HP AKTIF'), findsNothing);

    k.read(permintaanHpAktifProvider.notifier).atur(null);
    await tester.pumpAndSettle();
    expect(find.text('▶ DARI HP'), findsNothing);
    expect(find.text('● HP AKTIF'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('penanda DARI HP juga selama chat dari HP dijawab', (
    tester,
  ) async {
    await _pasang(tester, _Deteksi(_ada));
    await tester.pumpAndSettle();
    final k = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    k.read(terimaDariHpProvider.notifier).atur(terima: true);
    k.read(chatHpBerjalanProvider.notifier).atur(berjalan: true);
    await tester.pumpAndSettle();
    expect(find.text('▶ DARI HP'), findsOneWidget);

    k.read(chatHpBerjalanProvider.notifier).atur(berjalan: false);
    await tester.pumpAndSettle();
    expect(find.text('▶ DARI HP'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
