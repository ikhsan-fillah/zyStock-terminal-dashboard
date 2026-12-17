import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/seluler/data_tab_ihsg.dart';
import 'package:zystock/features/seluler/halaman_tab.dart';
import 'package:zystock/features/seluler/panel_watchlist_ihsg.dart';

import 'pasang_seluler.dart';

/// Halaman tab memuat bagiannya malas (REV8, 9 Des 2026): watchlist panjang
/// hanya membangun kartu yang terlihat dan tidak membaca data sisanya.
void main() {
  testWidgets('watchlist 60 saham: hanya kartu yang terlihat dibangun', (
    tester,
  ) async {
    final dibaca = <String>{};
    final kode = [
      for (var i = 0; i < 60; i++) 'S${i.toString().padLeft(3, 'A')}',
    ];
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(konfigContoh),
          kodeWatchlistBrokerProvider.overrideWithValue(AsyncData(kode)),
          kartuSahamProvider.overrideWith((ref, k) {
            dibaca.add(k);
            return KartuSaham(kode: k, status: FreshnessStatus.segar);
          }),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: HalamanTab(judul: 'Uji', bagian: [BagianWatchlist()]),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Watchlist saya'), findsOneWidget);
    expect(dibaca, isNotEmpty);
    expect(
      dibaca.length,
      lessThan(kode.length ~/ 2),
      reason: 'kartu di luar layar tidak dibangun dan tidak membaca datanya',
    );

    // Digulir ke bawah: kartu terakhir akhirnya dibangun.
    await tester.scrollUntilVisible(
      find.byWidgetPredicate((w) => w is KartuSahamView && w.kode == kode.last),
      400,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 200,
    );
    expect(dibaca, contains(kode.last));
  });
}
