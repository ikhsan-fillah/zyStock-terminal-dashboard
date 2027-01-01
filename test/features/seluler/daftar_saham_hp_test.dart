// M2: Daftar saham di HP (MD1 sampai MD10).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:zystock/data/models/catatan_maju.dart' show LingkupDaftar;
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/data/seluler/pengaturan_seluler.dart';
import 'package:zystock/features/seluler/data_daftar_saham.dart';
import 'package:zystock/features/seluler/data_tab_ihsg.dart';
import 'package:zystock/features/seluler/layar_daftar_saham.dart';
import 'package:zystock/features/seluler/lembar_cari.dart';
import 'package:zystock/features/seluler/rute_seluler.dart';
import 'package:zystock/features/seluler/segmen_daftar.dart';

import 'pasang_seluler.dart';

/// BBCA broker saja, BMRI watchlist saja, TLKM tidak keduanya.
class _Tiga extends WatchlistRepositoryContoh {
  _Tiga({this.broker = true});

  final bool broker;

  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async => [
    for (final (kode, b, p) in [
      ('BBCA', broker, false),
      ('BMRI', false, true),
      ('TLKM', false, false),
    ])
      WatchlistItem(
        id: kode,
        ticker: kode,
        isActive: true,
        brokerCollect: b,
        pilihan: p,
      ),
  ];
}

Future<ProviderContainer> _pasang(
  WidgetTester tester, {
  bool broker = true,
}) async {
  await pasangSeluler(
    tester,
    ukuran: const Size(390, 844),
    overrides: [
      watchlistRepositoryProvider.overrideWithValue(_Tiga(broker: broker)),
    ],
  );
  return ProviderScope.containerOf(
    tester.element(find.byType(Navigator).first),
  );
}

Future<void> _bukaHalaman(WidgetTester tester) async {
  GoRouter.of(
    tester.element(find.byType(SegmenDaftar, skipOffstage: false).first),
  ).go(rutDaftarSahamSeluler);
  await tester.pumpAndSettle();
}

Finder _baris(String kode) => find.byKey(ValueKey('daftar-$kode'));

void main() {
  testWidgets('bawaan Broker, pilihan sama di tab, halaman, dan Ganti saham', (
    tester,
  ) async {
    final wadah = await _pasang(tester);
    expect(wadah.read(pilihanDaftarProvider), LingkupDaftar.broker);
    await _bukaHalaman(tester);
    expect(_baris('BBCA'), findsOneWidget);
    expect(_baris('BMRI'), findsNothing);

    await tester.tap(find.text('Watchlist 1'));
    await tester.pumpAndSettle();
    expect(_baris('BMRI'), findsOneWidget);
    expect(_baris('BBCA'), findsNothing);
    // MD10: Watchlist untuk geser di Detail tidak ikut pilihan.
    expect(wadah.read(kodeWatchlistSayaProvider).value, ['BMRI']);

    unawaited(bukaLembarCari(tester.element(find.byType(LayarDaftarSaham))));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Buka BMRI'), findsOneWidget);
    expect(wadah.read(pilihanDaftarProvider), LingkupDaftar.watchlist);
  });

  testWidgets('cari di semua daftar, tidak ketemu, dan hapus pencarian', (
    tester,
  ) async {
    await _pasang(tester);
    await _bukaHalaman(tester);
    await tester.enterText(find.byType(TextField), 'tl');
    await tester.pumpAndSettle();
    expect(find.text('1 saham cocok, dicari di semua daftar'), findsOneWidget);
    expect(_baris('TLKM'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'ZZZZ');
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada kode ZZZZ'), findsOneWidget);
    await tester.tap(find.text('Hapus pencarian'));
    await tester.pumpAndSettle();
    expect(_baris('BBCA'), findsOneWidget);
  });

  testWidgets('MD6: Broker kosong membawa ke Watchlist', (tester) async {
    final wadah = await _pasang(tester, broker: false);
    await _bukaHalaman(tester);
    expect(find.text('Belum ada saham Broker'), findsOneWidget);
    await tester.tap(find.text('Lihat Watchlist'));
    await tester.pumpAndSettle();
    expect(wadah.read(pilihanDaftarProvider), LingkupDaftar.watchlist);
    expect(_baris('BMRI'), findsOneWidget);
  });

  test('pilihan tersimpan; nilai rusak kembali ke Broker', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({
          KunciPengaturan.daftarSaham: 'entah',
        });
    final p = await PengaturanSeluler.buka();
    expect(p.pilihanDaftar, LingkupDaftar.broker);
    await p.simpanPilihanDaftar(LingkupDaftar.semua);
    expect(p.pilihanDaftar, LingkupDaftar.semua);
    expect(await SharedPreferencesAsync().getString(
      KunciPengaturan.daftarSaham,
    ), 'semua');
  });
}
