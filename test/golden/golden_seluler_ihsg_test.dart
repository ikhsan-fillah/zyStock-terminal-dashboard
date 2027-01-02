// Golden app HP dengan data contoh: tab IHSG (artboard 2), Saring saham (18),
// tab Detail (3), lembar cari (7), dan chart layar penuh (8).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/repositories/log_berita_repository.dart';
import 'package:zystock/data/repositories/berita_repository.dart';
import 'package:zystock/data/models/news_item.dart';
import 'package:zystock/features/seluler/layar_chart_penuh.dart';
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
import 'package:zystock/features/seluler/panel_big_ritel_hp.dart';
import 'package:zystock/features/seluler/panel_broker_summary_hp.dart';

import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/features/seluler/panel_jenuh_hp.dart';

import '../features/detail/jenuh_bawah/bantu_jenuh.dart';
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

  @override
  Future<void> ubahPilihan(String kode, {required bool nilai}) =>
      throw UnimplementedError();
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

/// Berita tiruan seperti artboard 19: empat hari berisi, satu hari 0, dan
/// satu hari belum terambil.
class _BeritaContoh implements BeritaRepository {
  const _BeritaContoh();

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) async => [
    for (final (i, (tgl, judul, sumber, label)) in const [
      (
        17,
        'Kredit korporasi bank besar tumbuh, BBCA disebut paling stabil',
        'Kontan',
        SentimenLabel.positif,
      ),
      (
        17,
        'Asing kembali masuk ke saham perbankan jelang akhir tahun',
        'CNBC Indonesia',
        SentimenLabel.netral,
      ),
      (
        16,
        'BBCA siapkan pembagian dividen interim',
        'Bisnis',
        SentimenLabel.positif,
      ),
      (
        16,
        'Margin bunga bersih bank diperkirakan menyempit tahun depan',
        'Kontan',
        SentimenLabel.negatif,
      ),
      (
        12,
        'Dana pihak ketiga BBCA naik dua digit',
        'Investor Daily',
        SentimenLabel.positif,
      ),
      (12, 'Analis menaikkan target harga beberapa bank besar', 'Bisnis', null),
    ].indexed)
      NewsItem(
        id: '$i',
        url: 'https://contoh.invalid/$i',
        title: judul,
        source: sumber,
        publishedAt: DateTime.utc(2026, 11, tgl, 3),
        fetchedAt: DateTime.utc(2026, 11, 17, 3),
        kodeSaham: 'BBCA',
        label: label,
      ),
  ];
}

class _LogContoh implements LogBeritaRepository {
  const _LogContoh();

  @override
  Future<Set<DateTime>> hariDiambil(String kode, {int hari = 21}) async => {
    DateTime.utc(2026, 11, 13),
  };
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
        beritaRepositoryProvider.overrideWithValue(const _BeritaContoh()),
        logBeritaRepositoryProvider.overrideWithValue(const _LogContoh()),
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
    await bukaDetail(tester, const Size(390, 5400));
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
    // Di tengah: di layar mendatar, 0,3 berada di bawah kepala menempel.
    await Scrollable.ensureVisible(tester.element(tombol), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(tombol);
    await tester.pumpAndSettle();
    expect(find.byType(LayarChartPenuh), findsOneWidget);
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_chart_844.png'),
    );
  });

  testWidgets('golden Tambah broker HP', (tester) async {
    await bukaDetail(tester, const Size(390, 5400));
    final tombol = find.byTooltip('Tambah broker');
    await tester.ensureVisible(tombol);
    await tester.pumpAndSettle();
    await tester.tap(tombol);
    await tester.pumpAndSettle();
    // Layar setinggi artboard supaya lembarnya sebanding.
    tester.view.physicalSize =
        const Size(390, 844) * tester.view.devicePixelRatio;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_pilih_broker_390.png'),
    );
  });

  testWidgets('golden Berita saham HP', (tester) async {
    // MT1, MF1: panel baru di atas berita.
    await bukaDetail(tester, const Size(390, 9000));
    final tombol = find.textContaining(
      RegExp('^Lihat (semua [0-9]+ berita|per tanggal)'),
    );
    await tester.ensureVisible(tombol);
    await tester.pumpAndSettle();
    await tester.tap(tombol);
    await tester.pumpAndSettle();
    // Layar berita kembali ke tinggi goldennya.
    tester.view.physicalSize =
        const Size(390, 5400) * tester.view.devicePixelRatio;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await expectLater(
      find.byType(ZyStockSeluler),
      matchesGoldenFile('goldens/seluler_berita_390.png'),
    );
  });

  // Di sini karena hanya berkas ini yang memuat font HP asli: lebar teks
  // font uji bawaan jauh berbeda.
  for (final skala in [1.0, 1.3]) {
    testWidgets('chip "Latest" tidak patah di 360 dp, teks ${skala}x', (
      tester,
    ) async {
      // MT1, MF1: panel baru di atas broker.
      await bukaDetail(tester, const Size(360, 9000), skala: skala);
      // Dua panel punya baris chip rentang: Broker summary dan Big player.
      for (final panel in [BrokerSummaryHp, BigVsRitelHp]) {
        double tinggi(String label) => tester
            .getSize(
              find.descendant(
                of: find.descendant(
                  of: find.byType(panel),
                  matching: find.byType(ChipPil),
                ),
                matching: find.text(label),
              ),
            )
            .height;
        expect(tinggi('Latest'), tinggi('7D'), reason: '$panel');
      }
    });
  }

  // H3: bagian Jenuh bawah dengan bar contoh ADRO (harga nyata).
  for (final (nama, kondisi) in const [
    ('pantau', KondisiJenuh.pantau),
    ('berbalik', KondisiJenuh.berbalik),
    ('batal', KondisiJenuh.batal),
  ]) {
    testWidgets('golden Jenuh bawah $nama', (tester) async {
      final bar = barBerakhir('ADRO', kondisi);
      await pasangSeluler(
        tester,
        ukuran: const Size(390, 4000),
        overrides: [
          hargaRepositoryProvider.overrideWithValue(
            HargaJenuh({'ADRO': bar, '^JKSE': barIhsg()}),
          ),
          waktuSekarangProvider.overrideWith(
            (ref) => bar.last.tradeDate.add(const Duration(hours: 14)),
          ),
        ],
      );
      await tester.tap(tombolTab('Detail'));
      await tester.pumpAndSettle();
      final wadah = ProviderScope.containerOf(
        tester.element(find.byType(LayarDetailSeluler)),
      );
      wadah.read(sahamTerpilihProvider.notifier).pilih('ADRO');
      wadah.read(bagianDetailProvider.notifier).pilih(BagianDetail.jenuh);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byType(JenuhBawahHp),
        matchesGoldenFile('goldens/seluler_jenuh_${nama}_390.png'),
      );
    });
  }
}
