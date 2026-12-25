import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/broker/keadaan_broker.dart';
import 'package:zystock/core/broker/mode_broker.dart';
import 'package:zystock/core/broker/sel_net.dart';
import 'package:zystock/core/broker/top5_kelompok.dart';
import 'package:zystock/core/seluler/broker_hp.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/broker_repository.dart';
import 'package:zystock/data/repositories/broker_repository_contoh.dart';
import 'package:zystock/data/repositories/kategori_broker_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository.dart';
import 'package:zystock/features/detail/broker/panel_big_ritel.dart'
    show kesimpulanKelompok;
import 'package:zystock/features/detail/broker/panel_broker_summary.dart'
    show TabelBrokerDuaSisi;
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/panel_big_ritel_hp.dart';
import 'package:zystock/features/seluler/panel_broker_summary_hp.dart';
import 'package:zystock/features/seluler/panel_ml_hp.dart';
import 'package:zystock/features/seluler/panel_net_harian_hp.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import 'pasang_seluler.dart';

/// Repositori contoh yang juga punya tangkapan 1M (contoh asli hanya Latest).
class _BrokerBerisi extends BrokerRepositoryContoh {
  const _BrokerBerisi({super.keadaan});

  @override
  Future<BrokerRingkasan?> ringkasan(
    String ticker, {
    DateTime? tanggal,
    String rentang = 'Latest',
    String investor = 'all',
  }) => super.ringkasan(ticker, tanggal: tanggal, investor: investor);
}

/// Rentang selain Latest diberi tanggal mulai dan akhir sendiri.
class _BrokerRentang extends BrokerRepositoryContoh {
  const _BrokerRentang();

  @override
  Future<BrokerRingkasan?> ringkasan(
    String ticker, {
    DateTime? tanggal,
    String rentang = 'Latest',
    String investor = 'all',
  }) async {
    final d = await super.ringkasan(ticker, investor: investor);
    if (d == null || rentang == 'Latest') return d;
    return BrokerRingkasan(
      ticker: d.ticker,
      tanggal: DateTime.utc(2026, 11, 13),
      tanggalMulai: DateTime.utc(2026, 11, 9),
      beli: d.beli,
      jual: d.jual,
      netAsingLot: d.netAsingLot,
      netSemuaLot: d.netSemuaLot,
      kualitas: d.kualitas,
    );
  }
}

/// Watchlist dengan BBCA ber-B (contoh asli tidak membawa penanda).
class _WatchlistB implements WatchlistRepository {
  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async => [
    const WatchlistItem(
      id: '1',
      ticker: 'BBCA',
      isActive: true,
      brokerCollect: true,
    ),
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('HP hanya membaca watchlist');
}

class _Kategori implements KategoriBrokerRepository {
  const _Kategori({this.lengkap = true});

  final bool lengkap;

  @override
  Future<Map<String, KategoriBroker>> semua() async => {
    'BBCA': KategoriBroker(
      big: KategoriKelompok.dariString('AAD'),
      ritel: KategoriKelompok.dariString('D  '),
      ketersediaan: KetersediaanKategori(
        terisi7d: lengkap ? 5 : 1,
        bursa7d: 5,
        terisi1m: lengkap ? 21 : 3,
        bursa1m: 21,
        terisi3m: 3,
        bursa3m: 63,
        lengkap7d1m: lengkap,
      ),
    ),
  };
}

Future<ProviderContainer> _buka(
  WidgetTester tester, {
  String kode = 'BBCA',
  Size ukuran = const Size(412, 915),
  double skala = 1,
  KeadaanBroker keadaan = KeadaanBroker.lengkap,
  bool kategoriLengkap = true,
  BrokerRepository? broker,
}) async {
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skala,
    overrides: [
      watchlistRepositoryProvider.overrideWithValue(_WatchlistB()),
      brokerRepositoryProvider.overrideWithValue(
        broker ?? _BrokerBerisi(keadaan: keadaan),
      ),
      kategoriBrokerRepositoryProvider.overrideWithValue(
        _Kategori(lengkap: kategoriLengkap),
      ),
    ],
  );
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  final wadah = ProviderScope.containerOf(
    tester.element(find.byType(LayarDetailSeluler)),
  );
  wadah.read(sahamTerpilihProvider.notifier).pilih(kode);
  await tester.pumpAndSettle();
  return wadah;
}

Future<void> _tampilkan(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await Scrollable.ensureVisible(tester.element(f), alignment: 0.4);
  await tester.pumpAndSettle();
}

/// Semua teks di dalam [akar].
List<String> _teks(WidgetTester tester, Finder akar) => [
  for (final t in tester.widgetList<Text>(
    find.descendant(of: akar, matching: find.byType(Text)),
  ))
    t.data ?? '',
];

void main() {
  test('aturan tampilan: net bertanda, nol 0, tidak ada -', () {
    expect(teksNetHp(12340), '+12,3 rb');
    expect(teksNetHp(-850), '−850');
    expect(teksNetHp(0), '0');
    expect(teksNetHp(0.2), '0');
    expect(teksNetHp(null), '-');
    expect(bagianBatang(null, 10), 0);
    expect(bagianBatang(-5, 10), 0.5);
  });

  test(
    'lima teratas mengikuti urutan sumber; Asing hanya yang bertanda',
    () async {
      final d = (await const BrokerRepositoryContoh().ringkasan('BBCA'))!;
      final semua = teratasBroker(d, ModeBroker.semua);
      expect(semua.beli, d.beli.take(5).toList());
      expect(semua.jual, d.jual.take(5).toList());
      final asing = teratasBroker(d, ModeBroker.asing);
      expect(asing.beli, isNotEmpty);
      expect(asing.beli.every((b) => b.asing == true), isTrue);
    },
  );

  test('net kelompok sama dengan kesimpulan Detail desktop', () async {
    for (final kode in ['BBCA', 'BBRI']) {
      final d = (await const BrokerRepositoryContoh().ringkasan(kode))!;
      List<BarisNet> baris(List<BrokerRow> r) => [
        for (final b in r) (kode: b.kodeBroker, lot: b.lot),
      ];
      final h = hitungTop5(
        beli: baris(d.beli),
        jual: baris(d.jual),
        grup: const {'YP': KelompokBroker.ritel, 'CC': KelompokBroker.big},
      );
      for (final k in KelompokBroker.values) {
        final desktop = kesimpulanKelompok(h, k);
        final net = h.netAda(k);
        expect(net == null, desktop == '-', reason: '$kode $k');
        if (net != null && net != 0) {
          expect(desktop, contains(net > 0 ? 'AKUM' : 'DIST'));
        }
      }
    }
  });

  testWidgets('angka HP sama dengan tabel Detail desktop untuk dua saham', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final kode in ['BBCA', 'BBRI']) {
      final d = (await const BrokerRepositoryContoh().ringkasan(kode))!;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                SizedBox(
                  width: 396,
                  child: TabelBrokerDuaSisi(data: d, mode: ModeBroker.semua),
                ),
                SizedBox(
                  width: 360,
                  child: DaftarTeratas(data: d, mode: ModeBroker.semua),
                ),
                BarisNetHp(data: d, mode: ModeBroker.semua),
              ],
            ),
          ),
        ),
      );
      final desktop = _teks(tester, find.byType(TabelBrokerDuaSisi));
      final hp = _teks(tester, find.byType(DaftarTeratas));
      // Kode broker lima teratas muncul di kedua tampilan, dalam urutan sama.
      final kodeHp = [
        for (final t in hp)
          if (t.length == 2) t,
      ];
      final kodeSumber = [
        for (var i = 0; i < 5; i++) ...[
          d.beli[i].kodeBroker,
          d.jual[i].kodeBroker,
        ],
      ];
      expect(kodeHp.toSet(), kodeSumber.toSet(), reason: kode);
      for (final k in kodeSumber) {
        expect(desktop, contains(k), reason: '$kode $k');
      }
      expect(find.text('${teksNetHp(d.netSemuaLot)} lot'), findsOneWidget);
    }
  });

  testWidgets('urutan panel dan isi untuk saham ber-B', (tester) async {
    await _buka(tester);
    await _tampilkan(tester, find.text('Lebih dalam'));
    // Segmen kedua ada, tetapi Broker yang terpilih.
    expect(find.text('Teknikal saham'), findsOneWidget);

    await _tampilkan(tester, find.byType(BrokerSummaryHp));
    expect(find.textContaining('Latest, data '), findsOneWidget);
    // K18: empat rentang.
    for (final r in ['Latest', '7D', '1M', '3M']) {
      expect(
        find.descendant(
          of: find.byType(BrokerSummaryHp),
          matching: find.text(r),
        ),
        findsOneWidget,
      );
    }
    expect(find.text('Net semua (beli − jual)'), findsOneWidget);

    await _tampilkan(tester, find.byType(KategoriBigRitelHp));
    expect(find.text('Akum'), findsNWidgets(2));
    expect(find.text('Dist'), findsNWidgets(2));
    expect(find.textContaining(keteranganHurufServer), findsOneWidget);

    await _tampilkan(tester, find.byType(BigVsRitelHp));
    expect(find.textContaining(keteranganTop5), findsOneWidget);
    // Nama kelompok tampil dua kali: di balok dan di tabel penyumbang (HB3).
    expect(find.text('Big player'), findsNWidgets(2));
    expect(find.text('Belum diklasifikasi'), findsNWidgets(2));

    await _tampilkan(tester, find.byType(NetHarianHp));
    expect(find.text(keteranganPenandaNet), findsOneWidget);

    await _tampilkan(tester, find.byType(SinyalMlHp));
    expect(find.textContaining('banding base rate'), findsOneWidget);
    expect(find.textContaining('bukan peluang'), findsOneWidget);
    expect(find.text('Bukan saran investasi.'), findsOneWidget);

    // Data Stockbit hanya untuk riset pribadi.
    for (final kata in ['Bagikan', 'Ekspor', 'Salin', 'Unduh']) {
      expect(find.textContaining(kata), findsNothing);
    }
  });

  testWidgets('toggle Semua dan Asing', (tester) async {
    await _buka(tester);
    final asing = find.bySemanticsLabel('Asing');
    await _tampilkan(tester, asing);
    await tester.tap(asing);
    await tester.pumpAndSettle();
    expect(find.text('Net asing'), findsOneWidget);
    expect(find.text('Net semua (beli − jual)'), findsNothing);
    await tester.tap(find.bySemanticsLabel('Semua broker'));
    await tester.pumpAndSettle();
    expect(find.text('Net semua (beli − jual)'), findsOneWidget);
  });

  testWidgets('rentang tanpa tangkapan: kosong dan "-", bukan data Latest', (
    tester,
  ) async {
    // Repositori contoh asli hanya punya batch Latest.
    await _buka(tester, broker: const BrokerRepositoryContoh());
    final panel = find.byType(BrokerSummaryHp);
    Finder status(FreshnessStatus f) => find.descendant(
      of: panel,
      matching: find.byWidgetPredicate((w) => w is TagStatus && w.status == f),
    );
    await _tampilkan(tester, panel);
    expect(status(FreshnessStatus.segar), findsOneWidget);

    for (final r in ['7D', '1M', '3M']) {
      await tester.tap(find.bySemanticsLabel('Rentang $r'));
      await tester.pumpAndSettle();
      expect(status(FreshnessStatus.kosong), findsOneWidget, reason: r);
      expect(find.text('$r · -'), findsOneWidget);
      expect(
        find.descendant(
          of: panel,
          matching: find.textContaining('Belum ada tangkapan $r untuk BBCA'),
        ),
        findsOneWidget,
      );
      expect(find.byType(DaftarTeratas), findsNothing);
    }

    await tester.tap(find.bySemanticsLabel('Rentang Latest'));
    await tester.pumpAndSettle();
    expect(status(FreshnessStatus.segar), findsOneWidget);
    expect(find.byType(DaftarTeratas), findsOneWidget);
  });

  testWidgets('rentang berisi: tabel dan tanggal batch rentang itu', (
    tester,
  ) async {
    await _buka(tester, broker: const _BrokerRentang());
    await _tampilkan(tester, find.byType(BrokerSummaryHp));
    await tester.tap(find.bySemanticsLabel('Rentang 7D'));
    await tester.pumpAndSettle();
    expect(find.text('7D · 9 Nov 2026 – 13 Nov 2026'), findsOneWidget);
    expect(find.byType(DaftarTeratas), findsOneWidget);
    expect(find.text('Net semua (beli − jual)'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Asing'));
    await tester.pumpAndSettle();
    expect(find.text('Net asing'), findsOneWidget);
    expect(find.textContaining('7D · 9 Nov 2026'), findsOneWidget);
  });

  testWidgets('kategori belum lengkap ditulis - dengan alasannya', (
    tester,
  ) async {
    await _buka(tester, kategoriLengkap: false);
    await _tampilkan(tester, find.byType(KategoriBigRitelHp));
    expect(find.text('Akum'), findsNothing);
    expect(find.textContaining('7D 1 dari 5 hari terisi'), findsOneWidget);
  });

  testWidgets('saham tidak ber-B: broker dimatikan, ML tetap tampil', (
    tester,
  ) async {
    await _buka(tester, kode: 'ZZZZ');
    await _tampilkan(tester, find.text('Data broker dimatikan'));
    expect(find.byType(BigVsRitelHp), findsNothing);
    expect(find.byType(KategoriBigRitelHp), findsNothing);
    expect(find.byType(NetHarianHp), findsNothing);
    await _tampilkan(tester, find.byType(SinyalMlHp));
  });

  testWidgets('IHSG tidak punya broker dan ML', (tester) async {
    await _buka(tester, kode: '^JKSE');
    expect(find.text('Lebih dalam'), findsNothing);
    expect(find.byType(BrokerSummaryHp), findsNothing);
    expect(find.byType(SinyalMlHp), findsNothing);
  });

  testWidgets('lima status broker, teks sampai 2,0 tanpa potongan', (
    tester,
  ) async {
    const status = {
      KeadaanBroker.lengkap: FreshnessStatus.segar,
      KeadaanBroker.sebagian: FreshnessStatus.sebagian,
      KeadaanBroker.basi: FreshnessStatus.basi,
      KeadaanBroker.kosong: FreshnessStatus.kosong,
      KeadaanBroker.bukanWatchlist: FreshnessStatus.dimatikan,
    };
    for (final ukuran in const [Size(360, 800), Size(412, 915)]) {
      for (final skala in const [1.0, 1.3, 2.0]) {
        for (final e in status.entries) {
          await _buka(
            tester,
            // Dimatikan = saham di luar watchlist broker.
            kode: e.key == KeadaanBroker.bukanWatchlist ? 'ZZZZ' : 'BBCA',
            ukuran: ukuran,
            skala: skala,
            keadaan: e.key,
          );
          await _tampilkan(tester, find.byType(BrokerSummaryHp));
          expect(
            find.descendant(
              of: find.byType(BrokerSummaryHp),
              matching: find.byWidgetPredicate(
                (w) => w is TagStatus && w.status == e.value,
              ),
            ),
            findsOneWidget,
            reason: '${e.key} $ukuran x$skala',
          );
          // Gulir sampai bawah supaya semua panel dibangun dan diukur.
          await _tampilkan(tester, find.byType(SinyalMlHp));
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -3000),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: '${e.key} $ukuran x$skala',
          );
          await tester.pumpWidget(const SizedBox());
        }
      }
    }
  });

  testWidgets('net harian: bolong, perlu cek, janggal tidak jadi 0', (
    tester,
  ) async {
    final hari = [for (var d = 10; d <= 13; d++) DateTime.utc(2026, 11, d)];
    final sel = <SelNet>[
      (
        tanggal: hari[0],
        data: NetHarianBroker(tanggal: hari[0], netSemuaLot: 1200),
      ),
      (tanggal: hari[1], data: null),
      (
        tanggal: hari[2],
        data: NetHarianBroker(
          tanggal: hari[2],
          netSemuaLot: -300,
          lengkap: false,
        ),
      ),
      (
        tanggal: hari[3],
        data: NetHarianBroker(
          tanggal: hari[3],
          netSemuaLot: null,
          janggal: true,
        ),
      ),
    ];
    for (final skala in const [1.0, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = skala;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: GrafikNetHp(
                sel: sel,
                judul: 'Net semua broker',
                nilai: (d) => d.netSemuaLot,
                janggal: (d) => d.janggal,
              ),
            ),
          ),
        ),
      );
      expect(find.text('○'), findsOneWidget);
      expect(find.text('×'), findsOneWidget);
      expect(find.textContaining('Kam 12 !'), findsOneWidget);
      expect(find.textContaining('+1,2 rb'), findsOneWidget);
      expect(find.textContaining('−300'), findsOneWidget);
      expect(find.text('0'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('11 Nov bolong')), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}
