import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/data/seluler/providers_seluler.dart'
    show cacheJsonProvider;
import 'package:zystock/features/seluler/app_seluler.dart';
import 'package:zystock/features/seluler/dock_seluler.dart';
import 'package:zystock/data/models/catatan_maju.dart' show LingkupDaftar;
import 'package:zystock/features/seluler/data_daftar_saham.dart';

/// Konfigurasi mode sample: tanpa jaringan.
const AppConfig konfigContoh = AppConfig(
  supabaseUrl: '',
  supabasePublishableKey: '',
  modeMentah: 'sample',
);

/// Watchlist contoh dengan semua saham berbintang dan ikut koleksi broker.
/// Bagian watchlist di tab IHSG hanya menampilkan saham berbintang (WL15),
/// sedangkan contoh bawaan tidak membintangi apa pun.
class _WatchlistContohCollect extends WatchlistRepositoryContoh {
  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async => [
    for (final i in await super.baca(hanyaAktif: hanyaAktif))
      WatchlistItem(
        id: i.id,
        ticker: i.ticker,
        isActive: i.isActive,
        brokerCollect: true,
        pilihan: true,
      ),
  ];
}

/// Memasang app HP pada ukuran [ukuran] (dp) dengan skala teks [skalaTeks].
Future<void> pasangSeluler(
  WidgetTester tester, {
  AppConfig config = konfigContoh,
  List<Override> overrides = const [],
  Size ukuran = const Size(360, 800),
  double skalaTeks = 1,
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = skalaTeks;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        // Bawaan; dilewati bila pemanggil sudah mengganti watchlist sendiri.
        if (!overrides.any((o) => o.origin == watchlistRepositoryProvider))
          watchlistRepositoryProvider.overrideWithValue(
            _WatchlistContohCollect(),
          ),
        ...overrides,
      ],
      child: const ZyStockSeluler(),
    ),
  );
  await tester.pumpAndSettle();
  await tungguCache(tester);
}

/// Menunggu penulisan cache berkas yang tidak ditunggu jalur baca (REV6).
/// Berkas ditulis lewat I/O sungguhan, jadi menunggunya di luar jam palsu.
Future<void> tungguCache(WidgetTester tester) async {
  final element = tester.elementList(find.byType(ZyStockSeluler)).firstOrNull;
  if (element == null) return;
  final cache = ProviderScope.containerOf(element).read(cacheJsonProvider);
  if (cache == null) return;
  await tester.runAsync(cache.tungguTulis);
  await tester.pump();
}

/// Tombol tab di dock menurut namanya. Tab Analisa yang berlencana bernama
/// "Analisa, N perlu keputusan" (UX1d), jadi nama boleh disusul koma.
Finder tombolTab(String nama) => find.descendant(
  of: find.byType(DockSeluler),
  matching: find.bySemanticsLabel(RegExp('^$nama(,.*)?\$')),
);

/// MD1: bawaan daftar saham adalah Broker; tes yang menguji Watchlist
/// memakai ini.
class DaftarWatchlist extends PilihanDaftarNotifier {
  @override
  LingkupDaftar build() => LingkupDaftar.watchlist;
}

final daftarWatchlist = pilihanDaftarProvider.overrideWith(DaftarWatchlist.new);
