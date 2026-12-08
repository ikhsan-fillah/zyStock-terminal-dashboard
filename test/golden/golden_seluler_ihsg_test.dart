// Golden app HP dengan data contoh: tab IHSG (artboard 2), Saring saham (18),
// tab Detail (3), lembar cari (7), dan chart layar penuh (8).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/seluler/data_teknikal_hp.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/seluler/detail_saham.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/repositories/broker_repository_contoh.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/harian_saham_repository_contoh.dart';
import 'package:zystock/data/repositories/kategori_broker_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository.dart';
import 'package:zystock/features/seluler/app_seluler.dart';
import 'package:zystock/features/seluler/data_detail.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/panel_saring_ihsg.dart';

import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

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

/// Broker contoh yang juga punya tangkapan 1M (contoh asli hanya Latest).
class _Broker1M extends BrokerRepositoryContoh {
  const _Broker1M();

  @override
  Future<BrokerRingkasan?> ringkasan(
    String ticker, {
    DateTime? tanggal,
    String rentang = 'Latest',
    String investor = 'all',
  }) => super.ringkasan(ticker, tanggal: tanggal, investor: investor);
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
      ukuran: const Size(412, 4100),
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

  Future<ProviderContainer> bukaDetail(
    WidgetTester tester,
    Size ukuran, {
    double skala = 1,
  }) async {
    await pasangSeluler(
      tester,
      ukuran: ukuran,
      skalaTeks: skala,
      overrides: [
        waktuSekarangProvider.overrideWith(
          (ref) => DateTime.utc(2026, 11, 17, 13),
        ),
        watchlistRepositoryProvider.overrideWithValue(_WatchlistB()),
        brokerRepositoryProvider.overrideWithValue(const _Broker1M()),
        kategoriBrokerRepositoryProvider.overrideWithValue(_KategoriContoh()),
      ],
    );
    await tester.tap(tombolTab('Detail'));
    await tester.pumpAndSettle();
    final wadah = ProviderScope.containerOf(
      tester.element(find.byType(LayarDetailSeluler)),
    );
    wadah.read(sahamTerpilihProvider.notifier).pilih('BBCA');
    await tester.pumpAndSettle();
    return wadah;
  }

  testWidgets('golden Teknikal saham HP', (tester) async {
    await bukaDetail(tester, const Size(390, 7900));
    ProviderScope.containerOf(tester.element(find.byType(LayarDetailSeluler)))
        .read(bagianDetailProvider.notifier)
        .pilih(BagianDetail.teknikal);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(LayarDetailSeluler),
      matchesGoldenFile('goldens/seluler_teknikal_390.png'),
    );
  });

  testWidgets('golden tab Detail HP', (tester) async {
    await bukaDetail(tester, const Size(390, 3400));
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_detail_390.png'),
    );
  });

  testWidgets('golden lembar cari HP', (tester) async {
    await bukaDetail(tester, const Size(390, 844));
    await tester.tap(find.bySemanticsLabel('Ganti saham'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'B');
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_cari_390.png'),
    );
  });

  testWidgets('golden chart layar penuh HP', (tester) async {
    final wadah = await bukaDetail(tester, const Size(844, 390));
    wadah
        .read(konfigDetailProvider.notifier)
        .atur(konfigAwalHp.salin(sr: true));
    wadah
        .read(jendelaDetailProvider.notifier)
        .atur(const JendelaChart(lebar: 90));
    await tester.pumpAndSettle();
    final tombol = find.bySemanticsLabel('Chart layar penuh');
    await tester.scrollUntilVisible(
      tombol,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(tester.element(tombol), alignment: 0.3);
    await tester.pumpAndSettle();
    await tester.tap(tombol);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_chart_844.png'),
    );
  });

  // Di sini karena hanya berkas ini yang memuat font HP asli: lebar teks
  // font uji bawaan jauh berbeda.
  for (final skala in [1.0, 1.3]) {
    testWidgets('chip "Latest" tidak patah di 360 dp, teks ${skala}x', (
      tester,
    ) async {
      await bukaDetail(tester, const Size(360, 4000), skala: skala);
      double tinggi(String label) => tester
          .getSize(
            find.descendant(
              of: find.byType(ChipPil),
              matching: find.text(label),
            ),
          )
          .height;
      expect(tinggi('Latest'), tinggi('7D'));
    });
  }
}
