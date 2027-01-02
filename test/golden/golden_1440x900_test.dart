// Golden 1440 x 900 untuk tab IHSG dan Detail saham pada keadaan segar,
// kosong, dan basi (N12).
//
// Font uji adalah Ahem (kotak), jadi golden hanya menjaga tata letak, jumlah
// panel, dan warna, bukan bentuk huruf. Berkas dibuat di Windows pada 22 Nov
// 2026; renderer platform lain bisa berbeda sedikit. Perbarui HANYA dengan
// sengaja lewat `flutter test --update-goldens test/golden`, lalu tinjau
// gambarnya. Jangan memakai --update-goldens di CI.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/bersama/data_status.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/shell/tab_halaman.dart';

import '../features/shell/fake_harga.dart';

/// Harga contoh dengan kesegaran "terlambat" (basi), tertinggal 3 hari.
class _HargaBasi implements HargaRepository {
  const _HargaBasi();

  static const _dasar = HargaTiruan();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) =>
      _dasar.bar(ticker, jumlah: jumlah);

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async {
    final b = await _dasar.kesegaran(ticker);
    if (b == null) return null;
    return FreshnessRow(
      ticker: b.ticker,
      isMacro: b.isMacro,
      lastDate: b.lastDate,
      refDate: b.refDate,
      lagDays: 3,
      nBars: b.nBars,
      status: 'terlambat',
    );
  }
}

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.kode);

  final String kode;

  @override
  String build() => kode;
}

enum _Keadaan { segar, kosong, basi }

Future<void> _buka(
  WidgetTester tester, {
  required String tab,
  required _Keadaan keadaan,
  required String kode,
}) async {
  tester.view.physicalSize = const Size(1440, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final HargaRepository harga = keadaan == _Keadaan.basi
      ? const _HargaBasi()
      : const HargaTiruan();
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
        hargaRepositoryProvider.overrideWithValue(harga),
        // Tanpa ini bar status bergantung jam komputer ("tertinggal N hari
        // bursa" berubah lewat jam cron 20:00 WIB). 25 Nov 10:00 WIB.
        waktuSekarangProvider.overrideWithValue(DateTime.utc(2026, 11, 25, 3)),
        sahamTerpilihProvider.overrideWith(
          () => _Terpilih(keadaan == _Keadaan.kosong ? 'ZZZZ' : kode),
        ),
      ],
      child: const RepaintBoundary(child: ZyStockApp()),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find
        .descendant(of: find.byType(TabHalaman), matching: find.text(tab))
        .first, // 'IHSG' juga tertulis di kelompok Saham.
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final k in _Keadaan.values) {
    testWidgets('golden IHSG ${k.name} 1440x900', (tester) async {
      await _buka(tester, tab: 'IHSG', keadaan: k, kode: '^JKSE');
      await expectLater(
        find.byType(ZyStockApp),
        matchesGoldenFile('goldens/ihsg_${k.name}.png'),
      );
    });
    testWidgets('golden Detail ${k.name} 1440x900', (tester) async {
      await _buka(tester, tab: 'Detail saham', keadaan: k, kode: 'BBCA');
      await expectLater(
        find.byType(ZyStockApp),
        matchesGoldenFile('goldens/detail_${k.name}.png'),
      );
    });
  }
}
