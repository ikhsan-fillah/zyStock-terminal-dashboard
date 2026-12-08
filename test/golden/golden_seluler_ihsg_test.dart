// Golden app HP dengan data contoh: tab IHSG halaman penuh (artboard 2) dan
// Saring saham (artboard 18). Tingginya dibuat panjang supaya seluruh daftar
// tergambar.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/harian_saham_repository_contoh.dart';
import 'package:zystock/data/repositories/kategori_broker_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository.dart';
import 'package:zystock/features/seluler/app_seluler.dart';
import 'package:zystock/features/seluler/panel_saring_ihsg.dart';

import '../features/seluler/pasang_seluler.dart';

/// Mode contoh mengosongkan view kategori dan tidak menandai B, jadi golden
/// Saring saham memakai kategori contoh yang sama dengan sumber angka chip.
class _KategoriContoh implements KategoriBrokerRepository {
  @override
  Future<Map<String, KategoriBroker>> semua() async =>
      HarianSahamRepositoryContoh.kategoriContoh;
}

class _WatchlistB implements WatchlistRepository {
  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async => [
    for (final k in ['BBCA', 'CUAN', 'DOOH', 'MMIX', 'TLKM'])
      WatchlistItem(id: k, ticker: k, isActive: true, brokerCollect: true),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('HP hanya membaca watchlist');
}

Future<void> _muatFontaHp(String keluarga, String berkas) async {
  final isi = File('assets/fonts/seluler/$berkas').readAsBytesSync();
  await (FontLoader(
    keluarga,
  )..addFont(Future.value(ByteData.sublistView(isi)))).load();
}

void main() {
  setUpAll(() async {
    await _muatFontaHp('BricolageGrotesque', 'BricolageGrotesque-Variable.ttf');
    await _muatFontaHp('PlusJakartaSans', 'PlusJakartaSans-Variable.ttf');
  });

  testWidgets('golden tab IHSG HP halaman penuh', (tester) async {
    await pasangSeluler(
      tester,
      ukuran: const Size(412, 3600),
      overrides: [
        waktuSekarangProvider.overrideWith(
          (ref) => DateTime.utc(2026, 11, 17, 13),
        ),
      ],
    );
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_ihsg_412.png'),
    );
  });

  testWidgets('golden Saring saham HP', (tester) async {
    await pasangSeluler(
      tester,
      ukuran: const Size(390, 1344),
      overrides: [
        waktuSekarangProvider.overrideWith(
          (ref) => DateTime.utc(2026, 11, 17, 13),
        ),
        kategoriBrokerRepositoryProvider.overrideWithValue(_KategoriContoh()),
        watchlistRepositoryProvider.overrideWithValue(_WatchlistB()),
      ],
    );
    await tester.scrollUntilVisible(
      find.byType(BagianSaring),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    final lanjut = find.bySemanticsLabel(
      RegExp(r'^(Lihat semua \d+ saham|Buka saring saham)$'),
    );
    await Scrollable.ensureVisible(tester.element(lanjut), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(lanjut);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_saring_390.png'),
    );
  });
}
