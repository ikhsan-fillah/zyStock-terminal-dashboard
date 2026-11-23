import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/utama/layar_utama.dart';
import 'package:zystock/features/shell/router.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/utama/panel_watchlist.dart';
import 'package:zystock/features/utama/tabel_pemindai.dart';
import 'package:zystock/features/utama/teknikal/panel_teknikal.dart';

import '../shell/fake_harga.dart';

/// Harga tiruan: kode `NAIK` menaik terus (RSI 100, jenuh beli), `TURN`
/// menurun terus (RSI 0, jenuh jual); lainnya data contoh.
class _HargaRsiEkstrem extends HargaTiruan {
  const _HargaRsiEkstrem();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    if (ticker != 'NAIK' && ticker != 'TURN') {
      return super.bar(ticker, jumlah: jumlah);
    }
    final naik = ticker == 'NAIK';
    return [
      for (var i = 0; i < 100; i++)
        PriceBar(
          ticker: ticker,
          tradeDate: DateTime.utc(2026, 1, 1).add(Duration(days: i)),
          open: (naik ? 1000 + i * 10 : 2000 - i * 10).toDouble(),
          high: (naik ? 1000 + i * 10 + 5 : 2000 - i * 10 + 5).toDouble(),
          low: (naik ? 1000 + i * 10 - 5 : 2000 - i * 10 - 5).toDouble(),
          close: (naik ? 1000 + i * 10 : 2000 - i * 10).toDouble(),
          volume: 1000000,
        ),
    ];
  }
}

Future<void> _buka(WidgetTester tester, {HargaTiruan? harga}) async {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(const AppConfig(
        supabaseUrl: '',
        supabasePublishableKey: '',
        modeMentah: 'sample',
      )),
      hargaRepositoryProvider.overrideWithValue(harga ?? const HargaTiruan()),
    ],
    child: const ZyStockApp(),
  ));
  await tester.pumpAndSettle();
}

Finder _baris(String kode) =>
    find.byWidgetPredicate((w) => w is BarisPemindai && w.kode == kode);

List<String> _teks(WidgetTester tester, String kode) => tester
    .widgetList<Text>(
        find.descendant(of: _baris(kode), matching: find.byType(Text)))
    .map((t) => t.data ?? '')
    .toList();

Future<void> _tambah(WidgetTester tester, String kode) async {
  await tester.tap(find.text('+ Tambah'));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(of: find.byType(PanelWatchlist), matching: find.byType(TextField)),
    kode,
  );
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

void main() {
  // Layar Utama lama tidak lagi dirute di aplikasi (N11); uji ini memasangnya
  // pada `/` lewat kait uji supaya panel-panelnya tetap teruji.
  setUp(() {
    rutAwalUji = rutOrbit;
    layarOrbitUji = () => const LayarUtama();
  });
  tearDown(() {
    rutAwalUji = rutIhsg;
    layarOrbitUji = null;
  });
  group('kolom teknikal terisi dari harga harian', () {
    testWidgets('BBCA: RSI, Tutup vs MA20, MACD, Vol/rata² bukan "-"',
        (tester) async {
      await _buka(tester);
      final t = _teks(tester, 'BBCA');
      // Kode, Tutup, Ubah (▲▼◆), RSI, Tutup vs MA20, MACD, Vol, lalu 3 kolom "-".
      expect(t.first, 'BBCA');
      expect(t.any((s) => RegExp(r'^\d{1,3}(\.\d{3})*$').hasMatch(s)), isTrue,
          reason: 'tutup: $t');
      expect(t.any((s) => RegExp(r'^\d{1,3},\d$').hasMatch(s)), isTrue,
          reason: 'RSI 1 desimal: $t');
      expect(t.any((s) => RegExp(r'^[▲▼◆] .*%$').hasMatch(s)), isTrue,
          reason: 'tutup vs MA20: $t');
      expect(t.any((s) => s.endsWith('×')), isTrue, reason: 'vol: $t');
      // Skor ML, Broker, Analisa swing belum ada: tepat tiga "-".
      expect(t.where((s) => s == '-').length, 3, reason: '$t');
    });

    testWidgets('semua saham watchlist terisi, tanpa angka 0 sebagai pengganti',
        (tester) async {
      await _buka(tester);
      for (final k in ['BBCA', 'CUAN', 'DOOH', 'MMIX']) {
        final t = _teks(tester, k);
        expect(t.where((s) => s == '-').length, 3, reason: '$k $t');
        expect(t.contains('0'), isFalse, reason: '$k $t');
      }
    });

    testWidgets('header: tag FUNDAMENTAL: DITUNDA dan keterangan sumber',
        (tester) async {
      await _buka(tester);
      expect(find.text('FUNDAMENTAL: DITUNDA'), findsOneWidget);
      expect(
        find.textContaining('kolom teknikal dihitung dari harga harian'),
        findsOneWidget,
      );
      expect(find.textContaining('klik baris untuk memilih saham'),
          findsOneWidget);
      expect(find.text('KOLOM TEKNIKAL: P9'), findsNothing);
    });

    testWidgets('klik baris memilih saham dan panel teknikal mengikutinya',
        (tester) async {
      await _buka(tester);
      expect(find.text('RINGKASAN TEKNIKAL · IHSG'), findsOneWidget);
      await tester.tap(_baris('CUAN'));
      await tester.pumpAndSettle();
      expect(find.text('RINGKASAN TEKNIKAL · CUAN'), findsOneWidget);
      expect(find.text('CHART · CUAN'), findsOneWidget);
    });

    testWidgets('RSI di baris pemindai sama dengan RSI di panel (saham terpilih)',
        (tester) async {
      await _buka(tester);
      await tester.tap(_baris('BBCA'));
      await tester.pumpAndSettle();
      final rsiPemindai = _teks(tester, 'BBCA')
          .firstWhere((s) => RegExp(r'^\d{1,3},\d$').hasMatch(s));
      final baris = find.ancestor(
        of: find.text('RSI 14'),
        matching: find.byType(BarisTeknikal),
      );
      final nilaiPanel = tester
          .widgetList<Text>(
              find.descendant(of: baris.first, matching: find.byType(Text)))
          .map((t) => t.data ?? '')
          .firstWhere((s) => RegExp(r'^\d{1,3},\d$').hasMatch(s));
      expect(nilaiPanel, rsiPemindai);
    });
  });

  group('RSI ekstrem: kata selain warna', () {
    testWidgets('jenuh beli dan jenuh jual tampil sebagai kata di pemindai',
        (tester) async {
      await _buka(tester, harga: const _HargaRsiEkstrem());
      await _tambah(tester, 'NAIK');
      await _tambah(tester, 'TURN');
      expect(_teks(tester, 'NAIK'), containsAll(['100,0', 'jenuh beli']));
      expect(_teks(tester, 'TURN'), containsAll(['0,0', 'jenuh jual']));
    });
  });

  group('saham baru (backfill): semua "-", bukan 0', () {
    testWidgets('baris BARU tampil "backfill" dan "-" di semua kolom nilai',
        (tester) async {
      await _buka(tester);
      await _tambah(tester, kodeBaruContoh);
      final t = _teks(tester, kodeBaruContoh);
      expect(t, contains('backfill'));
      // Kode, backfill, lalu 9 kolom nilai semuanya "-".
      expect(t.where((s) => s == '-').length, 9, reason: '$t');
      expect(t.contains('0'), isFalse);
      expect(t.any((s) => s.contains('▲') || s.contains('▼') || s.contains('◆')),
          isFalse);
      expect(t.any((s) => s.endsWith('×')), isFalse);
    });
  });
}
