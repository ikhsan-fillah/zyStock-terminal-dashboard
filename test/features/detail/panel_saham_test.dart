/// Panel "Saham" di Detail: tiga chip, bintang Watchlist, dan keadaan kosong
/// (WL2, WL5 sampai WL9, WL11).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/watchlist/universe.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/models/watchlist_item.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_galat.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/data/watchlist/daftar_tersimpan.dart';
import 'package:zystock/features/detail/layar_detail.dart';
import 'package:zystock/features/detail/panel_watchlist_detail.dart';
import 'package:zystock/features/watchlist/data_universe.dart';
import 'package:zystock/ui/komponen/zy_button.dart';

import '../shell/fake_harga.dart';

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.kode);

  final String kode;

  @override
  String build() => kode;
}

/// Contoh yang bisa dibuat gagal, ditahan, atau tanpa kolom `pilihan`.
class _Repo extends WatchlistRepositoryContoh {
  _Repo({this.tanpaKolom = false});

  final bool tanpaKolom;
  bool gagalPilihan = false;
  Completer<void>? tahan;
  int panggilPilihan = 0;

  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) async {
    final d = await super.baca(hanyaAktif: hanyaAktif);
    if (!tanpaKolom) return d;
    return [
      for (final w in d)
        WatchlistItem(
          id: w.id,
          ticker: w.ticker,
          isActive: w.isActive,
          brokerCollect: w.brokerCollect,
        ),
    ];
  }

  @override
  Future<void> ubahPilihan(String kode, {required bool nilai}) async {
    panggilPilihan++;
    if (tahan != null) await tahan!.future;
    if (gagalPilihan) {
      throw const WatchlistGalat('Tidak bisa menghubungi server.');
    }
    return super.ubahPilihan(kode, nilai: nilai);
  }

  Future<WatchlistItem?> item(String kode) async =>
      (await super.baca()).where((e) => e.ticker == kode).firstOrNull;
}

/// Harga contoh dikalikan [kali], untuk harga lima dan enam digit.
class _HargaMahal implements HargaRepository {
  const _HargaMahal(this.kali);

  final int kali;
  static const _asal = HargaTiruan();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async => [
    for (final b in await _asal.bar(ticker, jumlah: jumlah))
      PriceBar(
        ticker: b.ticker,
        tradeDate: b.tradeDate,
        open: b.open == null ? null : b.open! * kali,
        high: b.high == null ? null : b.high! * kali,
        low: b.low == null ? null : b.low! * kali,
        close: b.close == null ? null : b.close! * kali,
        volume: b.volume,
        source: b.source,
        fetchedAt: b.fetchedAt,
      ),
  ];

  @override
  Future<Never> kesegaran(String ticker) => throw UnimplementedError();
}

Future<void> _buka(
  WidgetTester tester,
  _Repo repo, {
  Size ukuran = const Size(1440, 1500),
  String? kode = 'BBCA',
  FilterUniverse? tersimpan,
  void Function(FilterUniverse)? simpan,
  HargaRepository harga = const HargaTiruan(),
}) async {
  tester.view.physicalSize = ukuran;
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
        watchlistRepositoryProvider.overrideWithValue(repo),
        if (kode != null)
          sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
        filterUniverseAwalProvider.overrideWithValue(tersimpan),
        if (simpan != null)
          simpanFilterUniverseProvider.overrideWithValue(simpan),
      ],
      child: const ZyStockApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Detail saham'));
  await tester.pumpAndSettle();
}

Finder _diPanel(Finder f) =>
    find.descendant(of: find.byType(PanelWatchlistDetail), matching: f);

Finder _chip(String label) =>
    _diPanel(find.widgetWithText(ZyButton, label));

bool _terpilih(WidgetTester tester, String label) =>
    tester.widget<ZyButton>(_chip(label)).selected ?? false;

Finder _baris(String kode) => find.byWidgetPredicate(
  (w) => w is BarisWatchlistDetail && w.baris.kode == kode,
);

Finder _bintang(String kode) => find.byKey(ValueKey('bintang-$kode'));

Finder _tombolB(String kode) => find.byKey(ValueKey('b-$kode'));

Finder _simbol(String kode, String simbol) =>
    find.descendant(of: _bintang(kode), matching: find.text(simbol));

String _sahamDiChart(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(LayarDetail)),
).read(sahamTerpilihProvider);

Future<void> _ketuk(WidgetTester tester, Finder f) async {
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> _tambah(WidgetTester tester, String kode) async {
  await _ketuk(tester, find.text('+ Tambah'));
  await tester.enterText(_diPanel(find.byType(TextField)), kode);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

bool _fokusDalam(Finder f) {
  final konteks = FocusManager.instance.primaryFocus?.context;
  if (konteks == null) return false;
  return find
      .ancestor(
        of: find.byElementPredicate((e) => identical(e, konteks)),
        matching: f,
        matchRoot: true,
      )
      .evaluate()
      .isNotEmpty;
}

void main() {
  group('WL5. judul dan chip', () {
    testWidgets('judul Saham dan tiga chip berjumlah, berurutan', (
      tester,
    ) async {
      await _buka(tester, _Repo());
      expect(_diPanel(find.text('Saham')), findsOneWidget);
      final x = [
        for (final l in ['Semua 13', 'Watchlist 0', 'Broker 0/10'])
          tester.getTopLeft(_chip(l)).dx,
      ];
      expect(x, [...x]..sort());
      // Teks "Broker n/10" di kanan chip dihapus: hanya tinggal chipnya.
      expect(_diPanel(find.text('Broker 0/10')), findsOneWidget);
    });
  });

  testWidgets('WL5. tiga chip selalu satu baris di dalam panel', (
    tester,
  ) async {
    // Jumlah sebesar data sungguhan: 154 saham, 39 Watchlist, 7 Broker.
    final repo = _Repo();
    for (var i = 0; i < 141; i++) {
      await repo.tambah(
        'Z${String.fromCharCodes([65 + i ~/ 26, 65 + i % 26, 65])}',
      );
    }
    final kode = [for (final w in await repo.baca()) w.ticker];
    for (final k in kode.take(39)) {
      await repo.ubahPilihan(k, nilai: true);
    }
    for (final k in kode.take(7)) {
      await repo.ubahBroker(k, nilai: true);
    }
    await _buka(tester, repo);
    final kotak = [
      for (final l in ['Semua 154', 'Watchlist 39', 'Broker 7/10'])
        tester.getRect(_chip(l)),
    ];
    expect({for (final k in kotak) k.top}, hasLength(1));
    expect(
      kotak.last.right,
      lessThanOrEqualTo(
        tester.getRect(find.byType(PanelWatchlistDetail)).right,
      ),
    );
    expect(tester.takeException(), isNull);
  });

  group('WL6. daftar yang terbuka', () {
    testWidgets('pertama kali: Semua bila Watchlist kosong', (tester) async {
      await _buka(tester, _Repo());
      expect(_terpilih(tester, 'Semua 13'), isTrue);
    });

    testWidgets('pertama kali: Watchlist bila ada isinya', (tester) async {
      final repo = _Repo();
      await repo.ubahPilihan('CUAN', nilai: true);
      await repo.ubahPilihan('MMIX', nilai: true);
      await _buka(tester, repo);
      expect(_terpilih(tester, 'Watchlist 2'), isTrue);
      expect(_baris('CUAN'), findsOneWidget);
      expect(_baris('MMIX'), findsOneWidget);
      expect(_baris('BBCA'), findsNothing);
    });

    testWidgets('pilihan tersimpan dipakai, dan klik chip menyimpan', (
      tester,
    ) async {
      final disimpan = <FilterUniverse>[];
      await _buka(
        tester,
        _Repo(),
        tersimpan: FilterUniverse.b,
        simpan: disimpan.add,
      );
      expect(_terpilih(tester, 'Broker 0/10'), isTrue);
      expect(disimpan, isEmpty, reason: 'bawaan tidak ditulis');
      await _ketuk(tester, _chip('Semua 13'));
      expect(disimpan, [FilterUniverse.semua]);
    });

    testWidgets('memberi bintang pertama tidak memindahkan daftar', (
      tester,
    ) async {
      await _buka(tester, _Repo());
      await _ketuk(tester, _bintang('BBCA'));
      expect(_terpilih(tester, 'Semua 13'), isTrue);
      expect(_baris('AALI'), findsOneWidget);
    });

    test('simpan dan baca SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      expect(bacaDaftarSaham(p), isNull);
      simpanDaftarSaham(p, FilterUniverse.b);
      expect(bacaDaftarSaham(p), FilterUniverse.b);
      await p.setString('daftar_saham_detail', 'asing');
      expect(bacaDaftarSaham(p), isNull);
      expect(bacaDaftarSaham(null), isNull);
    });
  });

  group('WL7. bintang', () {
    testWidgets('menyala lalu mati, dengan label pembaca layar', (
      tester,
    ) async {
      final semantik = tester.ensureSemantics();
      final repo = _Repo();
      await _buka(tester, repo);
      expect(_simbol('BBCA', '☆'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Masukkan BBCA ke Watchlist'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp('^BBCA, tutup ')), findsOneWidget);
      expect(find.byTooltip('Masukkan BBCA ke Watchlist'), findsOneWidget);
      expect(tester.getSize(_bintang('BBCA')), const Size(20, 18));
      expect(
        tester.getRect(_bintang('BBCA')).right,
        lessThanOrEqualTo(tester.getRect(_tombolB('BBCA')).left),
      );

      await _ketuk(tester, _bintang('BBCA'));
      expect((await repo.item('BBCA'))!.pilihan, isTrue);
      expect(_simbol('BBCA', '★'), findsOneWidget);
      expect(_chip('Watchlist 1'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Keluarkan BBCA dari Watchlist'),
        findsOneWidget,
      );

      await _ketuk(tester, _bintang('BBCA'));
      expect((await repo.item('BBCA'))!.pilihan, isFalse);
      expect(_simbol('BBCA', '☆'), findsOneWidget);
      expect(_chip('Watchlist 0'), findsOneWidget);
      semantik.dispose();
    });

    testWidgets('gagal menulis: pesan tampil, bintang tetap mati', (
      tester,
    ) async {
      final repo = _Repo()..gagalPilihan = true;
      await _buka(tester, repo);
      await _ketuk(tester, _bintang('BBCA'));
      expect(
        _diPanel(find.text('✕ Tidak bisa menghubungi server.')),
        findsOneWidget,
      );
      expect(_simbol('BBCA', '☆'), findsOneWidget);
    });

    testWidgets('sedang menulis: klik berikutnya diabaikan', (tester) async {
      final repo = _Repo()..tahan = Completer<void>();
      await _buka(tester, repo);
      await tester.tap(_bintang('BBCA'));
      await tester.pump();
      await tester.tap(_bintang('BBCA'));
      await tester.tap(_bintang('CUAN'));
      await tester.pump();
      expect(repo.panggilPilihan, 1);
      repo.tahan!.complete();
      await tester.pumpAndSettle();
      expect((await repo.item('BBCA'))!.pilihan, isTrue);
      expect((await repo.item('CUAN'))!.pilihan, isFalse);
    });

    testWidgets('saham tanpa baris ditambahkan dulu, B tidak ikut', (
      tester,
    ) async {
      final repo = _Repo();
      await _buka(tester, repo);
      expect(await repo.item('UNVR'), isNull);
      await _ketuk(tester, _bintang('UNVR'));
      expect((await repo.item('UNVR'))!.pilihan, isTrue);
      expect((await repo.item('UNVR'))!.brokerCollect, isNot(true));
    });
  });

  group('WL8. keluar dari Watchlist', () {
    testWidgets('baris hilang, saham di chart tidak berganti', (tester) async {
      final repo = _Repo();
      await repo.ubahPilihan('BBCA', nilai: true);
      await repo.ubahPilihan('CUAN', nilai: true);
      await _buka(tester, repo);
      await _ketuk(tester, _bintang('BBCA'));
      expect(_baris('BBCA'), findsNothing);
      expect(_baris('CUAN'), findsOneWidget);
      expect(_sahamDiChart(tester), 'BBCA');
      expect((await repo.item('BBCA'))!.aktif, isTrue);
    });
  });

  group('WL2. kolom belum ada', () {
    testWidgets('chip "-", daftar Semua, bintang mati dengan alasan', (
      tester,
    ) async {
      final repo = _Repo(tanpaKolom: true);
      await _buka(tester, repo, tersimpan: FilterUniverse.watchlist);
      expect(_terpilih(tester, 'Semua 13'), isTrue);
      expect(
        tester.widget<ZyButton>(_chip('Watchlist -')).onPressed,
        isNull,
      );
      expect(find.byTooltip('Menunggu pembaruan database'), findsWidgets);
      await _ketuk(tester, _bintang('BBCA'));
      expect(repo.panggilPilihan, 0);
    });
  });

  group('WL11. daftar kosong', () {
    testWidgets('Watchlist', (tester) async {
      await _buka(tester, _Repo(), tersimpan: FilterUniverse.watchlist);
      expect(_diPanel(find.text('Watchlist masih kosong')), findsOneWidget);
      expect(
        _diPanel(find.text('Tekan ☆ pada saham di daftar Semua.')),
        findsOneWidget,
      );
    });

    testWidgets('Broker', (tester) async {
      await _buka(tester, _Repo(), tersimpan: FilterUniverse.b);
      expect(_diPanel(find.text('Belum ada saham broker')), findsOneWidget);
      expect(
        _diPanel(find.text('Tekan B pada saham mana pun, paling banyak 10.')),
        findsOneWidget,
      );
    });
  });

  group('WL9. menambah saham', () {
    testWidgets('chip Watchlist terbuka: langsung diberi bintang', (
      tester,
    ) async {
      final repo = _Repo();
      await _buka(tester, repo, tersimpan: FilterUniverse.watchlist);
      await _tambah(tester, 'zzzz');
      expect((await repo.item('ZZZZ'))!.pilihan, isTrue);
      expect(_baris('ZZZZ'), findsOneWidget);
    });

    testWidgets('chip Semua terbuka: hanya masuk Semua', (tester) async {
      final repo = _Repo();
      await _buka(tester, repo);
      await _tambah(tester, 'zzzz');
      expect((await repo.item('ZZZZ'))!.pilihan, isFalse);
    });

    testWidgets('bintang gagal: saham tetap ditambahkan, galat tampil', (
      tester,
    ) async {
      final repo = _Repo()..gagalPilihan = true;
      await _buka(tester, repo, tersimpan: FilterUniverse.watchlist);
      await _tambah(tester, 'zzzz');
      expect((await repo.item('ZZZZ'))!.aktif, isTrue);
      expect(_diPanel(find.textContaining('bintang gagal')), findsOneWidget);
    });
  });

  testWidgets('saham pertama yang terbuka mengikuti chip (USULAN)', (
    tester,
  ) async {
    final repo = _Repo();
    await repo.ubahPilihan('CUAN', nilai: true);
    await _buka(tester, repo, kode: null);
    expect(_sahamDiChart(tester), 'CUAN');
  });

  group('lebar dan harga', () {
    for (final lebar in [1080.0, 1280.0, 1920.0]) {
      testWidgets('panel terbuka dan tertutup di ${lebar.toInt()} px', (
        tester,
      ) async {
        final repo = _Repo();
        await repo.ubahBroker('BBCA', nilai: true);
        await _buka(tester, repo, ukuran: Size(lebar, 900));
        expect(tester.getSize(find.byType(PanelWatchlistDetail)).width, 280);
        expect(tester.takeException(), isNull);
        await _ketuk(tester, find.byKey(const ValueKey('dd-tombol-panel-saham')));
        expect(find.byType(PanelWatchlistDetail), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    for (final kali in [5, 20]) {
      testWidgets('harga dikali $kali tidak terpotong', (tester) async {
        await _buka(tester, _Repo(), harga: _HargaMahal(kali));
        final teks = find.descendant(
          of: find.byKey(const ValueKey('tutup-BBCA')),
          matching: find.byType(Text),
        );
        final isi = tester.widget<Text>(teks).data!;
        expect(
          isi.replaceAll('.', '').length,
          greaterThanOrEqualTo(5),
          reason: isi,
        );
        final p = tester.renderObject<RenderParagraph>(
          find.descendant(of: teks, matching: find.byType(RichText)),
        );
        expect(p.didExceedMaxLines, isFalse);
        expect(
          p.size.width,
          greaterThanOrEqualTo(p.getMaxIntrinsicWidth(double.infinity)),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('urutan fokus keyboard: baris, bintang, B, baris berikutnya', (
    tester,
  ) async {
    await _buka(tester, _Repo());
    var langkah = 0;
    while (!_fokusDalam(_baris('AALI')) && langkah < 80) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      langkah++;
    }
    expect(_fokusDalam(_baris('AALI')), isTrue);
    expect(_fokusDalam(_bintang('AALI')), isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_fokusDalam(_bintang('AALI')), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_fokusDalam(_tombolB('AALI')), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(_fokusDalam(_baris('ADRO')), isTrue);
  });
}
