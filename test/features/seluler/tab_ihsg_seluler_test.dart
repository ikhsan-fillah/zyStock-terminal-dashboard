import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/bersama/pembaru_live.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/pemindai/pasar_global.dart';
import 'package:zystock/core/seluler/tab_ihsg.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/market_signal.dart';
import 'package:zystock/data/models/news_item.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/auth_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository.dart';
import 'package:zystock/data/seluler/providers_seluler.dart';
import 'package:zystock/features/seluler/data_tab_ihsg.dart';
import 'package:zystock/features/seluler/grafik_ihsg.dart';
import 'package:zystock/features/seluler/panel_pasar_ihsg.dart';
import 'package:zystock/features/seluler/panel_teknikal_ihsg.dart';
import 'package:zystock/features/seluler/panel_watchlist_ihsg.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import '../shell/fake_auth.dart';
import 'pasang_seluler.dart';
import 'tiruan_seluler.dart';

const _ukuran = [Size(360, 800), Size(412, 915)];
const _skala = [1.0, 1.3, 2.0];

/// Memasang satu bagian di dalam daftar gulir.
Future<void> _pasangBagian(
  WidgetTester tester,
  Widget bagian, {
  Size ukuran = const Size(360, 800),
  double skala = 1,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = skala;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(const SizedBox());
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: bagian,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

const _teknikal = TeknikalIhsg(
  tutup: 7412,
  ma20: 7360,
  ma50: 7455,
  stochK: 48.2,
  histogram: [-3, -1, 2, 4],
);

List<BarisGlobal> _global() => [
  for (final (i, s) in daftarPasarGlobal.indexed)
    i == 0
        ? BarisGlobal(simbol: s)
        : BarisGlobal(
            simbol: s,
            tutup: 12345.67,
            ubahPct: i == 1 ? 0 : (i.isEven ? 1.25 : -1.25),
            tanggal: jumat,
          ),
];

NewsItem _berita(String id, String url) => NewsItem(
  id: id,
  url: url,
  title: 'Judul berita contoh $id yang panjang sekali untuk layar sempit',
);

KartuSaham _kartu(
  FreshnessStatus status, {
  double? tutup = 9250,
  double? persen = 1.1,
  bool perlu = false,
}) => KartuSaham(
  kode: 'BBCA',
  status: status,
  tutup: tutup,
  persen: persen,
  deret: const [9000, 9100, 9250],
  perluKeputusan: perlu,
);

Future<void> _pasangKartu(
  WidgetTester tester,
  KartuSaham k, {
  double skala = 1,
}) => _pasangBagian(
  tester,
  const KartuSahamView('BBCA'),
  skala: skala,
  overrides: [kartuSahamProvider('BBCA').overrideWithValue(k)],
);

class _WatchlistTiruan implements WatchlistRepository {
  _WatchlistTiruan({this.galat});

  Object? galat;

  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async {
    if (galat != null) throw galat!;
    return const [
      WatchlistItem(
        id: '1',
        ticker: 'BBCA',
        isActive: true,
        brokerCollect: true,
      ),
      WatchlistItem(
        id: '2',
        ticker: 'TLKM',
        isActive: true,
        brokerCollect: true,
      ),
    ];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('HP hanya membaca watchlist');

  @override
  Future<void> ubahPilihan(String kode, {required bool nilai}) =>
      throw UnimplementedError();
}

void main() {
  group('kartu watchlist', () {
    for (final status in FreshnessStatus.values) {
      testWidgets('status ${status.name}', (tester) async {
        for (final skala in _skala) {
          await _pasangKartu(tester, _kartu(status), skala: skala);
          expect(tester.takeException(), isNull);
        }
        final tanpaAngka =
            status == FreshnessStatus.kosong ||
            status == FreshnessStatus.dimatikan;
        expect(find.text('9.250'), tanpaAngka ? findsNothing : findsOneWidget);
        expect(
          find.byType(TagStatus),
          status == FreshnessStatus.segar ? findsNothing : findsOneWidget,
        );
      });
    }

    testWidgets('null menjadi "-", nol menjadi "0"', (tester) async {
      await _pasangKartu(
        tester,
        _kartu(FreshnessStatus.sebagian, tutup: null, persen: null),
      );
      expect(find.text('-'), findsWidgets);
      expect(find.text('9.250'), findsNothing);
      expect(find.text('BIG -'), findsOneWidget);
      expect(find.text('RITEL -'), findsOneWidget);
      expect(find.text('Belum dianalisa'), findsOneWidget);

      await _pasangKartu(tester, _kartu(FreshnessStatus.segar, persen: 0));
      expect(find.textContaining('0,00%'), findsOneWidget);
    });

    testWidgets('arah dibacakan "naik" dan "turun"', (tester) async {
      await _pasangKartu(tester, _kartu(FreshnessStatus.segar));
      expect(find.bySemanticsLabel(RegExp(r'^BBCA.* naik \+1,10%')), findsOne);
      await _pasangKartu(tester, _kartu(FreshnessStatus.segar, persen: -2));
      expect(find.bySemanticsLabel(RegExp('^BBCA.* turun −2,00%')), findsOne);
    });

    testWidgets('perlu keputusan ditandai dengan teks', (tester) async {
      await _pasangKartu(tester, _kartu(FreshnessStatus.segar, perlu: true));
      expect(find.text('Perlu keputusan'), findsOneWidget);
    });
  });

  group('teknikal', () {
    for (final status in FreshnessStatus.values) {
      testWidgets('status ${status.name} tanpa overflow', (tester) async {
        for (final ukuran in _ukuran) {
          for (final skala in _skala) {
            await _pasangBagian(
              tester,
              IsiTeknikalIhsg(_teknikal, status: status),
              ukuran: ukuran,
              skala: skala,
            );
            expect(tester.takeException(), isNull);
          }
        }
        final tanpaAngka =
            status == FreshnessStatus.kosong ||
            status == FreshnessStatus.dimatikan;
        expect(find.text('48,2'), tanpaAngka ? findsNothing : findsOneWidget);
        expect(
          find.textContaining(namaStatus(status)),
          status == FreshnessStatus.segar ? findsNothing : findsOneWidget,
        );
      });
    }

    testWidgets('null "-" dan nol "0"', (tester) async {
      await _pasangBagian(
        tester,
        const IsiTeknikalIhsg(TeknikalIhsg(), status: FreshnessStatus.sebagian),
      );
      // Stoch, zona, MA20, MA50, kata MACD, posisi.
      expect(find.text('-'), findsAtLeastNWidgets(6));

      await _pasangBagian(
        tester,
        const IsiTeknikalIhsg(
          TeknikalIhsg(stochK: 0, histogram: [1, 0]),
          status: FreshnessStatus.sebagian,
        ),
      );
      expect(find.text('0,0'), findsOneWidget);
      expect(find.text('histogram tepat nol'), findsOneWidget);
    });

    testWidgets('status mengikuti status harga', (tester) async {
      expect(
        statusTeknikal(const TeknikalIhsg(), FreshnessStatus.segar),
        FreshnessStatus.kosong,
      );
      expect(
        statusTeknikal(_teknikal, FreshnessStatus.basi),
        FreshnessStatus.basi,
      );
      expect(
        statusTeknikal(_teknikal, FreshnessStatus.dimatikan),
        FreshnessStatus.dimatikan,
      );
      expect(
        statusTeknikal(_teknikal, FreshnessStatus.segar),
        FreshnessStatus.segar,
      );
    });
  });

  group('status data, swing, dan ML', () {
    testWidgets('lima status tampil dengan namanya', (tester) async {
      for (final skala in _skala) {
        await _pasangBagian(
          tester,
          IsiStatusData([
            for (final s in FreshnessStatus.values)
              (nama: 'Sumber ${s.name}', status: s, keterangan: '4 Des'),
          ]),
          skala: skala,
        );
        expect(tester.takeException(), isNull);
      }
      for (final s in FreshnessStatus.values) {
        expect(find.text('${namaStatus(s)}, 4 Des'), findsOneWidget);
      }
    });

    testWidgets('swing: memuat, gagal, kosong, segar, basi', (tester) async {
      Future<void> pasang(AsyncValue<List<SwingAnalisa>> a) =>
          _pasangBagian(tester, UbinSwingIhsg(a, acuan: jumat));

      await pasang(const AsyncValue.loading());
      expect(find.text('Memuat…'), findsOneWidget);
      await pasang(const AsyncValue.error('putus', StackTrace.empty));
      expect(find.text('Gagal dimuat.'), findsOneWidget);
      await pasang(const AsyncValue.data([]));
      expect(find.text('Belum ada analisa untuk indeks.'), findsOneWidget);
      expect(find.text('-'), findsOneWidget);

      await pasang(
        AsyncValue.data([
          SwingAnalisa(ticker: 'IHSG', tanggal: jumat, arah: ArahSwing.naik),
        ]),
      );
      expect(find.text('Naik'), findsOneWidget);
      expect(find.byType(TagStatus), findsNothing);

      await pasang(
        AsyncValue.data([
          SwingAnalisa(ticker: 'IHSG', tanggal: DateTime.utc(2026, 11, 27)),
        ]),
      );
      expect(find.byType(TagStatus), findsOneWidget);
      expect(find.text('-'), findsOneWidget);
    });

    testWidgets('ML: kosong "-", angka nol "0%", dan pembandingnya', (
      tester,
    ) async {
      await _pasangBagian(
        tester,
        const UbinMlIhsg(AsyncValue<List<MarketSignal>>.data([])),
      );
      expect(find.text('-'), findsOneWidget);
      expect(find.text('Belum ada model aktif untuk indeks.'), findsOneWidget);

      await _pasangBagian(
        tester,
        UbinMlIhsg(
          AsyncValue.data([
            MarketSignal(
              tradeDate: jumat,
              modelVersion: 'uji',
              probUp: 0,
              baseUp: 0.27,
              createdAt: jumatMalam,
            ),
          ]),
          acuan: jumat,
        ),
      );
      expect(find.text('0%'), findsOneWidget);
      expect(
        find.textContaining('Peluang menyentuh batas atas lebih dulu'),
        findsOneWidget,
      );
      expect(find.textContaining('Rata-rata 27%'), findsOneWidget);
      expect(find.textContaining('Pendukung minor'), findsOneWidget);
    });
  });

  group('pasar global', () {
    for (final status in FreshnessStatus.values) {
      testWidgets('status ${status.name} tanpa overflow', (tester) async {
        for (final ukuran in _ukuran) {
          for (final skala in _skala) {
            await _pasangBagian(
              tester,
              IsiPasarGlobal(_global(), status: status),
              ukuran: ukuran,
              skala: skala,
            );
            expect(tester.takeException(), isNull);
          }
        }
        expect(find.textContaining(namaStatus(status)), findsOneWidget);
        if (status == FreshnessStatus.dimatikan) {
          expect(find.text('12.345,67'), findsNothing);
        }
      });
    }

    testWidgets('belum terambil "-", nol "0", arah dibacakan', (tester) async {
      await _pasangBagian(
        tester,
        IsiPasarGlobal(_global(), status: FreshnessStatus.sebagian),
      );
      expect(find.text('-'), findsOneWidget);
      expect(find.textContaining('0,00%'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r'naik \+1,25%')), findsWidgets);
      expect(find.bySemanticsLabel(RegExp('turun −1,25%')), findsWidgets);
    });
  });

  group('berita pasar', () {
    for (final status in FreshnessStatus.values) {
      testWidgets('status ${status.name}', (tester) async {
        final judul = status == FreshnessStatus.kosong
            ? <NewsItem>[]
            : [_berita('1', 'https://contoh.invalid/a')];
        for (final skala in _skala) {
          await _pasangBagian(
            tester,
            IsiBeritaPasar((
              status: status,
              judul: judul,
            ), onBuka: (_) async {}),
            skala: skala,
          );
          expect(tester.takeException(), isNull);
        }
        expect(find.text(namaStatus(status)), findsOneWidget);
        expect(
          find.textContaining('Judul berita contoh'),
          status == FreshnessStatus.kosong ||
                  status == FreshnessStatus.dimatikan
              ? findsNothing
              : findsOneWidget,
        );
      });
    }

    testWidgets('hanya tautan http(s) yang dibuka', (tester) async {
      final dibuka = <Uri>[];
      await _pasangBagian(
        tester,
        IsiBeritaPasar((
          status: FreshnessStatus.segar,
          judul: [
            _berita('aman', 'https://contoh.invalid/a'),
            _berita('jahat', 'javascript:alert(1)'),
          ],
        ), onBuka: (u) async => dibuka.add(u)),
      );
      await tester.tap(find.textContaining('contoh jahat'));
      await tester.tap(find.textContaining('contoh aman'));
      await tester.pump();
      expect(dibuka, [Uri.parse('https://contoh.invalid/a')]);
    });
  });

  group('layar utuh', () {
    final akhir = find.text('Tarik ke bawah untuk menyegarkan.');

    Future<void> gulirKe(WidgetTester tester, Finder f) async {
      await tester.scrollUntilVisible(
        f,
        250,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 200,
      );
      await tester.pumpAndSettle();
    }

    for (final ukuran in _ukuran) {
      for (final skala in _skala) {
        testWidgets('digulir sampai bawah ${ukuran.width.toInt()}x'
            '${ukuran.height.toInt()} skala $skala', (tester) async {
          await pasangSeluler(tester, ukuran: ukuran, skalaTeks: skala);
          // Menurut jenis: judul "Pasar global" juga muncul di status data.
          // Watchlist dipecah menjadi butir malas (REV8): dicari lewat judulnya.
          // MD1: judul bagian daftar.
          await gulirKe(tester, find.text('Daftar saham'));
          expect(tester.takeException(), isNull);
          for (final jenis in [
            BagianTeknikalIhsg,
            BagianStatusData,
            BagianSwingMl,
            BagianPasarGlobal,
            BagianBeritaPasar,
          ]) {
            await gulirKe(tester, find.byType(jenis));
            expect(tester.takeException(), isNull);
          }
          await gulirKe(tester, akhir);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets('tombol rentang berpindah', (tester) async {
      await pasangSeluler(tester);
      final enam = find.bySemanticsLabel('Rentang 6 bulan');
      await Scrollable.ensureVisible(
        tester.element(find.byType(PilihRentang)),
        alignment: 0.5,
      );
      await tester.pumpAndSettle();
      await tester.tap(enam);
      await tester.pumpAndSettle();
      expect(
        tester.widget<PilihRentang>(find.byType(PilihRentang)).terpilih,
        RentangIhsg.b6,
      );
    });

    testWidgets('ketuk kartu saham membuka Detail saham itu', (tester) async {
      await pasangSeluler(
        tester,
        overrides: [
          daftarWatchlist, // MD1
          // MI1: kartu (bukan baris siang) hanya di mode malam.
          waktuSekarangProvider.overrideWith((ref) => jumatMalam),
        ],
      );
      // scrollUntilVisible tidak menerima `.first` atas daftar kosong.
      await gulirKe(tester, find.text('Buka daftar saham'));
      // Tombol di tepi bawah supaya kartu di atasnya terbangun.
      await Scrollable.ensureVisible(
        tester.element(find.text('Buka daftar saham')),
        alignment: 1,
      );
      await tester.pumpAndSettle();
      final kartu = find.byType(KartuSahamView).first;
      final kode = tester.widget<KartuSahamView>(kartu).kode;
      final wadah = ProviderScope.containerOf(tester.element(kartu));
      await Scrollable.ensureVisible(tester.element(kartu), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(kartu);
      await tester.pumpAndSettle();
      expect(wadah.read(sahamTerpilihProvider), kode);
      expect(find.byType(KartuSahamView), findsNothing);
    });

    testWidgets('tanpa jaringan, watchlist tetap tampil dari cache', (
      tester,
    ) async {
      final cache = cacheSementara(addTearDown);
      const live = AppConfig(
        supabaseUrl: 'https://contoh.invalid',
        supabasePublishableKey: 'kunci-uji',
        modeMentah: 'live',
      );
      Future<void> buka({Object? galat}) async {
        await tester.pumpWidget(const SizedBox());
        await pasangSeluler(
          tester,
          config: live,
          overrides: [
            daftarWatchlist, // MD1
            ...overridePenyimpanan(cache: cache, pengaturan: null),
            authRepositoryProvider.overrideWithValue(
              AuthTiruan(sesi: const SesiPengguna(userId: 'pengguna-uji')),
            ),
            hargaAsalProvider.overrideWithValue(HargaTiruan(galat: galat)),
            watchlistAsalProvider.overrideWithValue(
              _WatchlistTiruan(galat: galat),
            ),
            waktuSekarangProvider.overrideWith((ref) => jumatMalam),
            pembaruLiveProvider.overrideWith((ref) {}),
          ],
        );
      }

      await buka();
      await gulirKe(tester, find.text('Watchlist 2'));
      await buka(galat: const SocketException('tidak ada jaringan'));
      expect(
        find.textContaining(RegExp(r'^OFFLINE · diambil ')),
        findsOneWidget,
      );
      await gulirKe(tester, find.text('TLKM'));
      expect(find.text('BBCA'), findsOneWidget);
      expect(find.text('7.412'), findsWidgets);
    });
  });
}
