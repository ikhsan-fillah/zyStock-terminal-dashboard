/// WL12 sampai WL14: chip Watchlist dan Broker di Pemindai, dan ★ yang hanya
/// berarti Watchlist.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/watchlist/universe.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/harian_saham_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/ihsg/data_pemindai.dart';
import 'package:zystock/features/ihsg/panel_pemindai.dart';
import 'package:zystock/features/orbit/panel_orbit.dart';
import 'package:zystock/features/watchlist/data_universe.dart';
import 'package:zystock/ui/komponen/zy_focusable.dart';
import 'package:zystock/ui/tema/zy_theme.dart';

import '../shell/fake_harga.dart';

class _Harian implements HarianSahamRepository {
  const _Harian();

  @override
  Future<List<BarisPemindai>> semua() async => [
    for (final k in ['AALI', 'BBCA', 'CUAN', 'DOOH', 'UNVR'])
      BarisPemindai(kode: k, tanggal: DateTime.utc(2026, 11, 17), tutup: 100),
  ];
}

class _TanpaKolom extends WatchlistRepositoryContoh {
  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async => [
    for (final w in await super.baca(hanyaAktif: hanyaAktif))
      WatchlistItem(id: w.id, ticker: w.ticker, isActive: w.isActive),
  ];
}

List<Override> _override(WatchlistRepositoryContoh repo) => [
  appConfigProvider.overrideWithValue(
    const AppConfig(
      supabaseUrl: '',
      supabasePublishableKey: '',
      modeMentah: 'sample',
    ),
  ),
  hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
  harianSahamRepositoryProvider.overrideWithValue(const _Harian()),
  watchlistRepositoryProvider.overrideWithValue(repo),
];

Future<void> _pasang(
  WidgetTester tester,
  WatchlistRepositoryContoh repo,
) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: _override(repo),
      child: MaterialApp(
        theme: buatTemaZy(),
        home: const Scaffold(
          body: SingleChildScrollView(child: PanelPemindai()),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// DD56. Chip saringan Pemindai.
Finder _chip(FilterPemindai f) => find.byKey(Key('dd-chip-${f.name}'));

void main() {
  group('WL13. FilterPemindai', () {
    test('Watchlist tepat sesudah Semua; chip B berlabel Broker', () {
      expect(FilterPemindai.values.take(3), [
        FilterPemindai.semua,
        FilterPemindai.watchlist,
        FilterPemindai.b,
      ]);
      expect(FilterPemindai.watchlist.label, 'Watchlist');
      expect(FilterPemindai.b.label, 'Broker');
    });

    test('Watchlist tidak sama dengan Broker', () {
      const wl = BarisPemindai(kode: 'AAAA', adaWatchlist: true);
      const br = BarisPemindai(kode: 'BBBB', adaB: true);
      expect(FilterPemindai.watchlist.lolos(wl), isTrue);
      expect(FilterPemindai.watchlist.lolos(br), isFalse);
      expect(FilterPemindai.b.lolos(wl), isFalse);
    });
  });

  testWidgets('jumlah di chip Watchlist sama dengan panel Detail', (
    tester,
  ) async {
    final repo = WatchlistRepositoryContoh();
    await repo.ubahPilihan('BBCA', nilai: true);
    await repo.ubahPilihan('CUAN', nilai: true);
    await repo.ubahBroker('DOOH', nilai: true);
    await _pasang(tester, repo);
    final wadah = ProviderScope.containerOf(
      tester.element(find.byType(PanelPemindai)),
    );
    final daftar = await wadah.read(daftarUniverseProvider.future);
    final pemindai = await wadah.read(barisPemindaiProvider.future);
    expect(
      saringDanUrut(pemindai, filter: FilterPemindai.watchlist).length,
      jumlahWatchlist(daftar),
    );
    await tester.tap(_chip(FilterPemindai.watchlist));
    await tester.pumpAndSettle();
    expect(find.text('BBCA'), findsOneWidget);
    expect(find.text('CUAN'), findsOneWidget);
    expect(find.text('DOOH'), findsNothing);
    await tester.tap(_chip(FilterPemindai.b));
    await tester.pumpAndSettle();
    expect(find.text('DOOH'), findsOneWidget);
    expect(find.text('BBCA'), findsNothing);
  });

  testWidgets('WL2. kolom belum ada: chip "Watchlist -" mati', (tester) async {
    await _pasang(tester, _TanpaKolom());
    final chip = _chip(FilterPemindai.watchlist);
    expect(
      find.descendant(of: chip, matching: find.text('Watchlist -')),
      findsOneWidget,
    );
    final tombol = tester.widget<ZyFocusable>(
      find.descendant(of: chip, matching: find.byType(ZyFocusable)),
    );
    expect(tombol.onTap, isNull);
    expect(tester.takeException(), isNull);
  });

  group('WL12, WL14. ★ hanya berarti Watchlist', () {
    test('legenda Orbit memakai huruf B', () {
      expect(PanelLegenda.butirSahamB, startsWith('B = saham B'));
      expect(PanelLegenda.butirSahamB, isNot(contains('★')));
    });

    test('tidak ada ★ di lib/ di luar panel saham Detail dan BUY SELL', () {
      // CM7 (paket Catatan maju): tab BUY SELL memakai ★ dengan arti yang
      // sama, Watchlist, lewat satu konstanta.
      final lain = [
        for (final f in Directory('lib').listSync(recursive: true))
          if (f is File &&
              f.path.endsWith('.dart') &&
              !f.path.endsWith('panel_watchlist_detail.dart') &&
              !f.path.endsWith('bagian_buy_sell.dart') &&
              // MU2 (paket HP 31 Des): BUY SELL di HP memakai ★ dengan arti
              // yang sama, Watchlist.
              !f.path.endsWith('panel_calon_hp.dart') &&
              !f.path.endsWith('panel_catatan_maju_hp.dart'))
            for (final (i, b) in f.readAsLinesSync().indexed)
              if (!b.trimLeft().startsWith('//') && b.contains('★'))
                '${f.path}:${i + 1}',
      ];
      expect(lain, isEmpty);
    });
  });
}
