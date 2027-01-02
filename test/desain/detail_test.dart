// Halaman Detail saham baris 1 (DD60 sampai DD66) terhadap kanvas 06, 06b, 06h.
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/panel_watchlist_detail.dart';
import 'package:zystock/features/detail/tab_detail.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/features/utama/chart/baris_detail.dart';

import '../features/shell/fake_harga.dart';
import 'gambar_desain.dart';
import 'kotak_uji.dart';

const String _folderHasil = 'docs/2026-12-28/desain-desktop/hasil';

/// Rabu 23 Des 2026 22.00 WIB.
final DateTime _sekarang = DateTime.utc(2026, 12, 23, 15);

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

/// Harga gagal dibaca.
class _HargaGagal implements HargaRepository {
  const _HargaGagal();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async =>
      throw StateError('jaringan putus');

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async => null;
}

/// Harga contoh dikali [kali]; [sisa] membatasi jumlah bar.
class _HargaUbah implements HargaRepository {
  const _HargaUbah({this.kali = 1, this.sisa});

  final double kali;
  final int? sisa;

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    final asli = await const HargaTiruan().bar(ticker, jumlah: jumlah);
    double? k(double? v) => v == null ? null : (v * kali).roundToDouble();
    final hasil = [
      for (final b in asli)
        PriceBar(
          ticker: b.ticker,
          tradeDate: b.tradeDate,
          open: k(b.open),
          high: k(b.high),
          low: k(b.low),
          close: k(b.close),
          volume: b.volume,
          source: b.source,
        ),
    ];
    final n = sisa;
    return n == null || hasil.length <= n
        ? hasil
        : hasil.sublist(hasil.length - n);
  }

  @override
  Future<FreshnessRow?> kesegaran(String ticker) =>
      const HargaTiruan().kesegaran(ticker);
}

Future<ProviderContainer> _buka(
  WidgetTester tester, {
  double lebar = 1440,
  double tinggi = 2600,
  HargaRepository harga = const HargaTiruan(),
  Key? kunciGambar,
  List<Override> tambahan = const [],
}) async {
  await muatFontAsli(tester);
  tester.view.physicalSize = Size(lebar, tinggi);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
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
        sahamTerpilihProvider.overrideWith(_Terpilih.new),
        sumberJamProvider.overrideWithValue(() => _sekarang),
        ...tambahan,
      ],
      child: RepaintBoundary(key: kunciGambar, child: const ZyStockApp()),
    ),
  );
  final wadah = ProviderScope.containerOf(
    tester.element(find.byType(ZyStockApp)),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(TabHalaman))).go(rutDetail);
  await tester.pumpAndSettle();
  return wadah;
}

Finder _k(String kunci) => find.byKey(ValueKey(kunci));
Finder _di(String kunci, Finder f) =>
    find.descendant(of: _k(kunci), matching: f);

Future<void> _tekan(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Tombol toolbar chart berteks [label].
Finder _chip(String label) => _di('dd-toolbar-chart', find.text(label));

Size _gambar(WidgetTester tester) =>
    tester.getSize(_di('dd-panel-chart', _k('area-gambar-chart')));

int _hari(WidgetTester tester) => int.parse(
  tester.widget<Text>(_k('teks-hari-terlihat')).data!.split(' ').first,
);

const Map<String, String> _kunciPanel = {
  'Watchlist': 'dd-panel-saham',
  '(tanpa judul)': 'dd-panel-chart',
  'Teknikal': 'dd-panel-kanan',
};

/// Panel baris 1 pada [artboard] (yang berawal di y 138), tingginya dikurangi
/// baris "Tanda" milik BUY SELL (DD60).
void _periksaBaris1(WidgetTester tester, String artboard) {
  var diperiksa = 0;
  for (final p in bacaKotak(artboard)) {
    final kunci = _kunciPanel[p.panel];
    if (kunci == null || p.kotak.top != 138) continue;
    final r = tester.getRect(_k(kunci));
    expect(r.left, closeTo(p.kotak.left, 1), reason: '${p.panel} x');
    expect(r.top, closeTo(p.kotak.top, 1), reason: '${p.panel} y');
    expect(r.width, closeTo(p.kotak.width, 1), reason: '${p.panel} lebar');
    expect(
      r.height,
      closeTo(p.kotak.height, 1),
      reason: '${p.panel} tinggi',
    );
    diperiksa++;
  }
  expect(diperiksa, greaterThanOrEqualTo(2), reason: artboard);
}

void main() {
  group('DD60, DD61, DD66 letak', () {
    testWidgets('06, 06b (Perbesar), dan 06h (panel saham tertutup)', (
      tester,
    ) async {
      await _buka(tester);
      _periksaBaris1(tester, '06-detail-broker');
      expect(_gambar(tester).height, 494);
      expect(tester.getSize(_k('dd-toolbar-chart')).height, 39);

      await _tekan(tester, _k('dd-perbesar'));
      _periksaBaris1(tester, '06b-detail-chart-besar');
      expect(_gambar(tester).height, 494 + 190);
      expect(_di('dd-toolbar-chart', find.text('Kecilkan')), findsOneWidget);
      await _tekan(tester, _k('dd-perbesar'));

      await _tekan(tester, _k('dd-tombol-panel-saham'));
      expect(_k('dd-panel-saham'), findsNothing);
      _periksaBaris1(tester, '06h-detail-watchlist-tertutup');
      expect(tester.takeException(), isNull);
    });

    for (final lebar in [1080.0, 1280.0, 1440.0, 1920.0]) {
      testWidgets('tanpa overflow pada ${lebar.toInt()} px', (tester) async {
        final wadah = await _buka(tester, lebar: lebar, tinggi: 768);
        for (final saham in [true, false]) {
          for (final besar in [false, true]) {
            for (final tab in TabKanan.values) {
              wadah.read(tabKananProvider.notifier).pilih(tab);
              await tester.pumpAndSettle();
              expect(
                tester.takeException(),
                isNull,
                reason: 'saham $saham besar $besar ${tab.name}',
              );
            }
            await _tekan(tester, _k('dd-perbesar'));
          }
          await _tekan(tester, _k('dd-tombol-panel-saham'));
        }
        // Tombol di kedua ujung toolbar tetap di dalam panel.
        final chart = tester.getRect(_k('dd-panel-chart'));
        for (final kunci in ['dd-tombol-panel-saham', 'dd-perbesar']) {
          final r = tester.getRect(_k(kunci));
          expect(r.left, greaterThanOrEqualTo(chart.left), reason: kunci);
          expect(r.right, lessThanOrEqualTo(chart.right), reason: kunci);
        }
      });
    }
  });

  group('DD63, DD64 toolbar dan nilai', () {
    testWidgets('pada 1440 semua tombol tampil utuh dalam satu baris', (
      tester,
    ) async {
      await _buka(tester);
      final kanan = tester.getRect(_k('dd-perbesar')).left;
      final label = [
        '30H',
        '60H',
        '90H',
        '120H',
        'MA 20',
        'MA 50',
        'Bollinger',
        'S/R',
        'Fibo',
        'Gap',
        'Volume',
        'Stoch RSI',
        'MACD',
      ];
      var sebelum = tester.getRect(_k('dd-tombol-panel-saham')).right;
      for (final l in label) {
        final r = tester.getRect(
          find.ancestor(of: _chip(l), matching: find.byType(ChipChart)),
        );
        expect(r.left, greaterThan(sebelum), reason: l);
        expect(r.right, lessThanOrEqualTo(kanan), reason: l);
        sebelum = r.right;
      }
    });

    testWidgets('tiap tombol indikator dan rentang bekerja', (tester) async {
      await _buka(tester);
      final semantik = tester.ensureSemantics();
      for (final l in ['MA 20', 'MA 50', 'Bollinger', 'S/R', 'Fibo', 'Gap']) {
        final dulu = find.bySemanticsLabel('$l tampil').evaluate().isNotEmpty;
        await _tekan(tester, _chip(l));
        expect(
          find.bySemanticsLabel('$l ${dulu ? 'tersembunyi' : 'tampil'}'),
          findsOneWidget,
          reason: l,
        );
      }
      for (final l in ['Volume', 'Stoch RSI', 'MACD']) {
        await _tekan(tester, _chip(l));
        expect(find.bySemanticsLabel('$l tersembunyi'), findsOneWidget);
      }
      await _tekan(tester, _chip('30H'));
      final n30 = _hari(tester);
      await _tekan(tester, _chip('120H'));
      expect(_hari(tester), greaterThan(n30));
      expect(tester.takeException(), isNull);
      semantik.dispose();
    });

    testWidgets('di 1080 deretan indikator digulir, ujungnya tetap', (
      tester,
    ) async {
      await _buka(tester, lebar: 1080);
      final sebelum = tester.getRect(_k('dd-perbesar'));
      final macd = tester.getRect(_chip('MACD')).left;
      await tester.drag(_k('dd-gulir-indikator'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(_chip('MACD')).left, lessThan(macd));
      expect(tester.getRect(_k('dd-perbesar')), sebelum);
    });

    testWidgets('nilai B T R P, volume, dan MA satu baris di atas grafik', (
      tester,
    ) async {
      // Tinggi 900: halaman bergulir, jadi bilah gulir mengambil ruang kanan.
      await _buka(tester, tinggi: 900);
      final nilai = _di('dd-baris-nilai', find.textContaining('Vol '));
      expect(nilai, findsOneWidget);
      final ma = _di('dd-baris-nilai', find.textContaining('MA20 '));
      expect(tester.getCenter(ma).dy, closeTo(tester.getCenter(nilai).dy, 4));
      // Utuh dan satu baris.
      final p = tester.renderObject<RenderParagraph>(nilai);
      expect(
        p.getMaxIntrinsicWidth(double.infinity),
        lessThanOrEqualTo(p.size.width + 0.5),
      );
      expect(tester.getSize(_k('dd-baris-nilai')).height, 24);
      expect(
        tester.getRect(_k('dd-baris-nilai')).bottom,
        lessThanOrEqualTo(tester.getRect(_k('area-gambar-chart')).top),
      );
    });

    testWidgets('kursor di grafik: nilai Stoch dan MACD hari itu; scroll '
        'mengubah zoom', (tester) async {
      await _buka(tester);
      final area = tester.getRect(_k('area-gambar-chart'));
      expect(find.textContaining('Stoch %K'), findsNothing);
      final tetikus = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await tetikus.addPointer(location: Offset.zero);
      addTearDown(tetikus.removePointer);
      await tetikus.moveTo(area.center);
      await tester.pumpAndSettle();
      expect(find.textContaining('Stoch %K'), findsOneWidget);
      expect(find.textContaining('Hist '), findsOneWidget);
      await tetikus.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(find.textContaining('Stoch %K'), findsNothing);

      final dulu = _hari(tester);
      await tester.sendEventToBinding(
        PointerScrollEvent(
          position: area.center,
          scrollDelta: const Offset(0, -120),
        ),
      );
      await tester.pumpAndSettle();
      expect(_hari(tester), lessThan(dulu));
    });
  });

  group('DD65 panel kanan', () {
    testWidgets('dua tab, diingat saat ganti saham dan halaman; sel Sinyal '
        'membuka Teknikal', (tester) async {
      final wadah = await _buka(tester);
      expect(_di('dd-panel-kanan', find.text('Indikator')), findsOneWidget);
      await _tekan(tester, _k('dd-tab-kanan-broker'));
      expect(wadah.read(tabKananProvider), TabKanan.broker);
      expect(_di('dd-panel-kanan', find.text('Indikator')), findsNothing);

      wadah.read(sahamTerpilihProvider.notifier).pilih('BBRI');
      await tester.pumpAndSettle();
      expect(wadah.read(tabKananProvider), TabKanan.broker);

      GoRouter.of(tester.element(find.byType(TabHalaman))).go(rutIhsg);
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(TabHalaman))).go(rutDetail);
      await tester.pumpAndSettle();
      expect(wadah.read(tabKananProvider), TabKanan.broker);

      wadah.read(mintaTeknikalProvider.notifier).minta();
      await tester.pumpAndSettle();
      expect(wadah.read(tabKananProvider), TabKanan.teknikal);
      expect(_di('dd-panel-kanan', find.text('Indikator')), findsOneWidget);
    });

    testWidgets('komponen skor dua kolom (baris 22), indikator baris 33, '
        'tanpa tergulir', (tester) async {
      await _buka(tester);
      Finder t(String s) => _di('dd-panel-kanan', find.text(s));
      expect(
        tester.getCenter(t('MA20 vs MA50')).dy,
        tester.getCenter(t('Harga vs MA20')).dy,
      );
      expect(
        tester.getCenter(t('Stoch RSI')).dy -
            tester.getCenter(t('Harga vs MA20')).dy,
        22,
      );
      expect(
        tester.getCenter(t('MA20 / MA50')).dy -
            tester.getCenter(t('Tutup vs MA20')).dy,
        33,
      );
      expect(
        tester.getRect(t('Resist terdekat (pivot)')).bottom,
        lessThan(tester.getRect(_k('dd-panel-kanan')).bottom),
      );
      expect(t('Support terdekat (pivot)'), findsOneWidget);
      // LB8: keterangan jadi tanggal penutupan, sisanya di tooltip.
      expect(
        find.byTooltip('Aturan sinyal belum di-backtest.'),
        findsOneWidget,
      );
    });
  });

  group('DD101, DD102 keadaan', () {
    testWidgets('harga gagal: bingkai sama, tombol toolbar tetap ada', (
      tester,
    ) async {
      await _buka(tester, harga: const _HargaGagal());
      _periksaBaris1(tester, '06-detail-broker');
      expect(_k('dd-tombol-panel-saham'), findsOneWidget);
      expect(_k('dd-perbesar'), findsOneWidget);
      expect(find.text('CHART GAGAL DIMUAT'), findsOneWidget);
      expect(find.text('HARGA GAGAL DIMUAT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('saham dengan sedikit bar: "-" dan catatan, tanpa galat', (
      tester,
    ) async {
      await _buka(tester, harga: const _HargaUbah(sisa: 8));
      _periksaBaris1(tester, '06-detail-broker');
      expect(
        _di('dd-panel-chart', find.textContaining('belum cukup untuk')),
        findsOneWidget,
      );
      expect(_di('dd-baris-nilai', find.text('MA20 -')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final kali in [30.0, 300.0]) {
      testWidgets('harga besar (×${kali.toInt()}) utuh di panel saham', (
        tester,
      ) async {
        await _buka(tester, harga: _HargaUbah(kali: kali));
        final teks = find.descendant(
          of: _k('tutup-BBCA'),
          matching: find.byType(Text),
        );
        final p = tester.renderObject<RenderParagraph>(teks);
        expect(p.didExceedMaxLines, isFalse);
        final isi = tester.widget<Text>(teks).data!;
        expect(isi.replaceAll('.', '').length, greaterThanOrEqualTo(5));
        // Ubah juga utuh.
        final ubah = tester.renderObject<RenderParagraph>(
          find
              .descendant(
                of: find.ancestor(
                  of: _k('tutup-BBCA'),
                  matching: find.byType(BarisWatchlistDetail),
                ),
                matching: find.textContaining('%'),
              )
              .first,
        );
        expect(
          ubah.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(ubah.size.width + 0.5),
        );
        // Tidak diperkecil: lebar teks muat di selnya.
        expect(
          p.getMaxIntrinsicWidth(double.infinity),
          lessThanOrEqualTo(tester.getSize(_k('tutup-BBCA')).width + 0.5),
          reason: isi,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('gambar halaman untuk dibandingkan dengan acuan', (tester) async {
    final minta = Platform.environment['ZY_GAMBAR_DESAIN'];
    if (minta != 'D7') return;
    final kunci = GlobalKey();
    await _buka(tester, kunciGambar: kunci, tinggi: 1600);
    await simpanGambar(tester, kunci, '$_folderHasil/D7/06-detail-broker.png');
    await _tekan(tester, _k('dd-tab-kanan-broker'));
    await simpanGambar(
      tester,
      kunci,
      '$_folderHasil/D7/06c-detail-panel-broker.png',
    );
    await _tekan(tester, _k('dd-tab-kanan-teknikal'));
    await _tekan(tester, _k('dd-tombol-panel-saham'));
    await _tekan(tester, _k('dd-perbesar'));
    await simpanGambar(
      tester,
      kunci,
      '$_folderHasil/D7/06bh-besar-tertutup.png',
    );
  });
}
