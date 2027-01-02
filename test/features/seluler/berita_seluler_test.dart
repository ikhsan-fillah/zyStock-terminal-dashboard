import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/news_item.dart';
import 'package:zystock/data/repositories/berita_repository.dart';
import 'package:zystock/data/repositories/log_berita_repository.dart';
import 'package:zystock/data/repositories/log_berita_repository_live.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/berita/data_berita.dart';
import 'package:zystock/features/berita/logika_berita.dart';
import 'package:zystock/features/ihsg/data_pasar.dart';
import 'package:zystock/features/seluler/data_berita_hp.dart';
import 'package:zystock/features/seluler/komponen_berita_hp.dart';
import 'package:zystock/features/seluler/kontrol_cache.dart';
import 'package:zystock/features/seluler/layar_berita_saham.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/panel_berita_saham_hp.dart';
import 'package:zystock/features/seluler/panel_pasar_ihsg.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import 'pasang_seluler.dart';

/// Selasa. Lima hari bursa terakhirnya: 11, 12, 13, 16, 17 November.
final _acuan = DateTime.utc(2026, 11, 17);

DateTime _hari(int tgl) => DateTime.utc(2026, 11, tgl);

NewsItem _b(
  String id, {
  int tgl = 17,
  SentimenLabel? label,
  String? url,
  String kode = 'BBCA',
}) => NewsItem(
  id: id,
  url: url ?? 'https://contoh.invalid/$id',
  title: 'Judul $id tentang $kode yang cukup panjang untuk layar sempit',
  source: 'Sumber contoh',
  publishedAt: DateTime.utc(2026, 11, tgl, 3),
  fetchedAt: DateTime.utc(2026, 11, 17, 3),
  kodeSaham: kode,
  label: label,
);

final _berlabel = [
  _b('a', label: SentimenLabel.positif),
  _b('b', label: SentimenLabel.netral),
  _b('c', tgl: 16, label: SentimenLabel.positif),
  _b('d', tgl: 16, label: SentimenLabel.negatif),
  _b('e', tgl: 12),
];

class _Berita implements BeritaRepository {
  const _Berita(this.isi);

  final List<NewsItem> isi;

  @override
  Future<List<NewsItem>> berita({String? kodeSaham, int batas = 50}) async => [
    ...isi,
  ];
}

class _Log implements LogBeritaRepository {
  const _Log(this.tanggal);

  final Set<DateTime> tanggal;

  @override
  Future<Set<DateTime>> hariDiambil(String kode, {int hari = 21}) async => {
    ...tanggal,
  };
}

List<Override> _data(List<NewsItem> berita, {Set<DateTime>? log}) => [
  beritaRepositoryProvider.overrideWithValue(_Berita(berita)),
  logBeritaRepositoryProvider.overrideWithValue(_Log(log ?? const {})),
  tanggalAcuanBeritaProvider.overrideWithValue(_acuan),
];

Future<void> _detail(
  WidgetTester tester,
  List<Override> overrides, {
  Size ukuran = const Size(412, 9000),
  double skala = 1,
}) async {
  await pasangSeluler(
    tester,
    ukuran: ukuran,
    skalaTeks: skala,
    overrides: overrides,
  );
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  ProviderScope.containerOf(tester.element(find.byType(LayarDetailSeluler)))
      .read(sahamTerpilihProvider.notifier)
      .pilih('BBCA');
  await tester.pumpAndSettle();
}

Future<void> _semua(WidgetTester tester) async {
  final tombol = find.textContaining(RegExp('^Lihat (semua|per tanggal)'));
  await tester.ensureVisible(tombol);
  await tester.pumpAndSettle();
  await tester.tap(tombol);
  await tester.pumpAndSettle();
}

Future<void> _bagian(
  WidgetTester tester,
  Widget isi, {
  List<Uri>? dibuka,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        bukaTautanProvider.overrideWithValue((u) async {
          dibuka?.add(u);
          return true;
        }),
      ],
      child: MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: isi)),
      ),
    ),
  );
}

Finder _di(Type jenis, Finder f) =>
    find.descendant(of: find.byType(jenis), matching: f);

void main() {
  group('0 dan "-"', () {
    BeritaSahamHp susun(List<NewsItem> semua, Set<DateTime> log) =>
        susunBeritaSaham(
          semua,
          'BBCA',
          status: FreshnessStatus.segar,
          acuan: _acuan,
          hariDiambil: log,
        );

    test('hari tercatat diambil 0, selain itu null', () {
      final d = susun([_b('a')], {_hari(16), _hari(12)});
      expect(
        {for (final h in d.hari) h.tanggal.day: h.jumlah},
        {17: 1, 16: 0, 13: null, 12: 0, 11: null},
      );
      expect(d.jumlah, 1);
    });

    test('tanpa judul: 0 bila ada pengambilan, "-" bila tidak', () {
      expect(susun(const [], {_hari(17)}).jumlah, 0);
      expect(susun(const [], const {}).jumlah, isNull);
      // Log di luar masa simpan tidak membuat 0.
      expect(susun(const [], {_hari(6)}).jumlah, isNull);
    });

    test('bar IHSG tertinggal: hari yang bisa sudah dihapus tidak 0', () {
      // Ada berita 18 Nov, jadi masa simpan server bisa sudah mulai 12 Nov.
      final d = susun([_b('x', tgl: 18, kode: 'TLKM')], {_hari(11), _hari(12)});
      expect(
        {for (final h in d.hari) h.tanggal.day: h.jumlah},
        {17: null, 16: null, 13: null, 12: 0, 11: null},
      );
    });

    test('judul saham dari daftar per saham, bukan dari 300 se-pasar', () {
      final semua = [
        for (var i = 0; i < batasBeritaDimuat; i++) _b('x$i', kode: 'TLKM'),
      ];
      final d = susunBeritaSaham(
        semua,
        'BBCA',
        status: FreshnessStatus.segar,
        acuan: _acuan,
        hariDiambil: {_hari(16), _hari(12)},
        milik: [_b('lama', tgl: 11)],
      );
      expect(
        {for (final h in d.hari) h.tanggal.day: h.jumlah},
        {17: null, 16: 0, 13: null, 12: 0, 11: 1},
      );
    });

    test('panel desktop: terpotong tidak ditulis 0', () {
      final semua = [
        for (var i = 0; i < batasBeritaDimuat; i++)
          _b('x$i', tgl: i < 10 ? 17 : 13, kode: 'TLKM'),
      ];
      final hari = beritaPerHariBedaNol(
        const [],
        _acuan,
        hariDiambil: {_hari(11), _hari(12), _hari(13), _hari(16), _hari(17)},
        mulaiNol: mulaiNolBerita(semua, _acuan, batas: batasBeritaDimuat),
      );
      expect([for (final h in hari) h.jumlah], [null, null, null, 0, 0]);
    });

    test('berita bertag saham dan IHSG tetap berita pasar', () {
      final b = NewsItem(
        id: 'g',
        url: 'https://contoh.invalid/g',
        title: 'IHSG dan BBCA',
        publishedAt: DateTime.utc(2026, 11, 17, 3),
        kodeSaham: 'BBCA',
        kodeTag: const ['BBCA', '^JKSE'],
      );
      expect(beritaPasar([b, _b('s')], acuan: _acuan), [b]);
    });

    test('daftar dimuat terpotong: hari tertua tidak ditulis 0', () {
      final semua = [
        for (var i = 0; i < batasBeritaDimuat; i++)
          _b('x$i', tgl: i < 10 ? 17 : 13, kode: 'TLKM'),
      ];
      final d = susun(semua, {_hari(17), _hari(16), _hari(13), _hari(12)});
      expect(
        {for (final h in d.hari) h.tanggal.day: h.jumlah},
        {17: 0, 16: 0, 13: null, 12: null, 11: null},
      );
    });

    test('judul akhir pekan mendapat tanggalnya sendiri', () {
      final d = susun([_b('a', tgl: 15)], const {});
      expect([for (final h in d.hari) h.tanggal.day], [17, 16, 15, 13, 12, 11]);
    });

    test('log: baris tanpa kode mencakup semua saham', () {
      expect(
        LogBeritaRepositoryLive.saringKode('BBCA'),
        'ticker.is.null,ticker.eq.BBCA',
      );
      expect(
        LogBeritaRepositoryLive.saringKode('^JKSE'),
        'ticker.is.null,ticker.eq.IHSG',
      );
      expect(
        LogBeritaRepositoryLive.saringKode('A,ok.eq.false'),
        'ticker.is.null',
      );
    });

    testWidgets('berita pasar 0 menyebut hari yang belum terambil', (
      tester,
    ) async {
      await _bagian(
        tester,
        IsiBeritaPasar(
          (status: FreshnessStatus.segar, judul: const []),
          diambil: true,
          belumTerambil: 3,
          onBuka: (_) async {},
        ),
      );
      expect(find.textContaining('3 hari belum terambil.'), findsOneWidget);
    });

    testWidgets('berita pasar kosong: "0 berita" atau "-"', (tester) async {
      for (final diambil in [true, false]) {
        await _bagian(
          tester,
          IsiBeritaPasar(
            (status: FreshnessStatus.kosong, judul: const []),
            diambil: diambil,
            onBuka: (_) async {},
          ),
        );
        expect(find.text('0 berita'), diambil ? findsOneWidget : findsNothing);
        expect(find.text('-'), diambil ? findsNothing : findsOneWidget);
      }
    });
  });

  for (final status in FreshnessStatus.values) {
    testWidgets('bagian berita saham, status ${status.name}', (tester) async {
      final kosong = status == FreshnessStatus.kosong;
      await _bagian(
        tester,
        IsiBeritaSaham(
          kode: 'BBCA',
          data: susunBeritaSaham(
            kosong ? const [] : _berlabel,
            'BBCA',
            status: status,
            acuan: _acuan,
            hariDiambil: const {},
          ),
        ),
      );
      expect(find.text(namaStatus(status)), findsOneWidget);
      expect(
        find.byType(DaftarJudulBerita),
        kosong || status == FreshnessStatus.dimatikan
            ? findsNothing
            : findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('hanya tautan http(s) yang dibuka', (tester) async {
    final dibuka = <Uri>[];
    await _bagian(
      tester,
      DaftarJudulBerita([
        _b('jahat', url: 'javascript:alert(1)'),
        _b('berkas', url: 'file:///c:/x'),
        _b('aman'),
      ]),
      dibuka: dibuka,
    );
    await tester.tap(find.textContaining('Judul jahat'));
    await tester.tap(find.textContaining('Judul berkas'));
    await tester.tap(find.textContaining('Judul aman'));
    await tester.pump();
    expect(dibuka, [Uri.parse('https://contoh.invalid/aman')]);
  });

  testWidgets('tanpa sentimen: judul tampil tanpa label', (tester) async {
    await _detail(tester, _data([_b('a'), _b('b', tgl: 16)]));
    expect(find.textContaining('Judul a tentang'), findsOneWidget);
    expect(find.byType(TagSentimen), findsNothing);
    expect(find.text('Positif'), findsNothing);
    expect(find.text('Netral'), findsNothing);
    expect(
      find.textContaining('Belum ada berita yang dinilai'),
      findsOneWidget,
    );
    expect(find.text(catatanLabelSentimen), findsNothing);

    await _semua(tester);
    expect(find.byType(LayarBeritaSaham), findsOneWidget);
    expect(find.byType(TagSentimen), findsNothing);
    expect(find.bySemanticsLabel(RegExp('^Saring ')), findsNothing);
  });

  testWidgets('Detail 3 judul, lalu saringan dan tanggal di layar semua', (
    tester,
  ) async {
    await _detail(tester, _data(_berlabel, log: {_hari(13)}));
    expect(find.text('Lihat semua 5 berita'), findsOneWidget);
    expect(
      _di(BeritaSahamDetailHp, find.byType(TagSentimen)),
      findsNWidgets(judulBeritaDetail),
    );
    expect(find.text('4 dari 5 dinilai.'), findsOneWidget);
    expect(find.text(catatanLabelSentimen), findsOneWidget);

    await _semua(tester);
    expect(find.text('Selasa, 17 Nov'), findsOneWidget);
    expect(find.text('Jumat, 13 Nov'), findsOneWidget);
    expect(find.text('0 berita'), findsOneWidget);
    expect(find.text('-  Berita hari itu belum terambil.'), findsOneWidget);
    expect(find.textContaining('bisa keliru'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Saring Negatif, 1 berita'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Judul d tentang'), findsOneWidget);
    expect(find.textContaining('Judul a tentang'), findsNothing);
    // Saat disaring tanggal tanpa kecocokan disembunyikan, bukan "0 berita".
    expect(find.text('Jumat, 13 Nov'), findsNothing);
    expect(find.text('0 berita'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Kembali'));
    await tester.pumpAndSettle();
    expect(find.byType(BeritaSahamDetailHp), findsOneWidget);
  });

  testWidgets('saringan yang chip-nya hilang tidak berlaku lagi', (
    tester,
  ) async {
    final isi = [..._berlabel];
    await _detail(tester, [
      beritaRepositoryProvider.overrideWithValue(_Berita(isi)),
      logBeritaRepositoryProvider.overrideWithValue(const _Log({})),
      tanggalAcuanBeritaProvider.overrideWithValue(_acuan),
    ]);
    await _semua(tester);
    await tester.tap(find.bySemanticsLabel('Saring Belum dinilai, 1 berita'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Judul a tentang'), findsNothing);

    // Judul "e" selesai dinilai.
    isi[4] = _b('e', tgl: 12, label: SentimenLabel.netral);
    unawaited(
      segarkanSemua(
        ProviderScope.containerOf(
          tester.element(find.byType(LayarBeritaSaham)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Judul a tentang'), findsOneWidget);
  });

  testWidgets('berita dimatikan: status dimatikan, tanpa judul', (
    tester,
  ) async {
    await _detail(tester, [
      ..._data(_berlabel),
      beritaAktifProvider.overrideWithValue(false),
    ]);
    expect(
      _di(
        BeritaSahamDetailHp,
        find.text(namaStatus(FreshnessStatus.dimatikan)),
      ),
      findsOneWidget,
    );
    expect(find.byType(DaftarJudulBerita), findsNothing);
    expect(find.textContaining('Lihat semua'), findsNothing);
  });

  testWidgets('segarkan membaca ulang log pengambilan', (tester) async {
    final log = <DateTime>{};
    await _detail(tester, [
      beritaRepositoryProvider.overrideWithValue(const _Berita([])),
      logBeritaRepositoryProvider.overrideWithValue(_Log(log)),
      tanggalAcuanBeritaProvider.overrideWithValue(_acuan),
    ]);
    expect(find.text('Berita belum terambil.'), findsOneWidget);

    log.add(_hari(17));
    unawaited(
      segarkanSemua(
        ProviderScope.containerOf(
          tester.element(find.byType(LayarDetailSeluler)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(_di(BeritaSahamDetailHp, find.text('0 berita')), findsOneWidget);
  });

  for (final skala in [1.0, 2.0]) {
    testWidgets('layar berita muat di 360 dp, teks ${skala}x', (tester) async {
      await _detail(
        tester,
        _data(_berlabel, log: {_hari(13)}),
        // MT1, MF1: panel baru di atasnya, layar uji ditinggikan.
        ukuran: const Size(360, 24000),
        skala: skala,
      );
      expect(tester.takeException(), isNull);
      await _semua(tester);
      expect(tester.takeException(), isNull);
    });
  }
}
