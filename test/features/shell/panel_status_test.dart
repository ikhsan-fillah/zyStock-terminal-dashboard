import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/keadaan_broker.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/status/sumber_status.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/market_signal.dart';
import 'package:zystock/data/models/ml_cycle.dart';
import 'package:zystock/data/models/ml_model_info.dart';
import 'package:zystock/data/models/ml_prediction.dart';
import 'package:zystock/data/models/news_item.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/berita_repository.dart';
import 'package:zystock/data/repositories/broker_repository_contoh.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/ml_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/berita/data_berita.dart';
import 'package:zystock/features/berita/panel_berita.dart';
import 'package:zystock/features/detail/broker/panel_broker_net10.dart';
import 'package:zystock/features/detail/broker/panel_broker_summary.dart';
import 'package:zystock/features/detail/panel_teknikal_detail.dart';
import 'package:zystock/features/shell/bar_status.dart';
import 'package:zystock/bersama/data_status.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/swing/data_swing.dart';
import 'package:zystock/features/utama/data_utama.dart';
import 'package:zystock/features/utama/ml/panel_ml.dart';
import 'package:zystock/features/utama/panel_chart.dart';
import 'package:zystock/features/utama/teknikal/panel_teknikal.dart';
import 'package:zystock/ui/komponen/zy_empty_state.dart';
import 'package:zystock/ui/komponen/zy_status_tag.dart';

import 'fake_harga.dart';

/// Aturan dua arah (P14): setiap panel punya tampilan untuk status yang bisa
/// dicapai sumbernya, tidak crash, dan tidak kosong tanpa penjelasan.
///
/// Bar status diuji untuk SEMUA lima status pada SEMUA enam sumber. Panel
/// diuji untuk setiap status yang bisa dicapai lewat datanya; status yang
/// secara desain tidak dapat dihasilkan sumbernya dicatat di [_tidakTercapai]
/// dan diuji di tingkat komponen (ZyStatusTag dan ZyEmptyState untuk lima
/// status).

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this._awal);
  final String _awal;
  @override
  String build() => _awal;
}

/// Harga dengan status view dan bar yang bisa diatur.
class _Harga implements HargaRepository {
  const _Harga({this.status, this.last, this.bar_ = true});

  final String? status;
  final DateTime? last;
  final bool bar_;

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async =>
      bar_ ? const HargaRepositoryContoh().bar(ticker, jumlah: jumlah) : [];

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async => status == null
      ? null
      : FreshnessRow(
          ticker: ticker,
          isMacro: false,
          lastDate: last ?? DateTime.utc(2026, 11, 17),
          refDate: DateTime.utc(2026, 11, 17),
          lagDays: 0,
          nBars: 1300,
          status: status,
        );
}

/// ML dengan prediksi pada tanggal tertentu (atau kosong).
class _Ml implements MlRepository {
  const _Ml(this.tanggal);

  final DateTime? tanggal;

  static const _versi = 'ml-logit-ta-tb10-2026-11-01';

  @override
  Future<List<MlModelInfo>> semuaModel() async => [
    MlModelInfo(
      version: _versi,
      trainedAt: DateTime.utc(2026, 11, 6),
      horizonDays: 10,
      isActive: true,
    ),
  ];

  @override
  Future<List<MlModelInfo>> modelAktif() => semuaModel();

  @override
  Future<List<MlPrediction>> prediksiKalibrasi(String modelVersion,
          {int batas = 5000}) async =>
      const [];

  @override
  Future<List<MlPrediction>> prediksi(
    String ticker, {
    int batas = 30,
    String? modelVersion,
  }) async => tanggal == null
      ? []
      : [
          MlPrediction(
            ticker: ticker,
            tradeDate: tanggal!,
            modelVersion: _versi,
            horizonDays: 10,
            probUp: 0.35,
            baseRate: 0.27,
            signal: SinyalMl.peluang,
            createdAt: tanggal!.add(const Duration(hours: 13)),
          ),
        ];

  @override
  Future<List<MlPrediction>> prediksiSelesai(
    String modelVersion, {
    int batas = 5000,
  }) async => [];

  @override
  Future<List<MlCycle>> siklus(String ticker) async => const [];

  @override
  Future<List<MarketSignal>> sinyalPasar({int batas = 30}) async => const [];
}

class _Berita implements BeritaRepository {
  const _Berita(this.isi);
  final List<NewsItem> isi;
  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) async =>
      isi;
}

const _sample = AppConfig(
  supabaseUrl: '',
  supabasePublishableKey: '',
  modeMentah: 'sample',
);
const _live = AppConfig(
  supabaseUrl: 'https://contoh.invalid',
  supabasePublishableKey: 'bukan-kunci',
  modeMentah: 'live',
);

Future<void> _pasang(
  WidgetTester tester,
  Widget panel, {
  String kode = 'BBCA',
  List<Override> tambahan = const [],
  HargaRepository harga = const HargaTiruan(),
  AppConfig config = _sample,
  double lebar = 396,
  double tinggi = 700,
}) async {
  tester.view.physicalSize = const Size(1200, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        hargaRepositoryProvider.overrideWithValue(harga),
        watchlistRepositoryProvider.overrideWithValue(
          WatchlistRepositoryContoh(),
        ),
        sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
        ...tambahan,
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(width: lebar, height: tinggi, child: panel),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Syarat inti: tidak ada galat tata letak, dan panel punya penanda status
/// atau kotak penjelasan (tidak kosong tanpa kata).
void _periksaAdaPenjelasan(WidgetTester tester, String konteks) {
  expect(tester.takeException(), isNull, reason: konteks);
  final adaTag = find.byType(ZyStatusTag).evaluate().isNotEmpty;
  final adaKotak = find.byType(ZyEmptyState).evaluate().isNotEmpty;
  expect(
    adaTag || adaKotak,
    isTrue,
    reason: '$konteks: tidak ada tag status maupun kotak penjelasan',
  );
}

/// Status yang secara desain tidak dihasilkan sumbernya (dicatat, bukan
/// dilewati diam-diam). Panelnya tetap punya tampilan lewat komponen bersama.
const _tidakTercapai = {
  'Harga (chart, teknikal)': [
    FreshnessStatus.sebagian, // v_price_freshness hanya segar/terlambat/basi
    FreshnessStatus.dimatikan, // harga tidak punya saklar
  ],
  'ML': [FreshnessStatus.sebagian, FreshnessStatus.dimatikan],
  'Berita': [FreshnessStatus.sebagian],
};

void main() {
  group('komponen bersama: lima status', () {
    for (final st in FreshnessStatus.values) {
      testWidgets('ZyStatusTag dan ZyEmptyState untuk ${st.name}', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  ZyStatusTag(st),
                  SizedBox(
                    width: 300,
                    height: 200,
                    child: ZyEmptyState(
                      judul: 'Judul ${st.name}',
                      penjelasan: 'Penjelasan ${st.name}',
                      status: st,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        expect(find.text('${st.ikon} ${st.label}'), findsWidgets);
        expect(find.text('Penjelasan ${st.name}'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    test('ikon bentuk dan kata ada untuk setiap status (bukan warna saja)', () {
      for (final st in FreshnessStatus.values) {
        expect(st.ikon, isNotEmpty);
        expect(st.label, isNotEmpty);
      }
    });
  });

  group('bar status: lima status pada enam sumber', () {
    final sumber = <String, Provider<StatusSumberAsync>>{
      'Harga': statusHargaProvider,
      'ML': statusMlProvider,
      'Broker': statusBrokerProvider,
      'Berita': statusSumberBeritaProvider,
      'Analisa Claude': statusAnalisaProvider,
      'Status swing': statusSwingProvider,
    };

    for (final st in FreshnessStatus.values) {
      testWidgets('semua sumber berstatus ${st.name}', (tester) async {
        await _pasang(
          tester,
          const BarStatus(),
          lebar: 1200,
          tinggi: 26,
          tambahan: [
            for (final p in sumber.values)
              p.overrideWithValue(
                AsyncData(
                  statusDenganKata(
                    status: st,
                    tanggal: DateTime.utc(2026, 11, 17),
                  ),
                ),
              ),
          ],
        );
        for (final nama in sumber.keys) {
          expect(find.text(nama), findsOneWidget);
          // Bentuk dan kata (aturan f), bukan warna saja.
          for (final teks in [st.ikon, st.label.toLowerCase()]) {
            expect(
              find.descendant(
                of: find.byKey(ValueKey('status-$nama')),
                matching: find.text(teks),
              ),
              findsOneWidget,
              reason: '$nama: $teks',
            );
          }
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('memuat dan galat terlihat, tidak dianggap segar', (
      tester,
    ) async {
      await _pasang(
        tester,
        const BarStatus(),
        lebar: 1200,
        tinggi: 26,
        tambahan: [
          statusHargaProvider.overrideWithValue(const AsyncLoading()),
          statusMlProvider.overrideWithValue(
            AsyncError(StateError('x'), StackTrace.empty),
          ),
        ],
      );
      expect(find.text('memuat'), findsOneWidget);
      expect(find.text('gagal dibaca'), findsOneWidget);
    });

    testWidgets('mode live: Berita dimatikan, Analisa kosong, Broker kosong', (
      tester,
    ) async {
      await _pasang(
        tester,
        const BarStatus(),
        lebar: 1200,
        tinggi: 26,
        config: _live,
        harga: const _Harga(status: 'segar'),
        tambahan: [
          beritaDinyalakanProvider.overrideWithValue(false),
          // Selasa 17 Nov 2026 21:00 WIB, bukan jam komputer.
          waktuSekarangProvider.overrideWithValue(
            DateTime.utc(2026, 11, 17, 14),
          ),
          mlRepositoryProvider.overrideWithValue(const _Ml(null)),
          swingDasarProvider.overrideWith((ref) async => const []),
        ],
      );
      Finder kata(String nama, String teks) => find.descendant(
        of: find.byKey(ValueKey('status-$nama')),
        matching: find.text(teks),
      );
      expect(kata('Berita', 'dimatikan'), findsOneWidget);
      expect(kata('ML', 'kosong'), findsOneWidget);
      // Broker tidak dipalsukan di sini (terbaca galat), jadi tidak diperiksa.
      expect(kata('Analisa Claude', 'kosong'), findsOneWidget);
      expect(kata('Harga', 'segar'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('panel Harga: chart, teknikal (utama dan detail)', () {
    final kasus = <String, (_Harga, FreshnessStatus)>{
      'segar': (const _Harga(status: 'segar'), FreshnessStatus.segar),
      'basi': (
        _Harga(status: 'basi', last: DateTime.utc(2026, 11, 11)),
        FreshnessStatus.basi,
      ),
      'kosong (tanpa bar)': (
        const _Harga(status: null, bar_: false),
        FreshnessStatus.kosong,
      ),
    };

    for (final e in kasus.entries) {
      testWidgets('PanelTeknikal ${e.key}', (tester) async {
        await _pasang(tester, const PanelTeknikal(), harga: e.value.$1);
        _periksaAdaPenjelasan(tester, 'PanelTeknikal ${e.key}');
      });
      testWidgets('PanelTeknikalDetail ${e.key}', (tester) async {
        await _pasang(tester, const PanelTeknikalDetail(), harga: e.value.$1);
        _periksaAdaPenjelasan(tester, 'PanelTeknikalDetail ${e.key}');
      });
      testWidgets('JudulHarga ${e.key}', (tester) async {
        final harga = e.value.$1;
        final bar = await harga.bar('BBCA');
        final baris = await harga.kesegaran('BBCA');
        await _pasang(
          tester,
          JudulHarga(kode: 'BBCA', bar: bar, kesegaran: baris),
        );
        _periksaAdaPenjelasan(tester, 'JudulHarga ${e.key}');
        expect(
          find.textContaining('HARGA ${e.value.$2.label}'),
          findsOneWidget,
        );
      });
    }

    testWidgets('basi menyebut tertinggal berapa hari bursa', (tester) async {
      await _pasang(
        tester,
        const PanelTeknikal(),
        harga: _Harga(status: 'basi', last: DateTime.utc(2026, 11, 11)),
      );
      // Rabu 11 Nov ke Selasa 17 Nov = 4 hari bursa.
      expect(find.textContaining('HARGA BASI · 4 HARI BURSA'), findsOneWidget);
    });
  });

  group('panel ML', () {
    final acuan = DateTime.utc(2026, 11, 17);
    final kasus = <String, (_Ml, FreshnessStatus)>{
      'segar': (_Ml(acuan), FreshnessStatus.segar),
      'basi': (_Ml(DateTime.utc(2026, 11, 12)), FreshnessStatus.basi),
      'kosong': (const _Ml(null), FreshnessStatus.kosong),
    };
    for (final e in kasus.entries) {
      testWidgets('PanelMl ${e.key}', (tester) async {
        await _pasang(
          tester,
          const PanelMl(),
          lebar: 560,
          tinggi: 900,
          tambahan: [
            mlRepositoryProvider.overrideWithValue(e.value.$1),
            tanggalAcuanProvider.overrideWithValue(acuan),
          ],
        );
        _periksaAdaPenjelasan(tester, 'PanelMl ${e.key}');
        if (e.value.$2 != FreshnessStatus.kosong) {
          expect(
            find.textContaining('PREDIKSI ${e.value.$2.label}'),
            findsOneWidget,
          );
        }
      });
    }
  });

  group('panel Broker: lima keadaan', () {
    for (final k in KeadaanBroker.values) {
      for (final (nama, panel) in [
        ('Summary', const PanelBrokerSummary()),
        ('Net 10 hari', const PanelBrokerNet10()),
      ]) {
        testWidgets('$nama ${k.name}', (tester) async {
          await _pasang(
            tester,
            panel,
            tambahan: [
              brokerRepositoryProvider.overrideWithValue(
                BrokerRepositoryContoh(keadaan: k),
              ),
            ],
          );
          _periksaAdaPenjelasan(tester, '$nama ${k.name}');
        });
      }
    }
  });

  group('panel Berita', () {
    NewsItem item(DateTime ambil) => NewsItem(
      id: 'a1',
      url: 'https://contoh.invalid/a1',
      title: 'Judul a1',
      source: 'CNBC Indonesia',
      publishedAt: ambil,
      fetchedAt: ambil,
    );

    final acuan = DateTime.utc(2026, 11, 17);
    final kasus = <String, (AppConfig, bool, List<NewsItem>, FreshnessStatus)>{
      'dimatikan': (_live, false, const [], FreshnessStatus.dimatikan),
      'kosong': (_sample, true, const [], FreshnessStatus.kosong),
      'segar': (
        _sample,
        true,
        [item(DateTime.utc(2026, 11, 17, 6))],
        FreshnessStatus.segar,
      ),
      'basi': (
        _sample,
        true,
        [item(DateTime.utc(2026, 11, 10, 6))],
        FreshnessStatus.basi,
      ),
    };
    for (final e in kasus.entries) {
      testWidgets('PanelBerita ${e.key}', (tester) async {
        final (config, nyala, isi, status) = e.value;
        await _pasang(
          tester,
          const PanelBerita(),
          lebar: 440,
          config: config,
          tambahan: [
            beritaDinyalakanProvider.overrideWithValue(nyala),
            beritaRepositoryProvider.overrideWithValue(_Berita(isi)),
            tanggalAcuanBeritaProvider.overrideWithValue(acuan),
          ],
        );
        _periksaAdaPenjelasan(tester, 'PanelBerita ${e.key}');
        expect(find.byType(ZyStatusTag), findsWidgets);
        expect(find.textContaining(status.label), findsWidgets);
      });
    }
  });

  test('status yang tidak tercapai dicatat per sumber', () {
    // Dokumentasi yang bisa diuji: setiap catatan menyebut status yang valid.
    for (final daftar in _tidakTercapai.values) {
      for (final st in daftar) {
        expect(FreshnessStatus.values, contains(st));
      }
    }
  });
}
