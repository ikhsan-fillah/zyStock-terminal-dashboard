// Halaman IHSG (DD49 sampai DD59, DD43) terhadap kanvas 05 dan 05b.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/core/pemindai/teks_jenuh.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/core/status/sumber_status.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/kondisi_jenuh_harian.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/harian_saham_repository.dart';
import 'package:zystock/data/repositories/kondisi_jenuh_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/data/repositories/watchlist_repository_contoh.dart';
import 'package:zystock/features/berita/data_berita.dart';
import 'package:zystock/features/ihsg/data_pasar.dart';
import 'package:zystock/features/ihsg/data_pemindai.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/ui/komponen/zy_status_tag.dart';

import '../features/shell/fake_harga.dart';
import 'gambar_desain.dart';
import 'kotak_uji.dart';

const String _folderHasil = 'docs/2026-12-28/desain-desktop/hasil';

/// Rabu 23 Des 2026 22.00 WIB.
final DateTime _sekarang = DateTime.utc(2026, 12, 23, 15);
final DateTime _hari = DateTime.utc(2026, 12, 23);

class _Harian implements HarianSahamRepository {
  const _Harian(this.baris);

  final List<BarisPemindai> baris;

  @override
  Future<List<BarisPemindai>> semua() async => baris;
}

class _Kondisi implements KondisiJenuhRepository {
  const _Kondisi(this.baris);

  final List<KondisiJenuhHarian> baris;

  @override
  Future<List<KondisiJenuhHarian>> semua() async => baris;
}

class _HargaGagal implements HargaRepository {
  const _HargaGagal();

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async =>
      throw StateError('jaringan putus');

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async => null;
}

BarisPemindai _b(
  String kode, {
  double? tutup = 1000,
  double? ubah = 1,
  int? skor,
  bool adaB = false,
  bool perhatian = false,
}) => BarisPemindai(
  kode: kode,
  tanggal: _hari,
  tutup: tutup,
  ubahPct: ubah,
  vsMa20Pct: 0.25,
  vsMa50Pct: -13.62,
  stochK: 58.2,
  volumeRasio: 0.7,
  adaB: adaB,
  sinyal: skor == null
      ? null
      : SinyalSaham(
          label: skor > 2
              ? LabelSinyal.naik
              : skor < -2
              ? LabelSinyal.turun
              : LabelSinyal.netral,
          skor: skor,
          maks: 6,
        ),
  alasanServer: perhatian
      ? const [AlasanPerhatian(JenisAlasan.ubahHarian, 'Ubah harian ≥ 4%')]
      : const [],
);

/// 24 saham: 3 naik, 2 turun, 1 netral, 2 perhatian, sisanya tanpa sinyal.
final List<BarisPemindai> _daftar = [
  _b('BBCA', tutup: 5950, ubah: -0.42, skor: 5, adaB: true),
  _b('BBRI', tutup: 12500, ubah: 2.5, skor: 4),
  _b('DSSA', tutup: 125000, ubah: 3, skor: 3),
  _b('CBRE', tutup: 350, ubah: -6.9, skor: -4, perhatian: true),
  _b('COCO', tutup: 70, ubah: -5, skor: -5, perhatian: true),
  _b('GOTO', tutup: 25, ubah: 4.17, skor: 0),
  for (var i = 0; i < 18; i++) _b('Z${i.toString().padLeft(3, '0')}', ubah: 0),
];

KondisiJenuhHarian _j(String kode, KondisiJenuh kondisi) => KondisiJenuhHarian(
  kode: kode,
  tanggal: _hari,
  terhitung: true,
  kondisi: kondisi,
  umurBar: 0,
  support: 60,
  syaratBerbalik: const SyaratBerbalik(
    momentum: true,
    harga: false,
    volume: false,
  ),
  nilaiRata20: 9e9,
);

/// 2 pantau, 1 berbalik, 1 batal.
final List<KondisiJenuhHarian> _kondisi = [
  _j('COCO', KondisiJenuh.pantau),
  _j('CBRE', KondisiJenuh.pantau),
  _j('GOTO', KondisiJenuh.berbalik),
  _j('BBRI', KondisiJenuh.batal),
];

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

Future<void> _tenang(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<ProviderContainer> _buka(
  WidgetTester tester, {
  double lebar = 1440,
  double tinggi = 1882,
  List<BarisPemindai>? daftar,
  List<KondisiJenuhHarian>? kondisi,
  HargaRepository harga = const HargaTiruan(),
  bool contoh = false,
  Key? kunciGambar,
  List<Override> tambahan = const [],
}) async {
  await muatFontAsli(tester);
  tester.view.physicalSize = Size(lebar, tinggi);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final data = <Override>[
    harianSahamRepositoryProvider.overrideWithValue(_Harian(daftar ?? _daftar)),
    kondisiJenuhRepositoryProvider.overrideWithValue(
      _Kondisi(kondisi ?? _kondisi),
    ),
  ];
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
        if (!contoh) ...data,
        ...tambahan,
      ],
      child: RepaintBoundary(key: kunciGambar, child: const ZyStockApp()),
    ),
  );
  final wadah = ProviderScope.containerOf(
    tester.element(find.byType(ZyStockApp)),
  );
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(TabHalaman))).go(rutIhsg);
  await tester.pumpAndSettle();
  return wadah;
}

String _rute(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(TabHalaman)))
        .routeInformationProvider
        .value
        .uri
        .path;

Finder _k(String kunci) => find.byKey(Key(kunci));
Finder _di(String kunci, Finder f) =>
    find.descendant(of: _k(kunci), matching: f);
Finder _teksDi(String kunci, String teks) => _di(kunci, find.text(teks));

Future<void> _tekan(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

/// Kode baris tabel dari atas ke bawah (hanya yang sedang dibangun).
List<String> _baris(WidgetTester tester) {
  final hasil = <(double, String)>[];
  for (final b in _daftar) {
    final f = _k('dd-baris-${b.kode}');
    if (f.evaluate().isNotEmpty) {
      hasil.add((tester.getTopLeft(f).dy, b.kode));
    }
  }
  hasil.sort((a, b) => a.$1.compareTo(b.$1));
  return [for (final h in hasil) h.$2];
}

String _jumlah(WidgetTester tester) =>
    tester.widget<Text>(_k('jumlah-pemindai')).data!;

void _utuh(WidgetTester tester, String kode, String teks) {
  final p = tester.renderObject<RenderParagraph>(
    _di('dd-baris-$kode', find.text(teks)),
  );
  expect(p.didExceedMaxLines, isFalse, reason: teks);
  expect(
    p.getMaxIntrinsicWidth(double.infinity),
    lessThanOrEqualTo(p.size.width + 0.5),
    reason: '$teks terpotong',
  );
}

const Map<String, String> _kunciPanel = {
  '(tanpa judul)': 'dd-ihsg-chart',
  'Kondisi pasar': 'dd-ihsg-kondisi',
  'Teknikal IHSG': 'dd-ihsg-teknikal',
  'Pemindai saham': 'dd-ihsg-pemindai',
  'Peta panas saham': 'dd-ihsg-peta',
  'Pasar global dan kurs': 'dd-ihsg-global',
  'Berita pasar': 'dd-ihsg-berita',
  'Analisa swing': 'dd-ihsg-swing',
  'Status data': 'dd-ihsg-status',
};

void main() {
  group('DD49 letak', () {
    for (final artboard in ['05-ihsg', '05b-ihsg-saring-jenuh']) {
      testWidgets('panel pada $artboard', (tester) async {
        final wadah = await _buka(tester);
        if (artboard.startsWith('05b')) {
          wadah
              .read(filterPemindaiProvider.notifier)
              .pilih(FilterPemindai.jenuh);
          await tester.pumpAndSettle();
        }
        for (final p in bacaKotak(artboard)) {
          final r = tester.getRect(_k(_kunciPanel[p.panel]!));
          final k = p.kotak;
          expect(r.left, closeTo(k.left, 1), reason: '${p.panel} x');
          expect(r.top, closeTo(k.top, 1), reason: '${p.panel} y');
          expect(r.width, closeTo(k.width, 1), reason: '${p.panel} lebar');
          expect(r.height, closeTo(k.height, 1), reason: '${p.panel} tinggi');
        }
      });
    }

    testWidgets('strip 56 selebar layar di bawah baris tab', (tester) async {
      await _buka(tester);
      expect(
        tester.getRect(_k('dd-ihsg-strip')),
        const Rect.fromLTWH(0, 76, 1440, 56),
      );
      expect(find.text('HARI INI'), findsNothing);
    });

    for (final lebar in [1080.0, 1280.0, 1440.0, 1920.0]) {
      testWidgets('tanpa overflow pada ${lebar.toInt()} px', (tester) async {
        final wadah = await _buka(tester, lebar: lebar);
        expect(tester.takeException(), isNull);
        wadah.read(filterPemindaiProvider.notifier).pilih(FilterPemindai.jenuh);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('DD50, DD51 strip', () {
    testWidgets('isi strip', (tester) async {
      await _buka(tester);
      for (final t in [
        'IHSG',
        'Tren IHSG',
        'Sinyal naik',
        'Sinyal turun',
        'Jenuh bawah',
        'Perhatian',
        '▲ 3 naik',
        '18 tetap',
        '▼ 3 turun',
      ]) {
        expect(_teksDi('dd-ihsg-strip', t), findsOneWidget, reason: t);
      }
      expect(_teksDi('dd-strip-naik', '↗ 3'), findsOneWidget);
      expect(_teksDi('dd-strip-turun', '↘ 2'), findsOneWidget);
      expect(_teksDi('strip-jenuh', '◇ 2 pantau'), findsOneWidget);
      expect(_teksDi('strip-jenuh', '◆ 1 berbalik'), findsOneWidget);
      // Batal ikut ditulis supaya jumlahnya sama dengan chip (DD51).
      expect(_teksDi('strip-jenuh', '✕ 1 batal'), findsOneWidget);
      expect(_teksDi('dd-strip-perhatian', '2'), findsOneWidget);
    });

    testWidgets('angka strip sama dengan chip dan jumlah baris', (
      tester,
    ) async {
      final wadah = await _buka(tester);
      for (final (kunci, filter, chip, n) in [
        ('dd-strip-naik', FilterPemindai.sinyalNaik, '↗ Naik 3', 3),
        ('dd-strip-turun', FilterPemindai.sinyalTurun, '↘ Turun 2', 2),
        ('strip-jenuh', FilterPemindai.jenuh, '◇ Jenuh bawah 4', 4),
        ('dd-strip-perhatian', FilterPemindai.perhatian, 'Perhatian 2', 2),
      ]) {
        wadah.read(cariKodeProvider.notifier).isi('BB');
        await _tekan(tester, _k(kunci));
        expect(wadah.read(filterPemindaiProvider), filter, reason: kunci);
        expect(wadah.read(cariKodeProvider), '', reason: kunci);
        expect(_teksDi('dd-chip-${filter.name}', chip), findsOneWidget);
        expect(_jumlah(tester), '$n dari 24', reason: kunci);
      }
    });

    testWidgets('klik strip menggulir ke Pemindai', (tester) async {
      await _buka(tester, tinggi: 700);
      final sebelum = tester.getRect(_k('dd-ihsg-pemindai')).top;
      expect(sebelum, greaterThan(400));
      await tester.tap(_k('dd-strip-naik'));
      await tester.pumpAndSettle();
      expect(tester.getRect(_k('dd-ihsg-pemindai')).top, lessThan(sebelum));
      expect(tester.getRect(_k('dd-ihsg-pemindai')).bottom, lessThan(720));
    });

    testWidgets('tanpa angka harian: "-", bukan 0', (tester) async {
      await _buka(tester, daftar: const []);
      for (final kunci in [
        'dd-strip-naik',
        'dd-strip-turun',
        'strip-jenuh',
        'dd-strip-perhatian',
      ]) {
        expect(_teksDi(kunci, '-'), findsWidgets, reason: kunci);
        expect(_di(kunci, find.textContaining('0')), findsNothing);
      }
      expect(
        _teksDi('dd-ihsg-pemindai', 'Belum ada angka harian'),
        findsOneWidget,
      );
    });

    testWidgets('harga IHSG gagal: "-" dan tag, tanpa angka karangan', (
      tester,
    ) async {
      await _buka(tester, harga: const _HargaGagal());
      expect(_teksDi('dd-strip-nilai', '-'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('DD52 chart IHSG', () {
    testWidgets('toolbar tanpa judul, zoom 63 tetap, 1T melebar', (
      tester,
    ) async {
      await _buka(tester);
      expect(_di('dd-ihsg-chart', find.textContaining('Chart')), findsNothing);
      for (final t in ['1B', '3B', '6B', '1T', 'MA20', 'MA50', 'Stoch RSI']) {
        expect(_teksDi('dd-ihsg-chart', t), findsOneWidget, reason: t);
      }
      for (final t in ['S/R', 'Fibo', 'MACD']) {
        expect(_teksDi('dd-ihsg-chart', t), findsNothing, reason: t);
      }
      expect(_teksDi('dd-ihsg-chart', '63 hari bursa'), findsOneWidget);
      await _tekan(tester, _teksDi('dd-ihsg-chart', '1T'));
      final teks = tester.widget<Text>(_k('teks-hari-terlihat')).data!;
      expect(int.parse(teks.split(' ').first), greaterThan(126));
    });
  });

  group('DD53, DD54 panel kanan', () {
    testWidgets('Kondisi pasar: baris dan tiga terbesar membuka Detail', (
      tester,
    ) async {
      final wadah = await _buka(tester);
      for (final t in [
        'Kondisi pasar',
        '24 saham di zyStock',
        'Di atas MA20',
        'Di atas MA50',
        'Stoch RSI di atas 80',
        'Stoch RSI di bawah 20',
        'Naik terbesar',
        'Turun terbesar',
        '24 dari 24',
        '0 dari 24',
      ]) {
        expect(_teksDi('dd-ihsg-kondisi', t), findsWidgets, reason: t);
      }
      await _tekan(tester, _k('dd-kondisi-CBRE'));
      expect(_rute(tester), rutDetail);
      expect(wadah.read(sahamTerpilihProvider), 'CBRE');
    });

    testWidgets('Teknikal IHSG: tujuh baris dan ML IHSG', (tester) async {
      await _buka(tester);
      for (final t in [
        'Teknikal IHSG',
        'Tutup vs MA20',
        'MA20 / MA50',
        'Stoch RSI %K / %D',
        'MACD histogram',
        'ATR 14',
        'Support terdekat (pivot)',
        'Resist terdekat (pivot)',
        'ML IHSG',
        'belum ada model aktif',
      ]) {
        expect(_teksDi('dd-ihsg-teknikal', t), findsOneWidget, reason: t);
      }
      expect(
        _di('dd-ihsg-swing', find.textContaining('ML IHSG')),
        findsNothing,
      );
    });
  });

  group('DD55 sampai DD57 Pemindai', () {
    testWidgets('kepala panel, chip berkelompok berurutan', (tester) async {
      await _buka(tester);
      for (final t in [
        'Pemindai saham',
        'Semua saham, ',
        'Klik satu baris untuk membuka Detail saham',
        'Sinyal',
        'Kondisi',
        'Big player',
        'Ritel',
      ]) {
        expect(_teksDi('dd-ihsg-pemindai', t), findsWidgets, reason: t);
      }
      expect(_jumlah(tester), '24 dari 24');
      final urutan = [
        for (final f in [
          FilterPemindai.semua,
          FilterPemindai.watchlist,
          FilterPemindai.b,
          FilterPemindai.sinyalNaik,
          FilterPemindai.sinyalTurun,
          FilterPemindai.jenuh,
          FilterPemindai.perhatian,
          FilterPemindai.bigAkum,
          FilterPemindai.bigDist,
          FilterPemindai.ritelAkum,
          FilterPemindai.ritelDist,
        ])
          tester.getTopLeft(_k('dd-chip-${f.name}')).dx,
      ];
      expect(urutan, [...urutan]..sort());
      // Belum ada kategori broker sama sekali: "-", bukan 0.
      expect(_teksDi('dd-chip-bigAkum', '▲ Akum -'), findsOneWidget);
    });

    testWidgets('mencari kode', (tester) async {
      await _buka(tester);
      await tester.enterText(
        _di('dd-ihsg-pemindai', find.byType(TextField)),
        'bb',
      );
      await tester.pumpAndSettle();
      expect(_baris(tester), unorderedEquals(['BBCA', 'BBRI']));
      expect(_jumlah(tester), '2 dari 24');
    });

    testWidgets('klik judul kolom mengurutkan dan membalik', (tester) async {
      await _buka(tester);
      expect(_baris(tester).first, 'GOTO', reason: 'bawaan: ubah menurun');
      final judul = find.bySemanticsLabel(RegExp('^Urutkan menurut Tutup'));
      await _tekan(tester, judul);
      expect(_baris(tester).first, 'DSSA');
      expect(_teksDi('dd-ihsg-pemindai', 'Tutup ↓'), findsOneWidget);
      await _tekan(tester, judul);
      expect(_baris(tester).first, 'GOTO');
      expect(_teksDi('dd-ihsg-pemindai', 'Tutup ↑'), findsOneWidget);
    });

    testWidgets('klik baris membuka Detail dengan saham itu', (tester) async {
      final wadah = await _buka(tester);
      await _tekan(tester, _k('dd-baris-BBRI'));
      expect(_rute(tester), rutDetail);
      expect(wadah.read(sahamTerpilihProvider), 'BBRI');
    });

    testWidgets('jenuh: dua peringatan, klik baris membuka Detail', (
      tester,
    ) async {
      final wadah = await _buka(tester);
      await _tekan(tester, _k('dd-chip-jenuh'));
      expect(_teksDi('dd-ihsg-pemindai', kalimatKondisiJenuh), findsOneWidget);
      expect(
        _di('dd-ihsg-pemindai', find.textContaining('IHSG ')),
        findsWidgets,
      );
      await _tekan(tester, _k('jenuh-GOTO'));
      expect(_rute(tester), rutDetail);
      expect(wadah.read(sahamTerpilihProvider), 'GOTO');
    });

    testWidgets('harga lima dan enam digit tidak terpotong', (tester) async {
      for (final lebar in [1080.0, 1440.0]) {
        await _buka(tester, lebar: lebar);
        _utuh(tester, 'BBRI', '12.500');
        _utuh(tester, 'DSSA', '125.000');
        _utuh(tester, 'DSSA', '▼ −13,62%');
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('DD58 peta panas', () {
    testWidgets('empat saringan', (tester) async {
      // Tanda B berasal dari watchlist (`broker_collect`).
      final repo = WatchlistRepositoryContoh();
      await repo.ubahBroker('BBCA', nilai: true);
      await _buka(
        tester,
        tambahan: [watchlistRepositoryProvider.overrideWithValue(repo)],
      );
      String n() => tester.widget<Text>(_k('jumlah-peta')).data!;
      expect(n(), '24 dari 24');
      for (final (teks, hasil) in const [
        ('B', '1 dari 24'),
        ('Naik', '3 dari 24'),
        ('Turun', '3 dari 24'),
        ('Semua', '24 dari 24'),
      ]) {
        await _tekan(tester, _teksDi('dd-ihsg-peta', teks));
        expect(n(), hasil, reason: teks);
      }
    });

    testWidgets('klik ubin menampilkan kartu; "Buka Detail saham"', (
      tester,
    ) async {
      final wadah = await _buka(tester);
      expect(_teksDi('dd-ihsg-peta', 'Buka Detail saham'), findsNothing);
      await _tekan(tester, _k('dd-ubin-GOTO'));
      expect(_teksDi('dd-ihsg-peta', '25'), findsOneWidget);
      expect(_teksDi('dd-ihsg-peta', '▲ +4,17%'), findsNWidgets(2));
      await _tekan(tester, _teksDi('dd-ihsg-peta', 'Buka Detail saham'));
      expect(_rute(tester), rutDetail);
      expect(wadah.read(sahamTerpilihProvider), 'GOTO');
    });
  });

  group('DD59 berita, swing, status', () {
    testWidgets('"Semua berita" membuka halaman Berita', (tester) async {
      await _buka(tester);
      await _tekan(tester, _teksDi('dd-ihsg-berita', 'Semua berita'));
      expect(_rute(tester), rutBerita);
    });

    testWidgets('"Buka Analisa swing" membuka halamannya', (tester) async {
      await _buka(tester);
      await _tekan(tester, _teksDi('dd-ihsg-swing', 'Buka Analisa swing'));
      expect(_rute(tester), rutSwing);
    });

    testWidgets('berita kosong', (tester) async {
      await _buka(
        tester,
        tambahan: [beritaSemuaProvider.overrideWith((ref) async => [])],
      );
      expect(
        _teksDi('dd-ihsg-berita', 'Belum ada berita pasar'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('berita gagal dibaca', (tester) async {
      await _buka(
        tester,
        tambahan: [
          beritaSemuaProvider.overrideWithValue(
            AsyncError(StateError('putus'), StackTrace.empty),
          ),
        ],
      );
      expect(_teksDi('dd-ihsg-berita', 'Panel gagal dibaca'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tabel swing: satu baris per saham B; klik membukanya', (
      tester,
    ) async {
      final repo = WatchlistRepositoryContoh();
      await repo.ubahBroker('BBCA', nilai: true);
      await repo.ubahBroker('CUAN', nilai: true);
      final kunci = GlobalKey();
      final wadah = await _buka(
        tester,
        kunciGambar: kunci,
        tambahan: [watchlistRepositoryProvider.overrideWithValue(repo)],
      );
      final tahap = Platform.environment['ZY_GAMBAR_DESAIN'];
      if (tahap != null) {
        await _tenang(tester);
        await simpanGambar(
          tester,
          kunci,
          '$_folderHasil/$tahap/05-ihsg-swing-berisi.png',
        );
      }
      for (final t in [
        'Kode',
        'Arah',
        'Zona entry',
        'R : R',
        'Keyakinan',
        'Tanggal',
        'Status',
      ]) {
        expect(_teksDi('dd-ihsg-swing', t), findsOneWidget, reason: t);
      }
      expect(_k('dd-swing-BBCA'), findsOneWidget);
      expect(_k('dd-swing-CUAN'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _tekan(tester, _k('dd-swing-CUAN'));
      expect(_rute(tester), rutSwing);
      expect(wadah.read(sahamTerpilihProvider), 'CUAN');
    });

    for (final s in FreshnessStatus.values) {
      testWidgets('Status data: enam baris saat ${s.name}', (tester) async {
        await _buka(
          tester,
          tambahan: [
            statusDataIhsgProvider.overrideWithValue(
              AsyncData([
                for (final sumber in const [
                  'Harga IHSG (Yahoo)',
                  'Teknikal IHSG',
                  'Angka harian saham',
                  'Broker summary',
                  'Berita',
                  'Model ML IHSG',
                  'Analisa swing',
                ])
                  (
                    sumber: sumber,
                    status: SumberStatus(status: s, keterangan: 'contoh'),
                  ),
              ]),
            ),
          ],
        );
        expect(
          _di('dd-ihsg-status', find.byType(ZyStatusTag)),
          findsNWidgets(6),
        );
        expect(
          _teksDi('dd-ihsg-status', 'Harga dan teknikal IHSG'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  final tahap = Platform.environment['ZY_GAMBAR_DESAIN'];
  for (final (nama, jenuh) in const [
    ('05-ihsg', false),
    ('05b-ihsg-saring-jenuh', true),
  ]) {
    testWidgets('gambar $nama', (tester) async {
      final kunci = GlobalKey();
      final wadah = await _buka(tester, contoh: true, kunciGambar: kunci);
      if (jenuh) {
        wadah.read(filterPemindaiProvider.notifier).pilih(FilterPemindai.jenuh);
        await tester.pumpAndSettle();
      }
      await _tenang(tester);
      await simpanGambar(tester, kunci, '$_folderHasil/$tahap/$nama.png');
    }, skip: tahap == null);
  }
}
