// H1, H2: tab IHSG dan Saham bergerak di app (sample).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/layar_detail.dart';
import 'package:zystock/features/ihsg/data_bergerak.dart';
import 'package:zystock/features/ihsg/halaman_bergerak.dart';
import 'package:zystock/features/utama/data_utama.dart';

import '../shell/fake_harga.dart';

Future<String> _muat(String aset) async => File(aset).readAsStringSync();

List<String> _kode() => [
  for (final b
      in jsonDecode(File('assets/contoh/harga_siang.json').readAsStringSync())
          as List)
    (b as Map<String, dynamic>)['kode'] as String,
].where((k) => k != '^JKSE').toSet().toList();

Future<void> _buka(
  WidgetTester t, {
  double lebar = 1440,
  List<int>? tersimpan,
  Future<String> Function(String)? muat,
}) async {
  t.view.physicalSize = Size(lebar, 1000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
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
        muatContohSiangProvider.overrideWithValue(muat ?? _muat),
        sumberJamProvider.overrideWithValue(
          () => DateTime.utc(2026, 12, 29, 6, 50),
        ),
        tanggalAcuanProvider.overrideWithValue(DateTime.utc(2026, 12, 28)),
        if (tersimpan != null)
          simpanBatasGerakProvider.overrideWithValue(tersimpan.add),
        watchlistProvider.overrideWith(
          (ref) async => [
            for (final k in _kode())
              WatchlistItem(id: k, ticker: k, isActive: true, pilihan: true),
          ],
        ),
      ],
      child: const ZyStockApp(),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _keBergerak(WidgetTester t) async {
  await t.tap(find.byKey(const Key('dd-strip-bergerak')));
  await t.pumpAndSettle();
}

void main() {
  for (final lebar in [1080.0, 1280.0, 1920.0]) {
    testWidgets('$lebar px: tab IHSG dan Saham bergerak tanpa overflow', (
      t,
    ) async {
      await _buka(t, lebar: lebar);
      expect(t.takeException(), isNull);
      await _keBergerak(t);
      expect(find.byType(HalamanBergerak), findsOneWidget);
      expect(find.text(kalimatBukanSinyal), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('LS8: Esc kembali ke IHSG', (t) async {
    await _buka(t);
    await _keBergerak(t);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byType(HalamanBergerak), findsNothing);
  });

  testWidgets('LS9: batas yang dipilih disimpan', (t) async {
    final simpan = <int>[];
    await _buka(t, tersimpan: simpan);
    await _keBergerak(t);
    await t.tap(find.byKey(const Key('gerak-batas-5')));
    await t.pumpAndSettle();
    expect(simpan, [5]);
    expect(find.text('Lewat 5%'), findsNWidgets(2));
  });

  testWidgets('LS13: klik baris membuka Detail', (t) async {
    await _buka(t);
    await _keBergerak(t);
    final baris = find.byWidgetPredicate(
      (w) => switch (w.key) {
        ValueKey<String>(:final value) => value.startsWith('gerak-turun-'),
        _ => false,
      },
    );
    expect(baris, findsWidgets);
    await t.tap(baris.first);
    await t.pumpAndSettle();
    expect(find.byType(LayarDetail), findsOneWidget);
  });

  testWidgets('LS14: tanpa harga hari ini', (t) async {
    await _buka(t, muat: (a) async => '[]');
    await _keBergerak(t);
    expect(
      find.textContaining('Belum ada harga hari ini'),
      findsOneWidget,
    );
    expect(t.takeException(), isNull);
  });
}
