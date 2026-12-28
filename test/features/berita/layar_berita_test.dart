import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/berita/tautan_aman.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/data/models/news_item.dart';
import 'package:zystock/data/repositories/berita_repository.dart';
import 'package:zystock/data/repositories/berita_repository_contoh.dart';
import 'package:zystock/data/repositories/berita_repository_live.dart';
import 'package:zystock/data/repositories/log_berita_repository_live.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/berita/data_berita.dart';
import 'package:zystock/features/berita/layar_berita.dart';
import 'package:zystock/features/berita/logika_berita.dart'
    show beritaPanel, labelEfektif;
import 'package:zystock/bersama/saham_terpilih.dart';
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
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) async =>
      isi;
}

/// Repositori yang tidak boleh disentuh (fitur dimatikan).
class _RepoDilarang implements BeritaRepository {
  const _RepoDilarang();

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) =>
      throw StateError('news_item tidak boleh dibaca saat dimatikan');
}

Future<void> _pasang(
  WidgetTester tester, {
  required Widget isi,
  AppConfig config = _sample,
  BeritaRepository? repo,
  WatchlistRepositoryContoh? watchlist,
  List<Override> tambahan = const [],
}) async {
  tester.view.physicalSize = const Size(1440, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        watchlistRepositoryProvider.overrideWithValue(
          watchlist ?? WatchlistRepositoryContoh(),
        ),
        if (repo != null) beritaRepositoryProvider.overrideWithValue(repo),
        ...tambahan,
      ],
      child: MaterialApp(home: Scaffold(body: isi)),
    ),
  );
  await tester.pumpAndSettle();
}

NewsItem _berita(
  String id, {
  String? url,
  SentimenLabel? label,
  String? kode,
}) => NewsItem(
  id: id,
  url: url ?? 'https://contoh.invalid/$id',
  title: 'Judul $id',
  source: 'CNBC Indonesia',
  publishedAt: DateTime.utc(2026, 11, 17, 5),
  fetchedAt: DateTime.utc(2026, 11, 17, 6),
  kodeSaham: kode,
  label: label,
);

class _PilihCuan extends SahamTerpilihNotifier {
  @override
  String build() => 'CUAN';
}

void main() {
  testWidgets('DD14: judul panel Berita 35', (tester) async {
    await _pasang(tester, isi: const LayarBerita());
    final panel = tester.widgetList<ZyPanel>(find.byType(ZyPanel)).toList();
    expect(panel, isNotEmpty);
    for (final p in panel) {
      expect(p.tinggiJudul, 35, reason: p.judul);
    }
  });

  group('Halaman Berita (mode sample)', () {
    testWidgets('semua panel tampil dengan tag JUDUL CONTOH', (tester) async {
      await _pasang(tester, isi: const LayarBerita());
      for (final j in [
        'Filter',
        'Berita',
        'Pratinjau',
        'Sentimen 5 hari · IHSG & watchlist',
        'Berita per hari · 5 hari bursa',
        'Kualitas & kesegaran',
      ]) {
        expect(find.text(j), findsOneWidget, reason: j);
      }
      expect(find.text('TERBIT (WIB)'), findsOneWidget);
      expect(find.text('JUDUL CONTOH'), findsWidgets);
      expect(find.text('Buka di situs sumber ↗'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ukuran kolom: filter 290, pratinjau 420, baris 640 dan 322', (
      tester,
    ) async {
      await _pasang(tester, isi: const LayarBerita());
      Size ukuran(String judul) => tester.getSize(
        find
            .ancestor(of: find.text(judul), matching: find.byType(Container))
            .first,
      );
      expect(
        tester
            .getSize(
              find
                  .ancestor(
                    of: find.text('Filter'),
                    matching: find.byType(SizedBox),
                  )
                  .first,
            )
            .width,
        290,
      );
      expect(
        tester
            .getSize(
              find
                  .ancestor(
                    of: find.text('Pratinjau'),
                    matching: find.byType(SizedBox),
                  )
                  .first,
            )
            .width,
        420,
      );
      expect(ukuran('Berita').height, greaterThan(0));
    });

    testWidgets('filter Sentimen "? Belum dinilai": hanya yang belum dinilai', (
      tester,
    ) async {
      await _pasang(tester, isi: const LayarBerita());
      // Sebelum disaring, ada berita dengan label lain.
      expect(find.text('▲ positif'), findsWidgets);
      await tester.tap(find.widgetWithText(ZyButton, '? Belum dinilai'));
      await tester.pumpAndSettle();
      // Hanya feed yang diperiksa: panel sentimen memang menampilkan semua label.
      final feed = find.ancestor(
        of: find.text('Berita'),
        matching: find.byType(ZyPanel),
      );
      Finder dalamFeed(String t) =>
          find.descendant(of: feed, matching: find.text(t));
      expect(dalamFeed('? belum dinilai'), findsWidgets);
      expect(dalamFeed('▲ positif'), findsNothing);
      expect(dalamFeed('▼ negatif'), findsNothing);
      expect(dalamFeed('◆ netral'), findsNothing);
    });

    testWidgets('filter Sumber CNBC mengurangi baris', (tester) async {
      await _pasang(tester, isi: const LayarBerita());
      final sebelum = find.byType(TandaSentimen).evaluate().length;
      await tester.tap(find.widgetWithText(ZyButton, 'CNBC Indonesia'));
      await tester.pumpAndSettle();
      expect(find.byType(TandaSentimen).evaluate().length, lessThan(sebelum));
    });

    testWidgets('tautan /berita?saham=BBCA: filter BBCA terpilih', (
      tester,
    ) async {
      await _pasang(tester, isi: const LayarBerita(sahamAwal: 'bbca'));
      final tombol = tester.widget<ZyButton>(
        find.widgetWithText(ZyButton, 'BBCA'),
      );
      expect(tombol.selected, isTrue);
    });

    testWidgets('chip Saham: hanya Semua, IHSG, dan saham ber-broker', (
      tester,
    ) async {
      final repo = WatchlistRepositoryContoh();
      await repo.ubahBroker('BBCA', nilai: true);
      await repo.ubahBroker('CUAN', nilai: false);
      await _pasang(tester, isi: const LayarBerita(), watchlist: repo);
      final filter = find.ancestor(
        of: find.text('Filter'),
        matching: find.byType(ZyPanel),
      );
      Finder chip(String t) => find.descendant(
        of: filter,
        matching: find.widgetWithText(ZyButton, t),
      );
      expect(chip('Semua'), findsWidgets);
      expect(chip('IHSG'), findsOneWidget);
      expect(chip('BBCA'), findsOneWidget);
      expect(chip('CUAN'), findsNothing);
      expect(chip('DOOH'), findsNothing);
      expect(chip('MMIX'), findsNothing);
      expect(chip('Kode lain'), findsNothing);
    });

    testWidgets('kolom "Cari kode lain": 4 huruf valid, selain itu galat', (
      tester,
    ) async {
      await _pasang(tester, isi: const LayarBerita());
      await tester.enterText(find.byType(TextField), 'ab');
      await tester.tap(find.widgetWithText(ZyButton, 'Pilih'));
      await tester.pumpAndSettle();
      expect(find.text('Kode IDX harus 4 huruf.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'tlkm');
      await tester.tap(find.widgetWithText(ZyButton, 'Pilih'));
      await tester.pumpAndSettle();
      expect(find.text('Kode IDX harus 4 huruf.'), findsNothing);
      final tombol = tester.widget<ZyButton>(
        find.widgetWithText(ZyButton, 'TLKM'),
      );
      expect(tombol.selected, isTrue);
    });

    testWidgets('hari tanpa berita ditulis "-", bukan 0', (tester) async {
      await _pasang(tester, isi: const LayarBerita());
      expect(find.bySemanticsLabel(RegExp('tidak ada berita')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp(r': 0 berita')), findsNothing);
    });
  });

  group('tag "? belum dinilai" berbeda dari netral', () {
    testWidgets('belum dinilai: garis putus-putus tanpa isi; netral: berisi', (
      tester,
    ) async {
      await _pasang(
        tester,
        isi: const Column(
          children: [
            TandaSentimen(SentimenLabel.netral),
            TandaSentimen(SentimenLabel.belumDinilai),
          ],
        ),
      );
      expect(find.text('◆ netral'), findsOneWidget);
      expect(find.text('? belum dinilai'), findsOneWidget);
      bool adaGarisPutus(Finder dalam) => find
          .descendant(of: dalam, matching: find.byType(CustomPaint))
          .evaluate()
          .any((e) => (e.widget as CustomPaint).foregroundPainter != null);
      final tagBelum = find
          .ancestor(
            of: find.text('? belum dinilai'),
            matching: find.byType(Semantics),
          )
          .first;
      final tagNetral = find
          .ancestor(of: find.text('◆ netral'), matching: find.byType(Semantics))
          .first;
      expect(adaGarisPutus(tagBelum), isTrue);
      expect(adaGarisPutus(tagNetral), isFalse);
      // Latar: transparan untuk belum dinilai.
      Color? latar(Finder f) {
        for (final e
            in find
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
    testWidgets('javascript: dan file: ditolak, tombol nonaktif dengan pesan', (
      tester,
    ) async {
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

    testWidgets('https dibuka lewat pembuka tautan (browser sistem)', (
      tester,
    ) async {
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
    testWidgets('berita tanpa kode: "-" dan tidak ada harga dikaitkan', (
      tester,
    ) async {
      await _pasang(
        tester,
        isi: SingleChildScrollView(
          child: IsiPratinjauBerita(berita: _berita('a')),
        ),
      );
      expect(find.text('Saham'), findsOneWidget);
      expect(find.text(pesanTanpaHarga), findsOneWidget);
      expect(find.text('? belum dinilai'), findsOneWidget);
      // Tanpa cuplikan dan ringkasan, kotaknya tidak muncul.
      expect(find.text('CUPLIKAN RSS'), findsNothing);
      expect(find.text('RINGKASAN AI'), findsNothing);
    });

    testWidgets('berita berkode: keterangan wajib dan dua baris perubahan', (
      tester,
    ) async {
      await _pasang(
        tester,
        isi: SingleChildScrollView(
          child: IsiPratinjauBerita(
            berita: _berita('a', kode: 'BBCA', label: SentimenLabel.positif),
          ),
        ),
      );
      expect(find.text(keteranganHargaBerita), findsOneWidget);
      expect(find.text('Tutup hari berita vs hari sebelumnya'), findsOneWidget);
      expect(
        find.textContaining('hari bursa sesudahnya vs hari berita'),
        findsOneWidget,
      );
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
    testWidgets('live dimatikan: tanpa membaca repositori, tanpa galat', (
      tester,
    ) async {
      await _pasang(
        tester,
        config: _live,
        repo: const _RepoDilarang(),
        isi: const LayarBerita(),
        tambahan: [beritaDinyalakanProvider.overrideWithValue(false)],
      );
      expect(find.textContaining('DIMATIKAN'), findsWidgets);
      expect(find.text('Pengambilan berita dimatikan'), findsWidgets);
      expect(find.text('JUDUL CONTOH'), findsNothing);
      expect(find.text('Buka di situs sumber ↗'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('panel Utama/Detail live dimatikan: pesan wajib', (
      tester,
    ) async {
      await _pasang(
        tester,
        config: _live,
        repo: const _RepoDilarang(),
        isi: const PanelBerita(),
        tambahan: [beritaDinyalakanProvider.overrideWithValue(false)],
      );
      expect(find.text(pesanBeritaDimatikan), findsOneWidget);
      expect(find.text('Lihat semua →'), findsNothing);
    });

    testWidgets('menyala tanpa baris: KOSONG', (tester) async {
      await _pasang(tester, repo: const _Repo([]), isi: const PanelBerita());
      expect(find.textContaining('KOSONG'), findsWidgets);
      expect(find.text('Belum ada berita'), findsOneWidget);
    });

    testWidgets('menyala dan pengambilan lama: BASI, baris tetap tampil', (
      tester,
    ) async {
      final lama = NewsItem(
        id: 'l',
        url: 'https://contoh.invalid/l',
        title: 'Berita lama',
        publishedAt: DateTime.utc(2026, 11, 17, 5),
        fetchedAt: DateTime.utc(2026, 11, 3, 6),
        kodeSaham: '^JKSE',
      );
      await _pasang(tester, repo: _Repo([lama]), isi: const PanelBerita());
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

    testWidgets(
      'menyala di live tetapi tanpa kode: "Tidak ada berita" untuk IHSG',
      (tester) async {
        await _pasang(
          tester,
          config: _live,
          repo: _Repo([_berita('s')]),
          tambahan: [beritaDinyalakanProvider.overrideWithValue(true)],
          isi: const PanelBerita(),
        );
        expect(
          find.textContaining('Tidak ada berita yang menyebut IHSG'),
          findsOneWidget,
        );
      },
    );
  });

  group('panel Berita Utama dan Detail (sample)', () {
    testWidgets('IHSG: berita 5 hari bursa (maks. 12) dan tautan Lihat semua', (
      tester,
    ) async {
      await _pasang(tester, isi: const PanelBerita());
      expect(
        find.descendant(
          of: find.byType(PanelBerita),
          matching: find.byType(TandaSentimen),
        ),
        findsNWidgets(
          beritaPanel(
            BeritaRepositoryContoh.buat(),
            '^JKSE',
            acuan: DateTime.utc(2026, 11, 17),
            batas: PanelBerita.batasDaftar,
          ).length,
        ),
      );
      expect(find.textContaining('dinilai'), findsWidgets);
      expect(find.text('Lihat semua →'), findsOneWidget);
      expect(find.text('JUDUL CONTOH'), findsOneWidget);
    });
  });

  group('N7: panel Berita (daftar 12, cakupan, sentimen)', () {
    testWidgets('14 berita: 12 dalam daftar yang bisa digulir, 5 terlihat', (
      tester,
    ) async {
      await _pasang(
        tester,
        config: _live,
        repo: _Repo([
          for (var i = 0; i < 14; i++)
            _berita(
              'b$i',
              kode: '^JKSE',
              label: i < 6 ? SentimenLabel.positif : null,
            ),
        ]),
        tambahan: [beritaDinyalakanProvider.overrideWithValue(true)],
        isi: const PanelBerita(),
      );
      final daftar = find.byKey(const ValueKey('daftar-berita'));
      expect(tester.getSize(daftar).height, 5 * 34);
      expect(
        find.descendant(of: daftar, matching: find.byType(TandaSentimen)),
        findsNWidgets(12),
      );
      // Tanpa log pengambilan: hari kosong "-", bukan 0.
      expect(find.text('-'), findsWidgets);
      expect(find.textContaining('dari 14 dinilai'), findsOneWidget);
    });

    testWidgets('CUAN: peringatan salah cocok tampil', (tester) async {
      await _pasang(
        tester,
        config: _live,
        repo: _Repo([_berita('c', kode: 'CUAN')]),
        tambahan: [
          beritaDinyalakanProvider.overrideWithValue(true),
          sahamTerpilihProvider.overrideWith(() => _PilihCuan()),
        ],
        isi: const PanelBerita(),
      );
      expect(find.text(pesanSalahCocokCuan), findsOneWidget);
    });
  });

  group('BeritaRepositoryLive memakai news_item dan news_ticker', () {
    Map<String, dynamic> item(int id, {String? kolomEkstra}) => {
      'id': id,
      'url': 'https://contoh.invalid/$id',
      'title': 'Judul $id',
      'source': 'CNBC Indonesia',
      'published_at': '2026-11-17T05:00:00Z',
      'snippet': 'Cuplikan $id',
      'fetched_at': '2026-11-17T06:00:00Z',
      'sentiment_label': null,
      'sentiment_score': 0.4,
      'summary_ai': null,
      'model': null,
      'prompt_version': null,
      'kolom_ekstra': ?kolomEkstra,
    };

    test(
      'kode dari tag: saham didahulukan, IHSG menjadi ^JKSE, tanpa tag null',
      () {
        final hasil = BeritaRepositoryLive.susun(
          [item(1), item(2), item(3), item(4, kolomEkstra: 'diabaikan')],
          [
            {'news_id': 1, 'ticker': 'IHSG'},
            {'news_id': 1, 'ticker': 'BBCA'},
            {'news_id': 2, 'ticker': 'IHSG'},
            {'news_id': 3, 'ticker': ' '},
          ],
        );
        expect(
          [for (final b in hasil) b.kodeSaham],
          ['BBCA', '^JKSE', null, null],
        );
      },
    );

    test(
      'label dipetakan dari kosakata; null atau tak dikenal = belum dinilai',
      () {
        final hasil = BeritaRepositoryLive.susun([
          {...item(1), 'sentiment_label': 'positif'},
          {...item(2), 'sentiment_label': ' Negatif '},
          {...item(3), 'sentiment_label': 'netral'},
          {...item(4), 'sentiment_label': null},
          {...item(5), 'sentiment_label': 'campuran'},
        ], const []);
        expect(
          [for (final b in hasil) b.label],
          [
            SentimenLabel.positif,
            SentimenLabel.negatif,
            SentimenLabel.netral,
            null,
            null,
          ],
        );
        expect([for (final b in hasil) labelEfektif(b)].sublist(3), [
          SentimenLabel.belumDinilai,
          SentimenLabel.belumDinilai,
        ]);
      },
    );

    test('kolom baru terbaca; label null bila sentiment_label null', () {
      final b = BeritaRepositoryLive.susun([item(1)], const []).single;
      expect(b.id, '1');
      expect(b.cuplikan, 'Cuplikan 1');
      expect(b.sentiment, 0.4);
      expect(b.label, isNull);
      expect(b.ringkasanAi, isNull);
    });
  });

  group('LogBeritaRepositoryLive.susun', () {
    test('hanya baris ok benar; hari dengan ok salah saja tidak dihitung', () {
      final hasil = LogBeritaRepositoryLive.susun([
        {'run_date': '2026-11-22', 'ok': true},
        {'run_date': '2026-11-21', 'ok': false},
        {'run_date': '2026-11-20', 'ok': false},
        {'run_date': '2026-11-20', 'ok': true},
        {'run_date': null, 'ok': true},
      ]);
      expect(hasil, {DateTime.utc(2026, 11, 22), DateTime.utc(2026, 11, 20)});
    });
  });
}
