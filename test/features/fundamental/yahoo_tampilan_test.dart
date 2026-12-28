// Tampilan fundamental Yahoo (perkiraan) di Detail dan tab Fundamental.
// Angka di sini karangan, bukan data perusahaan mana pun.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/data/models/fundamental_models.dart';
import 'package:zystock/data/repositories/fundamental_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/detail/tab_detail.dart';
import 'package:zystock/features/fundamental/layar_fundamental.dart';
import 'package:zystock/features/fundamental/panel_kpi.dart';
import 'package:zystock/features/fundamental/ringkas_fundamental.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/shell/tab_halaman.dart';

import '../shell/fake_harga.dart';

final _diambil = DateTime.utc(2026, 11, 17, 13, 25);

/// TLKM: Yahoo (bukan ber-B). CUAN: Stockbit. Selain itu tanpa baris.
class _Fundamental implements FundamentalRepository {
  const _Fundamental();

  @override
  Future<DataFundamental> baca(String ticker) async {
    final source = switch (ticker) {
      'TLKM' => 'yahoo-timeseries',
      'CUAN' => 'stockbit-keystats',
      _ => null,
    };
    if (source == null) return DataFundamental.kosong;
    return DataFundamental(
      snapshot: FundamentalSnapshot(
        ticker: ticker,
        periodeKode: '2026-Q3',
        epsTtm: 100,
        nilaiBukuPerSaham: 500,
        dividenTtm: 0,
        sahamBeredar: 1e9,
        roeTtm: 0.2,
        freeFloat: ticker == 'CUAN' ? 0.3 : null,
        der: 0.5,
        kualitas: 'lengkap',
        source: source,
        capturedAt: _diambil,
      ),
      kuartal: [
        for (final (i, p) in [
          '2025-Q3',
          '2025-Q4',
          '2026-Q1',
          '2026-Q2',
          '2026-Q3',
        ].indexed)
          KuartalLaba(
            periodeKode: p,
            labaBersih: (10 + i) * 1e9,
            pendapatan: 100e9,
            kualitas: 'lengkap',
            source: source,
            capturedAt: _diambil,
          ),
      ],
    );
  }
}

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.kode);

  final String kode;

  @override
  String build() => kode;
}

Future<ProviderContainer> _buka(
  WidgetTester tester, {
  required String terpilih,
  String tab = 'Detail saham',
  Size ukuran = const Size(1440, 2000),
}) async {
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
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        watchlistRepositoryProvider.overrideWithValue(watchlist),
        fundamentalRepositoryProvider.overrideWithValue(const _Fundamental()),
        sahamTerpilihProvider.overrideWith(() => _Terpilih(terpilih)),
      ],
      child: const ZyStockApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(
    find.descendant(of: find.byType(TabHalaman), matching: find.text(tab)),
  );
  await tester.pumpAndSettle();
  if (tab == 'Detail saham') {
    await tester.ensureVisible(find.byType(BilahTabDetail));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(BilahTabDetail),
        matching: find.text('Fundamental'),
      ),
    );
    await tester.pumpAndSettle();
  }
  return ProviderScope.containerOf(tester.element(find.byType(TabHalaman)));
}

String _teks(WidgetTester tester, String kunci) =>
    tester.widget<Text>(find.byKey(ValueKey(kunci))).data!;

Finder _di(Type panel, Finder f) =>
    find.descendant(of: find.byType(panel), matching: f);

Finder get _tag => find.text('PERKIRAAN');

Future<void> _lihatLengkap(WidgetTester tester) async {
  await tester.tap(_di(RingkasFundamental, find.text('Lihat lengkap ›')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Detail, saham Yahoo: sumber dan tag perkiraan', (tester) async {
    await _buka(tester, terpilih: 'TLKM');
    expect(
      _teks(tester, 'sumber-ringkas'),
      'Yahoo · 2026-Q3 · diambil 17 Nov 2026',
    );
    // PER, PBV, ROE, kapitalisasi, yield; free float "-" tanpa tag.
    expect(_di(RingkasFundamental, _tag), findsNWidgets(5));
    expect(_teks(tester, 'ringkas-Dividend yield'), '0,00%');
    expect(_teks(tester, 'ringkas-Free float'), '-');
    expect(_teks(tester, 'yoy-laba'), endsWith('(perkiraan)'));
    // Grafik ringkas menyebut sumber kuartalnya sendiri.
    expect(
      _teks(tester, 'sumber-batang'),
      'Yahoo · 2025-Q3 sampai 2026-Q3 · diambil 17 Nov 2026',
    );
  });

  testWidgets('"Lihat lengkap" terbuka untuk saham non-B', (tester) async {
    final wadah = await _buka(tester, terpilih: 'TLKM');
    expect(find.text('hanya saham ber-B'), findsNothing);
    await _lihatLengkap(tester);
    expect(find.byType(LayarFundamental), findsOneWidget);
    expect(wadah.read(sahamTerpilihProvider), 'TLKM');
    // Chip ber-B tetap, ditambah saham yang sedang dipilih.
    expect(find.byKey(const ValueKey('chip-fund-CUAN')), findsOneWidget);
    expect(find.byKey(const ValueKey('chip-fund-TLKM')), findsOneWidget);
    expect(_teks(tester, 'kpi-PBV'), isNot('-'));
    expect(
      _teks(tester, 'sumber-kpi'),
      'TTM · Yahoo · 2026-Q3 · diambil 17 Nov 2026',
    );
    expect(_di(PanelKpi, _tag), findsNWidgets(5));
    expect(
      _teks(tester, 'sumber-skala'),
      'Yahoo · 2026-Q3 · diambil 17 Nov 2026',
    );
    // PER, PBV, ROE, DER pada skala.
    expect(find.text('perkiraan'), findsNWidgets(4));
    expect(
      _teks(tester, 'sumber-kuartal'),
      startsWith('Yahoo · 2025-Q3 sampai 2026-Q3 · diambil 17 Nov 2026'),
    );
    expect(
      find.bySemanticsLabel(RegExp(r'Q3 2026: .*, perkiraan')),
      findsOneWidget,
    );
    expect(find.text('Pendapatan dan laba bersih · 5 kuartal'), findsOneWidget);
    expect(find.textContaining('Periode Yahoo: 2026-Q3'), findsOneWidget);
  });

  testWidgets('saham Stockbit: sumber disebut, tanpa tag perkiraan', (
    tester,
  ) async {
    await _buka(tester, terpilih: 'CUAN');
    expect(
      _teks(tester, 'sumber-ringkas'),
      'Stockbit · 2026-Q3 · diambil 17 Nov 2026',
    );
    expect(_tag, findsNothing);
    await _lihatLengkap(tester);
    expect(_tag, findsNothing);
    expect(find.text('perkiraan'), findsNothing);
    expect(_teks(tester, 'sumber-kuartal'), startsWith('Stockbit · '));
  });

  testWidgets('tanpa baris: kosong dengan "-", tetap bisa dibuka', (
    tester,
  ) async {
    await _buka(tester, terpilih: 'BAIK');
    expect(_teks(tester, 'ringkas-PBV'), '-');
    expect(find.byKey(const ValueKey('sumber-ringkas')), findsNothing);
    await _lihatLengkap(tester);
    expect(find.byKey(const ValueKey('chip-fund-BAIK')), findsOneWidget);
    expect(_teks(tester, 'kpi-PBV'), '-');
    expect(find.textContaining('KOSONG'), findsWidgets);
    expect(_tag, findsNothing);
  });

  testWidgets('IHSG terpilih lalu tab penuh: saham pertama dipakai (DD41)', (
    tester,
  ) async {
    final wadah = await _buka(
      tester,
      terpilih: kodeIhsgYahoo,
      tab: 'Fundamental',
    );
    expect(find.byKey(const ValueKey('chip-fund-^JKSE')), findsNothing);
    final kode = wadah.read(sahamTerpilihProvider);
    expect(kode, isNot(kodeIhsgYahoo));
    expect(find.byKey(ValueKey('chip-fund-$kode')), findsOneWidget);
  });

  for (final tab in ['Detail saham', 'Fundamental']) {
    testWidgets('tidak overflow pada 1280 x 700 (Yahoo, $tab)', (tester) async {
      await _buka(
        tester,
        terpilih: 'TLKM',
        tab: tab,
        ukuran: const Size(1280, 700),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
