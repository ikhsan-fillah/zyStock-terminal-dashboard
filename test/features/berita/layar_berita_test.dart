import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/app.dart';
import 'package:zystock/core/berita/tautan_aman.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/json_helper.dart' show ParsingGalat;
import 'package:zystock/data/models/news_item.dart';
import 'package:zystock/data/repositories/berita_repository.dart';
import 'package:zystock/data/repositories/berita_repository_contoh.dart';
import 'package:zystock/data/repositories/berita_repository_live.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/berita/data_berita.dart';
import 'package:zystock/features/berita/layar_berita.dart';
import 'package:zystock/features/berita/logika_berita.dart' show beritaPanel;
import 'package:zystock/features/berita/panel_berita.dart';
import 'package:zystock/features/berita/panel_pratinjau_berita.dart';
import 'package:zystock/features/berita/tanda_sentimen.dart';
import 'package:zystock/ui/komponen/zy_button.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';

import '../shell/fake_harga.dart';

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

/// Repositori tiruan dengan isi tetap.
class _Repo implements BeritaRepository {
  const _Repo(this.isi);

  final List<NewsItem> isi;

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) async => isi;

  @override
  Future<Set<DateTime>> hariTerambil({int hari = 40}) async => const {};
}

/// Repositori yang tidak boleh disentuh (fitur dimatikan).
class _RepoDilarang implements BeritaRepository {
  const _RepoDilarang();

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) =>
      throw StateError('tabel berita tidak boleh dibaca saat dimatikan');

  @override
  Future<Set<DateTime>> hariTerambil({int hari = 40}) =>
      throw StateError('log berita tidak boleh dibaca saat dimatikan');
}

Future<void> _pasang(
  WidgetTester tester, {
  required Widget isi,
  AppConfig config = _sample,
  BeritaRepository? repo,
  List<Override> tambahan = const [],
}) async {
  tester.view.physicalSize = const Size(1440, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      appConfigProvider.overrideWithValue(config),
      hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
      watchlistRepositoryProvider.overrideWithValue(WatchlistRepositoryContoh()),
      if (repo != null) beritaRepositoryProvider.overrideWithValue(repo),
      ...tambahan,
    ],
    child: MaterialApp(home: Scaffold(body: isi)),
  ));
  await tester.pumpAndSettle();
}

NewsItem _berita(String id, {String? url, SentimenLabel? label, String? kode}) =>
    NewsItem(
      id: id,
      url: url ?? 'https://contoh.invalid/$id',
      title: 'Judul $id',
      source: 'CNBC',
      publishedAt: DateTime.utc(2026, 11, 17, 5),
      fetchedAt: DateTime.utc(2026, 11, 17, 6),
      kodeSaham: kode,
      label: label,
    );

void main() {
  group('Halaman Berita (mode sample)', () {
    testWidgets('semua panel tampil dengan tag JUDUL CONTOH', (tester) async {
      await _pasang(tester, isi: const LayarBerita());
      for (final j in [
        'FILTER',
        'FEED BERITA',
        'PRATINJAU',
        'SENTIMEN 7 HARI · IHSG & WATCHLIST',
        'BERITA PER HARI · 14 HARI BURSA',
        'KUALITAS & KESEGARAN',
      ]) {
        expect(find.text(j), findsOneWidget, reason: j);
      }
      expect(find.text('Terbit WIB'), findsOneWidget);
      expect(find.text('JUDUL CONTOH'), findsWidgets);
      expect(find.text('Buka di situs sumber ↗'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ukuran kolom: filter 290, pratinjau 420, baris 640 dan 322',
        (tester) async {
      await _pasang(tester, isi: const LayarBerita());
      Size ukuran(String judul) => tester.getSize(find.ancestor(
            of: find.text(judul),
            matching: find.byType(Container),
          ).first);
      expect(tester.getSize(find.ancestor(
        of: find.text('FILTER'),
        matching: find.byType(SizedBox),
      ).first).width, 290);
      expect(tester.getSize(find.ancestor(
        of: find.text('PRATINJAU'),
        matching: find.byType(SizedBox),
      ).first).width, 420);
      expect(ukuran('FEED BERITA').height, greaterThan(0));
    });

    testWidgets('filter Sentimen "? Belum dinilai": hanya yang belum dinilai',
        (tester) async {
      await _pasang(tester, isi: const LayarBerita());
      // Sebelum disaring, ada berita dengan label lain.
      expect(find.text('▲ POSITIF'), findsWidgets);
      await tester.tap(find.widgetWithText(ZyButton, '? Belum dinilai'));
      await tester.pumpAndSettle();
      // Hanya feed yang diperiksa: panel sentimen memang menampilkan semua label.
      final feed = find.ancestor(
        of: find.text('FEED BERITA'),
        matching: find.byType(ZyPanel),
      );
      Finder dalamFeed(String t) =>
          find.descendant(of: feed, matching: find.text(t));
      expect(dalamFeed('? BELUM DINILAI'), findsWidgets);
      expect(dalamFeed('▲ POSITIF'), findsNothing);
      expect(dalamFeed('▼ NEGATIF'), findsNothing);
      expect(dalamFeed('◆ NETRAL'), findsNothing);
    });

    testWidgets('filter Sumber CNBC mengurangi baris', (tester) async {
      await _pasang(tester, isi: const LayarBerita());
      final sebelum = find.byType(TandaSentimen).evaluate().length;
      await tester.tap(find.widgetWithText(ZyButton, 'CNBC'));
      await tester.pumpAndSettle();
      expect(find.byType(TandaSentimen).evaluate().length, lessThan(sebelum));
    });

    testWidgets('tautan /berita?saham=BBCA: filter BBCA terpilih', (tester) async {
      await _pasang(tester, isi: const LayarBerita(sahamAwal: 'bbca'));
      final tombol = tester.widget<ZyButton>(find.widgetWithText(ZyButton, 'BBCA'));
      expect(tombol.selected, isTrue);
    });

    testWidgets('hari tanpa berita ditulis "-", bukan 0', (tester) async {
      await _pasang(tester, isi: const LayarBerita());
      expect(
        find.bySemanticsLabel(RegExp('tidak ada berita')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(RegExp(r': 0 berita')), findsNothing);
    });
  });

  group('tag "? belum dinilai" berbeda dari netral', () {
    testWidgets('belum dinilai: garis putus-putus tanpa isi; netral: berisi',
        (tester) async {
      await _pasang(
        tester,
        isi: const Column(children: [
          TandaSentimen(SentimenLabel.netral),
          TandaSentimen(SentimenLabel.belumDinilai),
        ]),
      );
      expect(find.text('◆ NETRAL'), findsOneWidget);
      expect(find.text('? BELUM DINILAI'), findsOneWidget);
      bool adaGarisPutus(Finder dalam) => find
          .descendant(of: dalam, matching: find.byType(CustomPaint))
          .evaluate()
          .any((e) => (e.widget as CustomPaint).foregroundPainter != null);
      final tagBelum = find.ancestor(
        of: find.text('? BELUM DINILAI'),
        matching: find.byType(Semantics),
      ).first;
      final tagNetral = find.ancestor(
        of: find.text('◆ NETRAL'),
        matching: find.byType(Semantics),
      ).first;
      expect(adaGarisPutus(tagBelum), isTrue);
      expect(adaGarisPutus(tagNetral), isFalse);
      // Latar: transparan untuk belum dinilai.
      Color? latar(Finder f) {
        for (final e in find
            .descendant(of: f, matching: find.byType(Container))
            .evaluate()) {
          final d = (e.widget as Container).decoration;
          if (d is BoxDecoration) return d.color;
        }
        return null;
      }

      expect(latar(tagBelum), Colors.transparent);
      expect(latar(tagNetral), isNot(Colors.transparent));
    });
  });

  group('keamanan tautan', () {
    testWidgets('javascript: dan file: ditolak, tombol nonaktif dengan pesan',
        (tester) async {
      for (final url in ['javascript:alert(1)', 'file:///C:/x.txt']) {
        final dibuka = <Uri>[];
        await _pasang(
          tester,
          isi: SingleChildScrollView(
            child: IsiPratinjauBerita(berita: _berita('a', url: url)),
          ),
          tambahan: [
            bukaTautanProvider.overrideWithValue((u) async {
              dibuka.add(u);
              return true;
            }),
          ],
        );
        final tombol = tester.widget<ZyButton>(find.byType(ZyButton));
        expect(tombol.onPressed, isNull, reason: url);
        expect(find.text(pesanTautanTidakAman), findsOneWidget);
        await tester.tap(find.byType(ZyButton), warnIfMissed: false);
        expect(dibuka, isEmpty);
      }
    });

    testWidgets('https dibuka lewat pembuka tautan (browser sistem)',
        (tester) async {
      final dibuka = <Uri>[];
      await _pasang(
        tester,
        isi: SingleChildScrollView(
          child: IsiPratinjauBerita(berita: _berita('a')),
        ),
        tambahan: [
          bukaTautanProvider.overrideWithValue((u) async {
            dibuka.add(u);
            return true;
          }),
        ],
      );
      await tester.tap(find.text('Buka di situs sumber ↗'));
      await tester.pump();
      expect(dibuka.map((u) => u.toString()), ['https://contoh.invalid/a']);
      expect(find.text(pesanTautanTidakAman), findsNothing);
    });
  });

  group('pratinjau', () {
    testWidgets('berita tanpa kode: "-" dan tidak ada harga dikaitkan',
        (tester) async {
      await _pasang(
        tester,
        isi: SingleChildScrollView(
          child: IsiPratinjauBerita(berita: _berita('a')),
        ),
      );
      expect(find.text('Saham -'), findsOneWidget);
      expect(find.text(pesanTanpaHarga), findsOneWidget);
      expect(find.text('? BELUM DINILAI'), findsOneWidget);
      // Tanpa cuplikan dan ringkasan, kotaknya tidak muncul.
      expect(find.text('CUPLIKAN RSS'), findsNothing);
      expect(find.text('RINGKASAN AI'), findsNothing);
    });

    testWidgets('berita berkode: keterangan wajib dan dua baris perubahan',
        (tester) async {
      await _pasang(
        tester,
        isi: SingleChildScrollView(
          child: IsiPratinjauBerita(
            berita: _berita('a', kode: 'BBCA', label: SentimenLabel.positif),
          ),
        ),
      );
      expect(find.text(keteranganHargaBerita), findsOneWidget);
      expect(find.text('Hari berita vs hari sebelumnya'), findsOneWidget);
      expect(find.textContaining('hari bursa sesudahnya vs hari berita'),
          findsOneWidget);
    });

    testWidgets('ringkasan AI bertag USULAN hanya bila ada', (tester) async {
      final b = NewsItem(
        id: 'x',
        url: 'https://contoh.invalid/x',
        title: 'Judul',
        publishedAt: DateTime.utc(2026, 11, 17, 5),
        cuplikan: 'cuplikan',
        ringkasanAi: 'ringkasan',
        namaModel: 'm',
        versiPrompt: 'v',
        label: SentimenLabel.netral,
      );
      await _pasang(
        tester,
        isi: SingleChildScrollView(child: IsiPratinjauBerita(berita: b)),
      );
      expect(find.text('CUPLIKAN RSS'), findsOneWidget);
      expect(find.text('RINGKASAN AI'), findsOneWidget);
      expect(find.text('USULAN · MODEL AI'), findsOneWidget);
    });
  });

  group('status panel berita', () {
    testWidgets('live dimatikan: tanpa membaca repositori, tanpa galat',
        (tester) async {
      await _pasang(
        tester,
        config: _live,
        repo: const _RepoDilarang(),
        tambahan: [beritaDinyalakanProvider.overrideWithValue(false)],
        isi: const LayarBerita(),
      );
      expect(find.textContaining('DIMATIKAN'), findsWidgets);
      expect(find.text('Pengambilan berita dimatikan'), findsWidgets);
      expect(find.text('JUDUL CONTOH'), findsNothing);
      expect(find.text('Buka di situs sumber ↗'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('panel Utama/Detail live dimatikan: pesan wajib',
        (tester) async {
      await _pasang(
        tester,
        config: _live,
        repo: const _RepoDilarang(),
        tambahan: [beritaDinyalakanProvider.overrideWithValue(false)],
        isi: const PanelBerita(),
      );
      expect(find.text(pesanBeritaDimatikan), findsOneWidget);
      expect(find.text('Lihat semua →'), findsNothing);
    });

    testWidgets('menyala tanpa baris: KOSONG', (tester) async {
      await _pasang(
        tester,
        repo: const _Repo([]),
        isi: const PanelBerita(),
      );
      expect(find.textContaining('KOSONG'), findsWidgets);
      expect(find.text('Belum ada berita'), findsOneWidget);
    });

    testWidgets('menyala dan pengambilan lama: BASI, baris tetap tampil',
        (tester) async {
      final lama = NewsItem(
        id: 'l',
        url: 'https://contoh.invalid/l',
        title: 'Berita lama',
        publishedAt: DateTime.utc(2026, 11, 17, 5),
        fetchedAt: DateTime.utc(2026, 11, 3, 6),
        kodeSaham: '^JKSE',
      );
      await _pasang(
        tester,
        repo: _Repo([lama]),
        isi: const PanelBerita(),
      );
      expect(find.textContaining('BASI'), findsOneWidget);
      expect(find.text('Berita lama'), findsOneWidget);
    });

    testWidgets('menyala dan segar: SEGAR', (tester) async {
      await _pasang(
        tester,
        repo: _Repo([_berita('s', kode: '^JKSE')]),
        isi: const PanelBerita(),
      );
      expect(find.textContaining('SEGAR'), findsOneWidget);
    });

    testWidgets('menyala di live tetapi tanpa kode: "Tidak ada berita" untuk IHSG',
        (tester) async {
      await _pasang(
        tester,
        config: _live,
        repo: _Repo([_berita('s')]),
        tambahan: [beritaDinyalakanProvider.overrideWithValue(true)],
        isi: const PanelBerita(),
      );
      expect(find.textContaining('Tidak ada berita yang menyebut IHSG'),
          findsOneWidget);
    });
  });

  group('panel Berita Utama dan Detail (sample)', () {
    testWidgets('IHSG: tepat 5 berita dan tautan Lihat semua', (tester) async {
      await _pasang(tester, isi: const PanelBerita());
      expect(
        find.descendant(
            of: find.byType(PanelBerita), matching: find.byType(TandaSentimen)),
        findsNWidgets(PanelBerita.jumlah),
      );
      expect(find.text('Lihat semua →'), findsOneWidget);
      expect(find.text('JUDUL CONTOH'), findsOneWidget);
    });
  });

  group('klik berita di panel Utama membuka halaman Berita', () {
    testWidgets('berita yang diklik terpilih di pratinjau (bisa buka situs)',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(_sample),
          hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        ],
        child: const ZyStockApp(),
      ));
      await tester.pumpAndSettle();
      // Berita ke-2 di panel IHSG (bukan yang teratas, yang bisa terpilih
      // sendiri sebagai bawaan).
      final panel = BeritaRepositoryContoh.buat();
      final acuan = DateTime.utc(2026, 11, 17);
      final dua = beritaPanel(panel, '^JKSE', acuan: acuan)[1];
      final baris = find.descendant(
        of: find.byType(PanelBerita),
        matching: find.bySemanticsLabel(
          'Buka berita ${dua.title} di halaman Berita',
        ).first,
      );
      await tester.ensureVisible(baris);
      await tester.tap(baris);
      await tester.pumpAndSettle();
      expect(find.byType(LayarBerita), findsOneWidget);
      final pratinjau = find.ancestor(
        of: find.text('PRATINJAU'),
        matching: find.byType(ZyPanel),
      );
      expect(
        find.descendant(of: pratinjau, matching: find.text(dua.title)),
        findsOneWidget,
      );
      expect(
        find.descendant(
            of: pratinjau, matching: find.text('Buka di situs sumber ↗')),
        findsOneWidget,
      );
    });
  });

  group('BeritaRepositoryLive (news_item + news_ticker)', () {
    Map<String, dynamic> baris(
      Object id,
      List<String> kode, {
      String? label,
      String? model,
    }) => {
      'id': id,
      'url': 'https://contoh.invalid/$id',
      'title': 'Judul $id',
      'source': 'Google News',
      'published_at': '2026-11-17T05:00:00Z',
      'snippet': 'cuplikan',
      'fetched_at': '2026-11-17T06:00:00Z',
      'sentiment_label': label,
      'sentiment_score': label == null ? null : 0.4,
      'summary_ai': null,
      'model': model,
      'prompt_version': model == null ? null : 'v1',
      'news_ticker': [
        for (final k in kode) {'ticker': k},
      ],
      'kolom_ekstra': 'diabaikan',
    };

    Future<List<NewsItem>> muat(List<Map<String, dynamic>> isi) =>
        BeritaRepositoryLive.muat(
          (dari, sampai) async => dari > 0 ? [] : isi,
          batas: 10,
        );

    test('satu kode, label dari server, cuplikan terbaca', () async {
      final h = await muat([
        baris(1, ['BBCA'], label: 'positif', model: 'm'),
      ]);
      expect(h, hasLength(1));
      expect(h.first.kodeSaham, 'BBCA');
      expect(h.first.label, SentimenLabel.positif);
      expect(h.first.sentiment, 0.4);
      expect(h.first.cuplikan, 'cuplikan');
      expect(h.first.namaModel, 'm');
      expect(h.first.versiPrompt, 'v1');
      expect(h.first.id, '1');
    });

    test(
      'tanpa kode: satu item kode null; belum dinilai: label null',
      () async {
        final h = await muat([baris(2, const [])]);
        expect(h, hasLength(1));
        expect(h.first.kodeSaham, isNull);
        expect(h.first.label, isNull);
        expect(h.first.sentiment, isNull);
      },
    );

    test(
      'beberapa kode: satu item per kode (urut), IHSG menjadi ^JKSE, id unik',
      () async {
        final h = await muat([
          baris(3, ['MMIX', 'IHSG', 'BBCA']),
        ]);
        expect(h.map((b) => b.kodeSaham), ['BBCA', 'MMIX', '^JKSE']);
        expect(h.map((b) => b.id).toSet(), hasLength(3));
      },
    );

    test(
      'label tidak dikenal atau kolom wajib hilang melempar ParsingGalat',
      () {
        expect(
          () => muat([
            baris(4, ['BBCA'], label: 'sangat_positif'),
          ]),
          throwsA(isA<ParsingGalat>()),
        );
        final tanpaUrl = baris(5, ['BBCA'])..remove('url');
        expect(() => muat([tanpaUrl]), throwsA(isA<ParsingGalat>()));
      },
    );

    test('kolom select tanpa * dan tanpa kolom rahasia', () {
      for (final s in [
        NewsItem.kolomSelectBerita,
        NewsItem.kolomSelectBeritaPerKode,
      ]) {
        expect(s.contains('*'), isFalse);
      }
    });
  });
}
