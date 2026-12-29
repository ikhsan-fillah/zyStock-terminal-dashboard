// Bar saham dan pemilih saham (DD30 sampai DD42) terhadap kanvas 02 dan 02b.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:zystock/app.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/broker/perhatian.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/core/swing/status_sentuh.dart';
import 'package:zystock/core/watchlist/universe.dart';
import 'package:zystock/data/models/kondisi_jenuh_harian.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/models/swing_status.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/bar_saham/bar_saham.dart';
import 'package:zystock/features/bar_saham/pemilih_saham.dart';
import 'package:zystock/features/detail/panel_teknikal_detail.dart';
import 'package:zystock/features/detail/tab_detail.dart';
import 'package:zystock/features/ihsg/data_pemindai.dart';
import 'package:zystock/features/shell/rute.dart';
import 'package:zystock/features/shell/tab_halaman.dart';
import 'package:zystock/features/swing/data_swing.dart';
import 'package:zystock/features/utama/data_utama.dart';
import 'package:zystock/features/utama/chart/baris_detail.dart';
import 'package:zystock/features/utama/panel_chart.dart';
import 'package:zystock/features/watchlist/data_universe.dart';
import 'package:zystock/ui/komponen/zy_focusable.dart';
import 'package:zystock/ui/tema/zy_colors.dart';

import '../features/shell/fake_harga.dart';
import 'gambar_desain.dart';
import 'kotak_uji.dart';

final _rabu = DateTime.utc(2026, 12, 23);

const _a = ArahKategori.akumulasi;
const _d = ArahKategori.distribusi;

/// Baris contoh kanvas 02 (BBCA) dan variasinya.
BarisPemindai _baris(
  String kode, {
  double? tutup = 5950,
  double? ubah = -0.42,
  bool adaB = true,
  KategoriKelompok big = const KategoriKelompok(d7: _a, m1: _a, m3: _a),
  KategoriKelompok ritel = const KategoriKelompok(d7: _d, m1: _d, m3: _d),
  SinyalSaham? sinyal = const SinyalSaham(
    label: LabelSinyal.naik,
    skor: 5,
    maks: 8,
  ),
  List<AlasanPerhatian> alasan = const [
    AlasanPerhatian(JenisAlasan.big, 'BIG ▲', arah: _a),
    AlasanPerhatian(JenisAlasan.ritel, 'RITEL ▼', arah: _d),
  ],
  KondisiJenuh? jenuh,
  DateTime? tanggal,
}) => BarisPemindai(
  kode: kode,
  tanggal: tanggal ?? _rabu,
  tutup: tutup,
  ubahPct: ubah,
  adaB: adaB,
  kategori: KategoriBroker(big: big, ritel: ritel),
  sinyal: sinyal,
  alasanServer: alasan,
  jenuh: KondisiJenuhHarian(
    kode: kode,
    terhitung: true,
    tanggal: tanggal ?? _rabu,
    kondisi: jenuh,
    umurBar: jenuh == null ? null : 2,
  ),
);

/// 154 saham: BBCA, ADRO, UNVR, dan 151 lainnya, urut abjad.
final List<BarisUniverse> _universe = [
  const BarisUniverse(kode: 'ADRO'),
  const BarisUniverse(kode: 'BBCA', diWatchlist: true, brokerCollect: true),
  const BarisUniverse(kode: 'UNVR'),
  for (var i = 0; i < 151; i++)
    BarisUniverse(
      kode:
          'C${String.fromCharCode(65 + i ~/ 26)}'
          '${String.fromCharCode(65 + i % 26)}A',
    ),
]..sort((a, b) => a.kode.compareTo(b.kode));

final _analisa = SwingAnalisa(
  ticker: 'BBCA',
  tanggal: DateTime.utc(2026, 11, 23),
  id: 's1',
);

List<Override> _data({
  List<BarisPemindai>? baris,
  List<SwingAnalisa>? analisa,
  StatusSentuh? status = StatusSentuh.terlewat,
  Override? harian,
  DateTime? acuan,
}) => [
  harian ??
      barisPemindaiProvider.overrideWith(
        (ref) async => baris ?? [_baris('BBCA')],
      ),
  daftarUniverseProvider.overrideWith((ref) async => _universe),
  swingSemuaProvider.overrideWithValue(AsyncData(analisa ?? [_analisa])),
  statusAnalisaSwingProvider.overrideWith(
    (ref, id) => status == null
        ? const StatusSwingBelum()
        : StatusSwingAda(
            SwingStatus(
              swingId: 's1',
              ticker: 'BBCA',
              tanggalAcuan: DateTime.utc(2026, 11, 23),
              status: status,
            ),
          ),
  ),
  tanggalAcuanProvider.overrideWithValue(acuan ?? _rabu),
];

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this.awal);

  final String? awal;

  @override
  String build() => awal ?? super.build();
}

/// App penuh (mode sample) dengan data bar saham buatan, di rute [rute].
Future<ProviderContainer> _buka(
  WidgetTester tester, {
  double lebar = 1440,
  double tinggi = 900,
  String rute = rutDetail,
  String? saham = 'BBCA',
  List<Override>? data,
  Key? kunciGambar,
  bool tenang = true,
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
        hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
        sahamTerpilihProvider.overrideWith(() => _Terpilih(saham)),
        ...data ?? _data(),
      ],
      child: RepaintBoundary(key: kunciGambar, child: const ZyStockApp()),
    ),
  );
  final wadah = ProviderScope.containerOf(
    tester.element(find.byType(ZyStockApp)),
  );
  await tester.pumpAndSettle();
  await _ke(tester, rute, tenang: tenang);
  return wadah;
}

Future<void> _ke(WidgetTester tester, String rute, {bool tenang = true}) async {
  GoRouter.of(tester.element(find.byType(TabHalaman))).go(rute);
  if (tenang) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _sel(String id) => find.byKey(Key('dd-saham-$id'));

Finder _diSel(String id, String teks) =>
    find.descendant(of: _sel(id), matching: find.text(teks));

/// Apakah sel [id] berlatar rowSel (DD35).
bool _menyala(WidgetTester tester, String id) => tester
    .widgetList<Container>(
      find.descendant(of: _sel(id), matching: find.byType(Container)),
    )
    .any((c) => (c.decoration as BoxDecoration?)?.color == ZyColors.rowSel);

String _kode(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('dd-saham-teks-kode'))).data!;

const _enam = ['sinyal', 'big', 'ritel', 'jenuh', 'perhatian', 'swing'];

/// Tidak ada tag atau nama sel yang terpotong atau keluar dari selnya.
void _tidakTerpotong(WidgetTester tester) {
  for (final id in _enam) {
    final sel = tester.getRect(_sel(id));
    final tag = find.byKey(Key('dd-saham-tag-$id'));
    if (tag.evaluate().isNotEmpty) {
      final t = tester.getRect(tag);
      expect(t.right, lessThanOrEqualTo(sel.right - 1), reason: 'tag $id');
    }
    for (final e
        in find
            .descendant(of: _sel(id), matching: find.byType(Text))
            .evaluate()) {
      final teks = (e.widget as Text);
      if (teks.overflow == TextOverflow.ellipsis) continue;
      final r = tester.getRect(find.byWidget(teks));
      expect(
        r.right,
        lessThanOrEqualTo(sel.right),
        reason: '$id: ${teks.data}',
      );
    }
  }
}

Future<void> _bukaPemilih(WidgetTester tester) async {
  await tester.tap(_sel('kode'));
  await tester.pumpAndSettle();
}

Finder get _pemilih => find.byType(PanelPemilihSaham);

Finder _barisPemilih(String kode) => find.byKey(ValueKey('pilih-$kode'));

Future<void> _tekan(WidgetTester tester, LogicalKeyboardKey tombol) async {
  await tester.sendKeyEvent(tombol);
  await tester.pumpAndSettle();
}

void main() {
  group('DD30 tempat bar saham', () {
    testWidgets('ada di Detail, Analisa swing, Berita, Fundamental saja', (
      tester,
    ) async {
      await _buka(tester, rute: rutIhsg);
      expect(find.byType(BarSaham), findsNothing);
      for (final r in [rutDetail, rutSwing, rutBerita, rutFundamental]) {
        await _ke(tester, r);
        expect(find.byType(BarSaham), findsOneWidget, reason: r);
        expect(tester.getSize(_sel('bar')).height, 56, reason: r);
      }
      for (final r in [rutIhsg, rutTeknikal, rutOrbit]) {
        await _ke(tester, r, tenang: false);
        expect(find.byType(BarSaham), findsNothing, reason: r);
      }
    });

    testWidgets('DD20: tetap di atas saat halaman digulir', (tester) async {
      await _buka(tester);
      final sebelum = tester.getTopLeft(_sel('bar'));
      await tester.drag(find.byType(PanelChart), const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(_sel('bar')), sebelum);
    });
  });

  group('letak 1440 terhadap kanvas', () {
    testWidgets('02 bar saham', (tester) async {
      await _buka(tester);
      final asal = tester.getTopLeft(_sel('bar'));
      expect(asal, const Offset(0, 76));
      const kunci = {
        'Bar saham': 'dd-saham-bar',
        'Tombol kode': 'dd-saham-kode',
        'Harga': 'dd-saham-harga',
        'Sel Sinyal': 'dd-saham-sinyal',
        'Sel Big player': 'dd-saham-big',
        'Sel Ritel': 'dd-saham-ritel',
        'Sel Jenuh bawah': 'dd-saham-jenuh',
        'Sel Perhatian': 'dd-saham-perhatian',
        'Sel Analisa swing': 'dd-saham-swing',
        'Tag Sinyal': 'dd-saham-tag-sinyal',
        'Tag Big player': 'dd-saham-tag-big',
        'Tag Ritel': 'dd-saham-tag-ritel',
        'Tag Perhatian': 'dd-saham-tag-perhatian',
        'Tag Analisa swing': 'dd-saham-tag-swing',
      };
      final selisih = <String>[];
      // LB2: kolom harga melebar dua baris; x dan lebar sel dari
      // `docs/2026-12-29/buy-sell/ukuran/02-bar-saham-lima-status.md`.
      const selBaru = {
        'Harga': (98.8, 236.0),
        'Sinyal': (334.8, 166.2),
        'Big player': (501.0, 207.7),
        'Ritel': (708.7, 207.8),
        'Jenuh bawah': (916.5, 166.2),
        'Perhatian': (1082.7, 199.4),
        'Analisa swing': (1282.1, 157.9),
      };
      for (final p in bacaKotak('02-bar-saham')) {
        final r = tester.getRect(find.byKey(Key(kunci[p.panel]!))).shift(-asal);
        final tag = p.panel.startsWith('Tag ');
        final sel = selBaru[p.panel.replaceFirst(RegExp('^(Sel|Tag) '), '')];
        var k = p.kotak;
        if (p.panel == 'Harga' || p.panel.startsWith('Sel ')) {
          k = Rect.fromLTWH(sel!.$1, k.top, sel.$2, k.height);
        } else if (tag) {
          k = Rect.fromLTWH(sel!.$1 + 12, k.top, k.width, k.height);
        }
        // Lebar tag mengikuti lebar glif ▲▼↗ di font cadangan, yang selisih
        // sampai 1,5 px dari Chrome; dicatat di laporan D3.
        if ((r.left - k.left).abs() > 1 ||
            (r.top - k.top).abs() > 1 ||
            (!tag && (r.width - k.width).abs() > 1) ||
            (r.height - k.height).abs() > 1) {
          selisih.add('${p.panel}: app $r, kanvas $k');
        }
      }
      expect(selisih, isEmpty);
    });

    testWidgets('02b pemilih', (tester) async {
      await _buka(tester);
      final asal = tester.getTopLeft(_sel('bar'));
      await _bukaPemilih(tester);
      final kunci = {
        'Pemilih': _sel('pemilih'),
        'Kolom cari': _sel('cari'),
        'Baris pertama': _barisPemilih(_universe.first.kode),
      };
      for (final p in bacaKotak('02b-pemilih-saham')) {
        // Baris menyisihkan ruang bilah gulir (CLAUDE.md h).
        final r = tester.getRect(kunci[p.panel]!).shift(-asal);
        expect(r.left, closeTo(p.kotak.left, 1), reason: p.panel);
        expect(r.top, closeTo(p.kotak.top, 1), reason: p.panel);
        expect(r.height, closeTo(p.kotak.height, 1), reason: p.panel);
        final lebar = p.panel == 'Baris pertama'
            ? p.kotak.width - 8
            : p.kotak.width;
        expect(r.width, closeTo(lebar, 1), reason: p.panel);
      }
    });
  });

  group('DD33, DD34 isi sel', () {
    testWidgets('saham B lengkap', (tester) async {
      await _buka(tester);
      expect(_kode(tester), 'BBCA');
      expect(_diSel('harga', '5.950'), findsOneWidget);
      expect(_diSel('harga', '▼ −0,42%'), findsOneWidget);
      expect(_diSel('sinyal', '↗ NAIK +5/8'), findsOneWidget);
      expect(_diSel('big', '▲ AKUM 7D·1M·3M'), findsOneWidget);
      expect(_diSel('ritel', '▼ DIST 7D·1M·3M'), findsOneWidget);
      expect(_diSel('jenuh', '-'), findsOneWidget);
      expect(_diSel('jenuh', 'tidak dalam kondisi ini'), findsOneWidget);
      expect(_diSel('perhatian', 'Big ▲'), findsOneWidget);
      expect(_diSel('perhatian', '+1 alasan'), findsOneWidget);
      expect(_diSel('swing', 'TERLEWAT'), findsOneWidget);
      expect(_diSel('swing', '23 Nov'), findsOneWidget);
      expect(find.byTooltip('Kelompok broker besar'), findsOneWidget);
      expect(
        find.byTooltip('Skor aturan teknikal, bukan prediksi'),
        findsOneWidget,
      );
      expect(find.byTooltip('Kondisi, bukan sinyal beli'), findsOneWidget);
      expect(find.byTooltip('Big ▲\nRitel ▼'), findsOneWidget);
    });

    testWidgets('bukan saham B', (tester) async {
      await _buka(tester, data: _data(baris: [_baris('BBCA', adaB: false)]));
      for (final id in ['big', 'ritel']) {
        expect(_diSel(id, '-'), findsOneWidget);
        expect(_diSel(id, 'bukan saham B'), findsOneWidget);
      }
    });

    testWidgets('saham tanpa data: kode tetap, sel lain "-"', (tester) async {
      await _buka(
        tester,
        saham: 'UNVR',
        data: _data(analisa: const []),
      );
      expect(_kode(tester), 'UNVR');
      expect(_diSel('harga', '-'), findsOneWidget);
      for (final id in _enam) {
        expect(_diSel(id, '-'), findsOneWidget, reason: id);
      }
    });

    testWidgets('belum ada analisa', (tester) async {
      await _buka(tester, data: _data(analisa: const []));
      expect(_diSel('swing', '-'), findsOneWidget);
    });

    testWidgets('analisa belum dievaluasi', (tester) async {
      await _buka(tester, data: _data(status: null));
      expect(_diSel('swing', 'Belum dievaluasi'), findsOneWidget);
      expect(_diSel('swing', '23 Nov'), findsOneWidget);
    });

    testWidgets('sedang memuat: ruangnya tetap', (tester) async {
      await _buka(
        tester,
        tenang: false,
        data: _data(
          harian: barisPemindaiProvider.overrideWithValue(const AsyncLoading()),
        ),
      );
      expect(_diSel('harga', '…'), findsOneWidget);
      expect(_diSel('sinyal', '…'), findsOneWidget);
      expect(tester.getSize(_sel('bar')).height, 56);
      expect(tester.getSize(_sel('sinyal')).width, closeTo(166.2, 1));
    });

    testWidgets('galat: "-" dengan "gagal dibaca"', (tester) async {
      await _buka(
        tester,
        data: _data(
          harian: barisPemindaiProvider.overrideWithValue(
            AsyncError(Exception('x'), StackTrace.empty),
          ),
        ),
      );
      expect(_kode(tester), 'BBCA');
      expect(_diSel('harga', '-'), findsOneWidget);
      for (final id in ['sinyal', 'big', 'ritel', 'jenuh', 'perhatian']) {
        expect(_diSel(id, '-'), findsOneWidget, reason: id);
        expect(_diSel(id, 'gagal dibaca'), findsOneWidget, reason: id);
      }
    });

    testWidgets('DD102 basi: redup dan ditandai tanggalnya', (tester) async {
      await _buka(tester, data: _data(acuan: DateTime.utc(2026, 12, 28)));
      expect(_diSel('harga', '◔ Penutupan 23 Des'), findsOneWidget);
      expect(
        find.descendant(
          of: _sel('sinyal'),
          matching: find.byWidgetPredicate(
            (w) => w is Opacity && w.opacity < 1,
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Jenuh bawah empat keadaan', (tester) async {
      for (final (k, teks) in const [
        (KondisiJenuh.pantau, '◇ Pantau'),
        (KondisiJenuh.berbalik, '◆ Berbalik'),
        (KondisiJenuh.batal, '✕ Batal'),
        (null, '-'),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await _buka(
          tester,
          data: _data(baris: [_baris('BBCA', jenuh: k)]),
        );
        expect(_diSel('jenuh', teks), findsOneWidget, reason: teks);
        expect(
          _diSel(
            'jenuh',
            k == null ? 'tidak dalam kondisi ini' : '2 hari lalu',
          ),
          findsOneWidget,
          reason: teks,
        );
      }
    });

    testWidgets('Perhatian 0, 1, dan 3 alasan', (tester) async {
      const stoch = AlasanPerhatian(JenisAlasan.stochRsi, 'STOCH RSI >95');
      const ubah = AlasanPerhatian(JenisAlasan.ubahHarian, 'UBAH ▼ ≥4%');
      const big = AlasanPerhatian(JenisAlasan.big, 'BIG ▲');
      for (final (alasan, tag, catatan) in const [
        (<AlasanPerhatian>[], '-', 'tidak ada alasan'),
        ([stoch], 'Stoch RSI >95', null),
        ([stoch, ubah, big], 'Stoch RSI >95', '+2 alasan'),
      ]) {
        await tester.pumpWidget(const SizedBox());
        await _buka(
          tester,
          data: _data(baris: [_baris('BBCA', alasan: alasan)]),
        );
        expect(_diSel('perhatian', tag), findsOneWidget, reason: tag);
        if (catatan != null) {
          expect(_diSel('perhatian', catatan), findsOneWidget);
        }
      }
    });

    testWidgets('belum konsisten tampil di 1440', (tester) async {
      await _buka(
        tester,
        data: _data(
          baris: [
            _baris(
              'BBCA',
              big: const KategoriKelompok(d7: _a, m1: _d, m3: _d),
            ),
          ],
        ),
      );
      expect(_diSel('big', '▲ AKUM 7D | ▼ DIST 1M·3M'), findsOneWidget);
      expect(_diSel('big', 'belum konsisten'), findsOneWidget);
      _tidakTerpotong(tester);
    });
  });

  group('DD36 lebar lain', () {
    final terpanjang = _data(
      baris: [
        _baris(
          'BBCA',
          sinyal: const SinyalSaham(
            label: LabelSinyal.netral,
            skor: 0,
            maks: 8,
          ),
          big: const KategoriKelompok(d7: _a, m1: _d, m3: _a),
          alasan: const [
            AlasanPerhatian(JenisAlasan.stochRsi, 'STOCH RSI >95'),
            AlasanPerhatian(JenisAlasan.big, 'BIG ▲'),
          ],
          jenuh: KondisiJenuh.berbalik,
          tutup: 98750,
          ubah: 24.65,
        ),
      ],
      status: StatusSentuh.kedaluwarsa,
    );

    for (final lebar in [1080.0, 1280.0, 1440.0, 1920.0]) {
      for (final (nama, data) in [
        ('contoh kanvas', null),
        ('terpanjang', terpanjang),
        ('basi', _data(acuan: DateTime.utc(2026, 12, 28))),
      ]) {
        testWidgets('$lebar $nama: tanpa overflow dan tag utuh', (
          tester,
        ) async {
          await _buka(tester, lebar: lebar, data: data);
          expect(tester.takeException(), isNull);
          _tidakTerpotong(tester);
          for (final (id, label) in const [
            ('sinyal', 'Sinyal'),
            ('big', 'Big player'),
            ('ritel', 'Ritel'),
            ('jenuh', 'Jenuh bawah'),
            ('perhatian', 'Perhatian'),
            ('swing', 'Analisa swing'),
          ]) {
            expect(_diSel(id, label), findsOneWidget);
          }
        });
      }
    }

    testWidgets('rentang tidak dipendekkan selama keterangan pilihan masih '
        'ada', (tester) async {
      const pilihan = [
        'belum konsisten',
        'hari ini',
        '2 hari lalu',
        'tidak ada alasan',
        'tidak dalam kondisi ini',
      ];
      var pernahPendek = false;
      for (final lebar in [1440.0, 1360.0, 1280.0, 1180.0, 1080.0]) {
        await tester.pumpWidget(const SizedBox());
        await _buka(tester, lebar: lebar, data: terpanjang);
        final pendek = find
            .descendant(
              of: _sel('big'),
              matching: find.text('▲ AKUM 7D·3M | ▼ DIST 1M'),
            )
            .evaluate()
            .isEmpty;
        final keterangan = [
          for (final t in pilihan)
            ...find
                .descendant(of: find.byType(BarSaham), matching: find.text(t))
                .evaluate(),
        ];
        pernahPendek = pernahPendek || pendek;
        if (pendek) expect(keterangan, isEmpty, reason: '$lebar');
        // DD33: tanggal analisa dan jumlah alasan bagian dari isi.
        expect(_diSel('swing', '23 Nov'), findsOneWidget, reason: '$lebar');
        expect(_diSel('perhatian', '+1 alasan'), findsOneWidget);
      }
      expect(pernahPendek, isTrue);
    });
  });

  group('DD35 menekan sel di Detail', () {
    testWidgets('Big player dan Ritel ke sub tab Broker, menyala', (
      tester,
    ) async {
      final wadah = await _buka(tester);
      for (final id in ['big', 'ritel']) {
        wadah.read(tabDetailProvider.notifier).pilih(TabDetail.fundamental);
        await tester.pumpAndSettle();
        expect(_menyala(tester, 'big'), isFalse);
        await tester.tap(_sel(id));
        await tester.pumpAndSettle();
        expect(wadah.read(tabDetailProvider), TabDetail.broker, reason: id);
        expect(_menyala(tester, 'big'), isTrue, reason: id);
        // Bilah sub tab digulirkan ke layar.
        expect(
          tester.getTopLeft(find.byType(BilahTabDetail)).dy,
          lessThan(200),
        );
      }
    });

    testWidgets('Jenuh bawah dan Analisa swing ke sub tabnya', (tester) async {
      final wadah = await _buka(tester);
      await tester.tap(_sel('jenuh'));
      await tester.pumpAndSettle();
      expect(wadah.read(tabDetailProvider), TabDetail.jenuhBawah);
      expect(_menyala(tester, 'jenuh'), isTrue);
      expect(_menyala(tester, 'big'), isFalse);
      await tester.tap(_sel('swing'));
      await tester.pumpAndSettle();
      expect(wadah.read(tabDetailProvider), TabDetail.analisa);
      expect(_menyala(tester, 'swing'), isTrue);
      expect(_menyala(tester, 'jenuh'), isFalse);
    });

    testWidgets('Sinyal menggulir ke panel Teknikal', (tester) async {
      await _buka(tester);
      await tester.tap(_sel('jenuh'));
      await tester.pumpAndSettle();
      final sebelum = tester.getTopLeft(find.byType(PanelTeknikalDetail)).dy;
      await tester.tap(_sel('sinyal'));
      await tester.pumpAndSettle();
      final sesudah = tester.getTopLeft(find.byType(PanelTeknikalDetail)).dy;
      expect(sesudah, greaterThan(sebelum));
      expect(sesudah, greaterThanOrEqualTo(132));
    });

    testWidgets('di halaman lain semua sel bisa ditekan (D4)', (tester) async {
      await _buka(tester, rute: rutBerita);
      for (final id in _enam) {
        expect(tester.widget(_sel(id)), isA<ZyFocusable>(), reason: id);
        expect(_menyala(tester, id), isFalse, reason: id);
      }
      await _ke(tester, rutSwing);
      expect(_menyala(tester, 'swing'), isTrue);
      expect(_menyala(tester, 'big'), isFalse);
    });
  });

  group('DD40, DD41', () {
    testWidgets(
      'memilih saham tidak mengganti halaman, sub tab, atau rentang',
      (tester) async {
        final wadah = await _buka(tester);
        await tester.tap(_sel('jenuh'));
        await tester.pumpAndSettle();
        // Chip rentang chart yang bukan bawaan.
        String rentangChart() => tester
            .widgetList<ChipChart>(
              find.descendant(
                of: find.byType(PanelChart),
                matching: find.byType(ChipChart),
              ),
            )
            .firstWhere((c) => c.angka && c.nyala)
            .label;
        final chip = find.descendant(
          of: find.byType(PanelChart),
          matching: find.text('30H'),
        );
        expect(rentangChart(), isNot('30H'));
        await tester.ensureVisible(chip);
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(rentangChart(), '30H');
        Finder ma20(String keadaan) => find.byWidgetPredicate(
          (w) => w is ZyFocusable && w.semanticLabel == 'MA 20 $keadaan',
        );
        await tester.tap(ma20('tampil'));
        await tester.pumpAndSettle();
        expect(ma20('tersembunyi'), findsOneWidget);
        await _bukaPemilih(tester);
        await tester.enterText(
          find.descendant(of: _pemilih, matching: find.byType(TextField)),
          'unvr',
        );
        await tester.pumpAndSettle();
        await tester.tap(_barisPemilih('UNVR'));
        await tester.pumpAndSettle();
        expect(_pemilih, findsNothing);
        expect(wadah.read(sahamTerpilihProvider), 'UNVR');
        expect(_kode(tester), 'UNVR');
        expect(find.byType(PanelTeknikalDetail), findsOneWidget);
        expect(wadah.read(tabDetailProvider), TabDetail.jenuhBawah);
        expect(rentangChart(), '30H');
        expect(ma20('tersembunyi'), findsOneWidget);
      },
    );

    testWidgets('IHSG terpilih tanpa saham terakhir: saham pertama daftar', (
      tester,
    ) async {
      final wadah = await _buka(tester, saham: null);
      expect(wadah.read(sahamTerpilihProvider), _universe.first.kode);
      expect(_kode(tester), _universe.first.kode);
    });

    testWidgets('IHSG terpilih dengan saham terakhir: saham itu', (
      tester,
    ) async {
      final wadah = await _buka(tester, rute: rutIhsg, saham: 'UNVR');
      wadah.read(sahamTerpilihProvider.notifier).pilih('^JKSE');
      await tester.pumpAndSettle();
      expect(wadah.read(sahamTerpilihProvider), '^JKSE');
      await _ke(tester, rutBerita);
      expect(wadah.read(sahamTerpilihProvider), 'UNVR');
      expect(_kode(tester), 'UNVR');
    });

    testWidgets('halaman saham tidak pernah menulis IHSG', (tester) async {
      final wadah = await _buka(tester, saham: null);
      for (final r in [rutDetail, rutSwing, rutBerita, rutFundamental]) {
        await _ke(tester, r);
        wadah.read(sahamTerpilihProvider.notifier).pilih('^JKSE');
        await tester.pumpAndSettle();
        for (final induk in [BarSaham, TabHalaman]) {
          final diInduk = find.descendant(
            of: find.byType(induk),
            matching: find.text('IHSG'),
          );
          // Di baris tab hanya tab IHSG sendiri yang bertulisan IHSG.
          expect(
            diInduk,
            induk == BarSaham ? findsNothing : findsOneWidget,
            reason: '$r $induk',
          );
        }
      }
    });

    testWidgets('perintah IHSG dari Detail tetap membuka tab IHSG', (
      tester,
    ) async {
      final wadah = await _buka(tester);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey('kolom-perintah')),
          matching: find.byType(TextField),
        ),
        'IHSG',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(find.byType(BarSaham), findsNothing);
      expect(wadah.read(sahamTerpilihProvider), '^JKSE');
    });
  });

  group('DD37 sampai DD39 pemilih', () {
    testWidgets('338×393, abjad, saham terpilih disorot, tanpa IHSG', (
      tester,
    ) async {
      await _buka(tester, saham: 'ADRO');
      await _bukaPemilih(tester);
      expect(tester.getSize(_sel('pemilih')), const Size(338, 393));
      expect(find.text('Cari kode, mis. ADRO'), findsOneWidget);
      final adro = tester.widget<ZyFocusable>(_barisPemilih('ADRO'));
      expect(adro.selected, isTrue);
      expect(tester.getSize(_barisPemilih('ADRO')).height, 30);
      expect(
        tester.getTopLeft(_barisPemilih('ADRO')).dy,
        lessThan(tester.getTopLeft(_barisPemilih('BBCA')).dy),
      );
      await tester.enterText(
        find.descendant(of: _pemilih, matching: find.byType(TextField)),
        'IHSG',
      );
      await tester.pumpAndSettle();
      expect(find.text(pesanKodeBelumAda), findsOneWidget);
      expect(
        find.descendant(of: _pemilih, matching: find.byType(ZyFocusable)),
        findsNothing,
      );
    });

    testWidgets('huruf menyaring; harga dan perubahan per baris', (
      tester,
    ) async {
      await _buka(tester);
      await _bukaPemilih(tester);
      await tester.enterText(
        find.descendant(of: _pemilih, matching: find.byType(TextField)),
        'bb',
      );
      await tester.pumpAndSettle();
      expect(_barisPemilih('BBCA'), findsOneWidget);
      expect(_barisPemilih('ADRO'), findsNothing);
      for (final t in ['5.950', '▼ −0,42%']) {
        expect(
          find.descendant(of: _barisPemilih('BBCA'), matching: find.text(t)),
          findsOneWidget,
        );
      }
    });

    testWidgets('↑ ↓ Enter memilih', (tester) async {
      final wadah = await _buka(tester, saham: 'ADRO');
      await _bukaPemilih(tester);
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: _pemilih,
                matching: find.byType(EditableText),
              ),
            )
            .focusNode
            .hasFocus,
        isTrue,
      );
      await _tekan(tester, LogicalKeyboardKey.arrowDown);
      await _tekan(tester, LogicalKeyboardKey.arrowDown);
      await _tekan(tester, LogicalKeyboardKey.arrowUp);
      expect(
        tester.widget<ZyFocusable>(_barisPemilih('BBCA')).selected,
        isTrue,
      );
      await _tekan(tester, LogicalKeyboardKey.enter);
      expect(_pemilih, findsNothing);
      expect(wadah.read(sahamTerpilihProvider), 'BBCA');
    });

    testWidgets('↓ jauh: daftar ikut bergulir', (tester) async {
      await _buka(tester, saham: 'ADRO');
      await _bukaPemilih(tester);
      for (var i = 0; i < 20; i++) {
        await _tekan(tester, LogicalKeyboardKey.arrowDown);
      }
      final disorot = tester
          .widgetList<ZyFocusable>(
            find.descendant(of: _pemilih, matching: find.byType(ZyFocusable)),
          )
          .singleWhere((w) => w.selected == true);
      final r = tester.getRect(find.byWidget(disorot));
      expect(r.bottom, lessThanOrEqualTo(tester.getRect(_pemilih).bottom));
    });

    testWidgets('Esc menutup tanpa memilih', (tester) async {
      final wadah = await _buka(tester);
      await _bukaPemilih(tester);
      await _tekan(tester, LogicalKeyboardKey.arrowDown);
      await _tekan(tester, LogicalKeyboardKey.escape);
      expect(_pemilih, findsNothing);
      expect(wadah.read(sahamTerpilihProvider), 'BBCA');
    });

    testWidgets('klik di luar menutup; tombol kode membuka dan menutup', (
      tester,
    ) async {
      await _buka(tester);
      await _bukaPemilih(tester);
      await tester.tapAt(const Offset(900, 500));
      await tester.pumpAndSettle();
      expect(_pemilih, findsNothing);
      await _bukaPemilih(tester);
      expect(_pemilih, findsOneWidget);
      await _bukaPemilih(tester);
      expect(_pemilih, findsNothing);
    });

    testWidgets('154 baris: hanya yang terlihat yang dibangun', (tester) async {
      await _buka(tester);
      await _bukaPemilih(tester);
      expect(_universe.length, 154);
      final dibangun = find
          .descendant(of: _pemilih, matching: find.byType(ZyFocusable))
          .evaluate()
          .length;
      expect(dibangun, lessThan(30));
      expect(tester.takeException(), isNull);
    });
  });

  // Gambar untuk dibandingkan dengan acuan 02 dan 02b. Hanya bila diminta:
  //   ZY_GAMBAR_DESAIN=D3 flutter test test/desain/bar_saham_test.dart
  final tahap = Platform.environment['ZY_GAMBAR_DESAIN'];
  for (final (nama, lebar, bukaPemilih) in const [
    ('02-bar-saham', 1440.0, false),
    ('02b-pemilih-saham', 1440.0, true),
    ('02-bar-saham-1080', 1080.0, false),
  ]) {
    testWidgets('gambar $nama', (tester) async {
      final kunci = GlobalKey();
      await _buka(tester, lebar: lebar, kunciGambar: kunci);
      if (bukaPemilih) await _bukaPemilih(tester);
      await simpanGambar(
        tester,
        kunci,
        'docs/2026-12-28/desain-desktop/hasil/$tahap/$nama.png',
      );
    }, skip: tahap == null);
  }
}
