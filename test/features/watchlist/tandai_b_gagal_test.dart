// Menandai B pada saham yang belum ada di watchlist terdiri atas dua tulisan.
// Bila yang kedua gagal, layar tetap harus mengikuti isi database.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_galat.dart';
import 'package:zystock/data/repositories/watchlist_repository.dart';
import 'package:zystock/features/shell/tab_halaman.dart';

import '../shell/fake_harga.dart';

class _TandaiGagal implements WatchlistRepository {
  final _item = <WatchlistItem>[];
  int dibaca = 0;

  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async {
    dibaca++;
    return [..._item];
  }

  @override
  Future<HasilTulisWatchlist> tambah(String kode) async {
    _item.add(WatchlistItem(id: kode, ticker: kode, isActive: true));
    return HasilTulisWatchlist.ditambahkan;
  }

  @override
  Future<void> ubahBroker(String kode, {required bool nilai}) async =>
      throw const WatchlistGalat('Gagal menandai.');

  @override
  Future<void> nonaktifkan(String kode) async => throw UnimplementedError();

  @override
  Future<void> ubahPilihan(String kode, {required bool nilai}) =>
      throw UnimplementedError();
}

void main() {
  testWidgets('penandaan B gagal setelah saham ditambahkan: daftar dibaca '
      'ulang', (tester) async {
    tester.view.physicalSize = const Size(1440, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = _TandaiGagal();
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
          watchlistRepositoryProvider.overrideWithValue(repo),
        ],
        child: const ZyStockApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(TabHalaman),
        matching: find.text('Detail saham'),
      ),
    );
    await tester.pumpAndSettle();
    final sebelum = repo.dibaca;

    await tester.tap(
      find
          .byWidgetPredicate(
            (w) =>
                w is Semantics &&
                (w.properties.label ?? '').startsWith('Beri penanda broker'),
          )
          .first,
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal menandai.'), findsOneWidget);
    expect(repo.dibaca, greaterThan(sebelum));
  });
}
