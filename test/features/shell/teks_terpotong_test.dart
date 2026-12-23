// Penjaga: tidak ada teks yang terpotong diam-diam (huruf atau angka hilang
// tanpa "…") di halaman utama desktop, juga untuk saham berharga mahal.
// Harga di sini karangan (contoh dikali 30), bukan data perusahaan mana pun.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/detail/panel_watchlist_detail.dart';
import 'package:zystock/features/shell/tab_halaman.dart';

import 'fake_harga.dart';

class _HargaMahal extends HargaTiruan {
  const _HargaMahal();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    double? x(double? v) => v == null ? null : v * 30;
    return [
      for (final b in await super.bar(ticker, jumlah: jumlah))
        PriceBar(
          ticker: b.ticker,
          tradeDate: b.tradeDate,
          open: x(b.open),
          high: x(b.high),
          low: x(b.low),
          close: x(b.close),
          volume: b.volume,
        ),
    ];
  }
}

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'CUAN';
}

/// Teks yang sebagian hurufnya tidak tergambar dan tidak ditandai "…".
List<String> _terpotong(WidgetTester tester) {
  final hasil = <String>[];
  void jalan(RenderObject o) {
    if (o is RenderParagraph && o.hasSize) {
      final teks = o.text.toPlainText();
      final potong =
          o.didExceedMaxLines ||
          (!o.softWrap &&
              o.getMaxIntrinsicWidth(double.infinity) > o.size.width + 0.5);
      if (potong && o.overflow != TextOverflow.ellipsis && teks.isNotEmpty) {
        hasil.add(teks);
      }
    }
    o.visitChildren(jalan);
  }

  jalan(tester.binding.rootElement!.renderObject!);
  return hasil;
}

Future<void> _buka(WidgetTester tester, Size ukuran, String tab) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final watchlist = WatchlistRepositoryContoh();
  await watchlist.ubahBroker('CUAN', nilai: true);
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
        hargaRepositoryProvider.overrideWithValue(const _HargaMahal()),
        watchlistRepositoryProvider.overrideWithValue(watchlist),
        sahamTerpilihProvider.overrideWith(_Terpilih.new),
      ],
      child: const ZyStockApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(of: find.byType(TabHalaman), matching: find.text(tab)),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final tab in ['IHSG', 'Detail saham', 'Analisa swing', 'Berita']) {
    testWidgets('tidak ada teks terpotong: $tab, 1280 x 700', (tester) async {
      await _buka(tester, const Size(1280, 700), tab);
      expect(_terpotong(tester), isEmpty);
    });
  }

  testWidgets('watchlist Detail: harga lima digit utuh dan tidak mengecil', (
    tester,
  ) async {
    await _buka(tester, const Size(1440, 1500), 'Detail saham');
    final harga = find.descendant(
      of: find.byType(BarisWatchlistDetail),
      matching: find.textContaining(RegExp(r'^\d{1,3}\.\d{3}$')),
    );
    expect(harga, findsWidgets);
    for (final e in harga.evaluate()) {
      final teks = (e.widget as Text).data!;
      final paragraf = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byWidget(e.widget),
          matching: find.byType(RichText),
        ),
      );
      expect(paragraf.didExceedMaxLines, isFalse, reason: teks);
      expect(
        tester.getRect(find.byWidget(e.widget)).width,
        closeTo(paragraf.size.width, 0.5),
        reason: '$teks tidak boleh dikecilkan',
      );
    }
  });
}
