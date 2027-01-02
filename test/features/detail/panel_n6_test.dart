import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/cakupan_hari.dart';
import 'package:zystock/core/broker/top5_kelompok.dart';
import 'package:zystock/core/config/app_config.dart';
import 'package:zystock/core/format/format_tanggal.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/repositories/broker_lanjutan_repository_live.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/broker/panel_big_ritel.dart';
import 'package:zystock/features/detail/broker/data_broker.dart';
import 'package:zystock/features/detail/broker/info_data_hilang_widget.dart';
import 'package:zystock/features/detail/broker/panel_net_per_hari.dart';
import 'package:zystock/features/detail/broker/rentang_broker.dart';
import 'package:zystock/features/detail/tab_detail.dart';
import 'package:zystock/ui/komponen/zy_status_tag.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/ui/tema/zy_colors.dart';

import '../shell/fake_harga.dart';

class _Terpilih extends SahamTerpilihNotifier {
  @override
  String build() => 'BBCA';
}

Future<void> _buka(
  WidgetTester tester,
  Widget panel, {
  List<Override> tambahan = const [],
  double lebar = 520,
}) async {
  tester.view.physicalSize = const Size(1000, 900);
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
        sahamTerpilihProvider.overrideWith(_Terpilih.new),
        ...tambahan,
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SizedBox(width: lebar, height: 700, child: panel),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Ringkasan broker tiruan: baris (kode, lot) sisi beli dan jual.
List<Override> _ringkasan({
  List<(String, double)> beli = const [],
  List<(String, double)> jual = const [],
  int? terbaca,
  int? total,
}) {
  final tanggal = DateTime.utc(2026, 11, 20);
  List<BrokerRow> baris(List<(String, double)> isi, SisiBroker sisi) => [
    for (final (kode, lot) in isi)
      BrokerRow(kodeBroker: kode, sisi: sisi, tanggal: tanggal, lot: lot),
  ];
  return [
    brokerRingkasanProvider.overrideWith(
      (ref, kode) async => BrokerRingkasan(
        ticker: kode,
        tanggal: tanggal,
        beli: baris(beli, SisiBroker.beli),
        jual: baris(jual, SisiBroker.jual),
        kualitas: KualitasBroker(brokerTerbaca: terbaca, brokerTotal: total),
      ),
    ),
    kelompokBrokerProvider.overrideWith(
      (ref) async => const {
        'AA': KelompokBroker.big,
        'RR': KelompokBroker.ritel,
      },
    ),
  ];
}

/// Teks sel tabel kelompok pada baris [k].
List<String> _selBaris(WidgetTester t, KelompokBroker k) => [
  for (final w in t.widgetList<Text>(
    find.descendant(
      of: find.byKey(ValueKey('baris-${k.name}')),
      matching: find.byType(Text),
    ),
  ))
    w.data!,
];

void main() {
  group('Big player vs ritel (N6)', () {
    testWidgets('Latest: tiga batang, total top 5, tabel tiga kelompok', (
      t,
    ) async {
      await _buka(t, const PanelBigRitel());
      expect(find.byKey(const ValueKey('total-top5')), findsOneWidget);
      for (final k in ['BIG', 'RITEL', 'BELUM']) {
        expect(find.bySemanticsLabel(RegExp('^$k: ')), findsWidgets, reason: k);
      }
      for (final judul in ['Kelompok', 'Arah', 'Broker beli', 'Broker jual']) {
        expect(find.text(judul), findsOneWidget, reason: judul);
      }
      expect(find.textContaining('Kesimpulan'), findsNothing);
    });

    testWidgets('TB7: angka lot tiap kelompok hanya sekali, di batangnya', (
      t,
    ) async {
      await _buka(
        t,
        const PanelBigRitel(),
        tambahan: _ringkasan(beli: [('AA', 9), ('RR', 4)], jual: [('RR', 10)]),
      );
      expect(find.textContaining('+9 '), findsOneWidget);
      expect(find.text('▲ +9 lot'), findsOneWidget);
      expect(find.textContaining('−6'), findsOneWidget);
      expect(find.text('▼ −6 lot'), findsOneWidget);
      expect(_selBaris(t, KelompokBroker.big), ['BIG', '▲ AKUM', 'AA', '-']);
      expect(_selBaris(t, KelompokBroker.ritel), [
        'RITEL',
        '▼ DIST',
        'RR',
        'RR',
      ]);
      // Tidak ada di top 5: "-" di tabel dan di batang, bukan 0.
      expect(_selBaris(t, KelompokBroker.belum), ['BELUM', '-', '-', '-']);
      expect(find.bySemanticsLabel('BELUM: -'), findsOneWidget);
      expect(find.textContaining('0 lot'), findsNothing);
    });

    testWidgets('nol sungguhan ditulis 0, bukan "-"', (t) async {
      await _buka(
        t,
        const PanelBigRitel(),
        tambahan: _ringkasan(beli: [('RR', 5)], jual: [('RR', 5)]),
      );
      expect(find.text('◆ 0 lot'), findsOneWidget);
      expect(_selBaris(t, KelompokBroker.ritel)[1], '◆ 0');
    });

    testWidgets('data sebagian: tag SEBAGIAN dan peringatan; lengkap: SEGAR', (
      t,
    ) async {
      FreshnessStatus tag() =>
          t.widget<ZyStatusTag>(find.byType(ZyStatusTag)).status;
      await _buka(
        t,
        const PanelBigRitel(),
        tambahan: _ringkasan(beli: [('AA', 9)], terbaca: 7, total: 90),
      );
      expect(find.text(peringatanSebagian), findsOneWidget);
      expect(tag(), FreshnessStatus.sebagian);
      await t.pumpWidget(const SizedBox());
      await _buka(
        t,
        const PanelBigRitel(),
        tambahan: _ringkasan(beli: [('AA', 9)], terbaca: 90, total: 90),
      );
      expect(find.text(peringatanSebagian), findsNothing);
      expect(tag(), FreshnessStatus.segar);
    });

    testWidgets('gagal dibaca: tag gagal, tanpa batang dan tabel', (t) async {
      await _buka(
        t,
        const PanelBigRitel(),
        tambahan: [
          brokerRingkasanProvider.overrideWith(
            (ref, kode) async => throw Exception('putus'),
          ),
        ],
      );
      expect(find.text('Data broker gagal dibaca'), findsOneWidget);
      expect(find.byKey(const ValueKey('total-top5')), findsNothing);
      expect(find.text('Broker beli'), findsNothing);
    });

    testWidgets('lebar 392 dan lima broker per sisi: tanpa overflow', (
      t,
    ) async {
      await _buka(
        t,
        const PanelBigRitel(),
        lebar: 392,
        tambahan: _ringkasan(
          beli: [for (var i = 0; i < 5; i++) ('B$i', 1234567)],
          jual: [for (var i = 0; i < 5; i++) ('J$i', 1234567)],
        ),
      );
      expect(t.takeException(), isNull);
    });

    testWidgets('rentang tanpa batch: keadaan kosong, tidak ada bar', (
      t,
    ) async {
      await _buka(t, const PanelBigRitel());
      await t.tap(find.text('7D'));
      await t.pumpAndSettle();
      expect(find.text('7D · -'), findsOneWidget);
      expect(find.textContaining('Belum ada tangkapan 7D'), findsOneWidget);
      expect(find.byKey(const ValueKey('total-top5')), findsNothing);
    });

    testWidgets('7D, 1M, 3M membaca batch rentangnya', (t) async {
      final diminta = <String>[];
      await _buka(
        t,
        const PanelBigRitel(),
        tambahan: [
          brokerRingkasanRentangProvider.overrideWith((ref, k) {
            diminta.add('${k.rentang}/${k.investor}');
            return BrokerRingkasan(
              ticker: k.kode,
              tanggal: DateTime.utc(2026, 11, 20),
              tanggalMulai: DateTime.utc(2026, 11, 14),
              beli: [
                BrokerRow(
                  kodeBroker: 'AA',
                  sisi: SisiBroker.beli,
                  tanggal: DateTime.utc(2026, 11, 20),
                  lot: 5,
                ),
              ],
              jual: const [],
            );
          }),
        ],
      );
      for (final r in ['7D', '1M', '3M']) {
        await t.tap(find.text(r));
        await t.pumpAndSettle();
        expect(find.byKey(const ValueKey('total-top5')), findsOneWidget);
        expect(find.textContaining('$r · 14'), findsOneWidget);
        expect(_selBaris(t, KelompokBroker.belum)[2], 'AA');
      }
      expect(diminta, ['7D/all', '1M/all', '3M/all']);
    });

    test('lebar bar harian mengikuti kolom, dibatasi', () {
      expect(lebarBarNet(600, 15), 28);
      expect(lebarBarNet(438, 4), 72);
      expect(lebarBarNet(240, 15), closeTo(11.2, 1e-9));
      expect(lebarBarNet(60, 30), 3);
    });

    test('TB1: Big player 500, menyempit hanya bila Broker flow sudah 600', () {
      // Area pada jendela 1080 (shell terkecil), 1280, dan 1920.
      expect(lebarBigRitelTabBroker(1060), 454);
      expect(lebarBigRitelTabBroker(1260), 500);
      expect(lebarBigRitelTabBroker(1908), 500);
    });

    test('teks net: simbol arah dan tanda, nol sungguhan "0"', () {
      expect(teksNetLot(1234), '▲ +1.234 lot');
      expect(teksNetLot(-50), '▼ −50 lot');
      expect(teksNetLot(0), '◆ 0 lot');
    });

    test('kesimpulan dari net top 5: AKUM, DIST, nol, tidak ada', () {
      final h = hitungTop5(
        beli: [(kode: 'AA', lot: 9), (kode: 'RR', lot: 4)],
        jual: [(kode: 'RR', lot: 10)],
        grup: {'AA': KelompokBroker.big, 'RR': KelompokBroker.ritel},
      );
      expect(kesimpulanKelompok(h, KelompokBroker.big), '▲ AKUM · +9 lot');
      expect(kesimpulanKelompok(h, KelompokBroker.ritel), '▼ DIST · −6 lot');
      expect(kesimpulanKelompok(null, KelompokBroker.big), '-');
      final nol = hitungTop5(
        beli: [(kode: 'AA', lot: 5)],
        jual: [(kode: 'AA', lot: 5)],
        grup: {'AA': KelompokBroker.big},
      );
      expect(kesimpulanKelompok(nol, KelompokBroker.big), '◆ 0 lot');
      expect(kesimpulanKelompok(nol, KelompokBroker.ritel), '-');
    });

    test('rentang bersama tetap Latest sebagai awal', () {
      expect(RentangBroker.values.first, RentangBroker.latest);
    });
  });

  group('Info data hilang (N5)', () {
    testWidgets('sample: strip dan teks singkat', (t) async {
      await _buka(t, const InfoDataHilang(kode: 'BBCA'));
      expect(find.byKey(const ValueKey('teks-data-hilang')), findsOneWidget);
      final teks = t.widget<Text>(
        find.byKey(const ValueKey('teks-data-hilang')),
      );
      expect(teks.data, startsWith('Bolong:'));
      expect(find.text('○'), findsWidgets);
    });
  });

  group('Net per hari (N6)', () {
    testWidgets('hari janggal: ✕ terpisah dari ○, tidak dihitung terisi', (
      t,
    ) async {
      await _buka(
        t,
        const PanelNetPerHari(),
        tambahan: [
          netHarianProvider('BBCA').overrideWith(
            (ref) async => [
              NetHarianBroker(
                tanggal: DateTime.utc(2026, 11, 16),
                netSemuaLot: 50,
              ),
              NetHarianBroker(
                tanggal: DateTime.utc(2026, 11, 17),
                janggal: true,
                lengkap: false,
              ),
            ],
          ),
        ],
      );
      // Satu ✕ di grafik net semua; asing tidak punya data, jadi tidak ada.
      expect(find.byKey(const ValueKey('hari-janggal')), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp(r'^17/11: janggal, tidak dihitung')),
        findsOneWidget,
      );
      // 15 hari, hanya satu yang terisi (yang janggal tidak dihitung).
      expect(
        (t.widget<Text>(find.byKey(const ValueKey('cakupan-net')))).data,
        contains('1 dari'),
      );
    });

    testWidgets('sample: grafik net semua dan asing, cakupan', (t) async {
      await _buka(t, const PanelNetPerHari());
      expect(find.text('Net semua broker'), findsOneWidget);
      // Contoh punya net asing, jadi grafiknya tampil (bukan "-").
      expect(find.text('Net broker asing'), findsOneWidget);
      expect(find.byKey(const ValueKey('net-asing-kosong')), findsNothing);
      expect(find.byKey(const ValueKey('cakupan-net')), findsOneWidget);
      // 10 hari contoh dari 15: hari sebelum data dimulai tidak digambar.
      expect(find.text('○'), findsNothing);
      expect(
        t.widget<Text>(find.byKey(const ValueKey('cakupan-net'))).data,
        contains('10 dari 15 hari bursa terisi · tampil mulai '),
      );
    });

    testWidgets('perlu cek: batang terisi bertanda "!"; bolong tetap ○', (
      t,
    ) async {
      NetHarianBroker hari(int tgl, double net) => NetHarianBroker(
        tanggal: DateTime.utc(2026, 11, tgl),
        netSemuaLot: net,
        lengkap: false,
      );
      await _buka(
        t,
        const PanelNetPerHari(),
        tambahan: [
          netHarianProvider('BBCA')
              .overrideWith((ref) async => [hari(13, 40), hari(17, -20)]),
        ],
      );
      expect(find.byKey(const ValueKey('hari-perlu-cek')), findsNWidgets(2));
      // 16 Nov bolong di antara dua hari berdata.
      expect(find.text('○'), findsOneWidget);
      final isi = t.widgetList<Container>(
        find.descendant(
          of: find.bySemanticsLabel(RegExp(r'^13/11: naik .*perlu cek')),
          matching: find.byType(Container),
        ),
      );
      expect(isi.where((c) => c.color == ZyColors.up), hasLength(1));
    });

    testWidgets('net BIG dan RITEL per hari (usulan) tampil dengan catatan', (
      t,
    ) async {
      await _buka(t, const PanelNetPerHari());
      expect(find.text('Net big player'), findsOneWidget);
      expect(find.text('Net ritel'), findsOneWidget);
      expect(find.text('% dari transaksi · USULAN'), findsNWidgets(2));
      expect(find.byKey(const ValueKey('net-big-pct')), findsOneWidget);
      expect(find.byKey(const ValueKey('net-ritel-pct')), findsOneWidget);
      // Keterangan panjang dihapus (Ikhsan 23 Nov): judul memuat USULAN.
      expect(find.byKey(const ValueKey('net-kelompok-catatan')), findsNothing);
    });

    testWidgets('30H memperbanyak sel', (t) async {
      await _buka(t, const PanelNetPerHari());
      final sebelum = find.textContaining('hari bursa terisi');
      expect(sebelum, findsOneWidget);
      await t.tap(find.text('30H'));
      await t.pumpAndSettle();
      expect(
        (t.widget<Text>(find.byKey(const ValueKey('cakupan-net')))).data,
        startsWith('30H · '),
      );
    });

    group('2x2 (B2)', () {
      NetHarianBroker hari(
        int tgl, {
        double? semua,
        double? asing,
        double? big,
        double? ritel,
        bool janggal = false,
      }) => NetHarianBroker(
        tanggal: DateTime.utc(2026, 11, tgl),
        netSemuaLot: semua,
        netAsingLot: asing,
        netBigPct: big,
        netRitelPct: ritel,
        janggal: janggal,
      );

      final biasa = [
        hari(10, semua: 100, asing: 9000, big: 12, ritel: -3),
        hari(13, semua: 0, asing: 0, big: 0, ritel: 0),
        hari(17, semua: -50, asing: -200, big: -4, ritel: 2),
      ];

      Future<void> buka(
        WidgetTester t, [
        List<NetHarianBroker>? data,
        double lebar = 1000,
      ]) => _buka(
        t,
        const PanelNetPerHari(),
        lebar: lebar,
        tambahan: [
          netHarianProvider.overrideWith((ref, kode) async => data ?? biasa),
        ],
      );

      String teks(WidgetTester t, String kunci) =>
          t.widget<Text>(find.byKey(ValueKey(kunci))).data!;

      String tgl(int d) => formatTanggalHari(DateTime.utc(2026, 11, d));

      /// Pusat kolom hari [d] pada grafik pertama (net semua).
      Offset kolom(WidgetTester t, int d) =>
          t.getCenter(find.bySemanticsLabel(RegExp('^$d/11: ')).first);

      Future<TestGesture> tetikus(WidgetTester t) async {
        final g = await t.createGesture(kind: PointerDeviceKind.mouse);
        await g.addPointer(location: const Offset(990, 890));
        addTearDown(g.removePointer);
        return g;
      }

      testWidgets('TB2: empat grafik 2x2, sekitar 160 px', (t) async {
        await buka(t);
        Rect r(String id) => t.getRect(find.byKey(ValueKey('grafik-net-$id')));
        expect(r('asing').top, r('semua').top);
        expect(r('asing').left, greaterThan(r('semua').right));
        expect(r('big').top, greaterThan(r('semua').bottom));
        expect(r('big').left, r('semua').left);
        expect(r('ritel').top, r('big').top);
        expect(r('ritel').left, r('asing').left);
        expect(r('semua').height, inInclusiveRange(190, 215));
      });

      testWidgets('TB3: skala sama per baris dan terbaca di sumbu', (t) async {
        await buka(t);
        expect(teks(t, 'sumbu-atas-semua'), '+10 rb');
        expect(teks(t, 'sumbu-atas-asing'), '+10 rb');
        expect(teks(t, 'sumbu-bawah-semua'), '−10 rb');
        expect(teks(t, 'sumbu-atas-big'), '+20%');
        expect(teks(t, 'sumbu-atas-ritel'), '+20%');
        // 100 lot kecil sekali di skala 10 rb; 9.000 lot hampir penuh.
        double tinggi(int kolomKe) => t
            .getSize(
              find.descendant(
                of: find.bySemanticsLabel(RegExp('^10/11: ')).at(kolomKe),
                matching: find.byKey(const ValueKey('batang-net')),
              ),
            )
            .height;
        expect(tinggi(0), 2);
        expect(tinggi(1), greaterThan(60));
      });

      testWidgets('TB4: kursor menyorot hari yang sama di empat grafik', (
        t,
      ) async {
        await buka(t);
        // Bawaan: hari terakhir.
        expect(teks(t, 'tanggal-sorot'), tgl(17));
        expect(teks(t, 'nilai-net-semua'), '▼ −50 lot');
        final g = await tetikus(t);
        await g.moveTo(kolom(t, 10));
        await t.pump();
        expect(teks(t, 'tanggal-sorot'), tgl(10));
        expect(find.byKey(const ValueKey('sorot')), findsNWidgets(4));
        expect(teks(t, 'nilai-net-semua'), '▲ +100 lot');
        expect(teks(t, 'nilai-net-asing'), '▲ +9.000 lot');
        expect(teks(t, 'nilai-net-big'), '▲ +12,0%');
        expect(teks(t, 'nilai-net-ritel'), '▼ −3,0%');
        // Keluar panel: kembali ke hari terakhir.
        await g.moveTo(const Offset(500, 880));
        await t.pump();
        expect(teks(t, 'tanggal-sorot'), tgl(17));
      });

      testWidgets('TB4: ganti rentang dan saham kembali ke hari terakhir', (
        t,
      ) async {
        await buka(t);
        await t.tapAt(kolom(t, 13));
        await t.pump();
        expect(teks(t, 'tanggal-sorot'), tgl(13));
        await t.tap(find.text('30H'));
        await t.pumpAndSettle();
        expect(teks(t, 'tanggal-sorot'), tgl(17));
        await t.tapAt(kolom(t, 13));
        await t.pump();
        ProviderScope.containerOf(t.element(find.byType(PanelNetPerHari)))
            .read(sahamTerpilihProvider.notifier)
            .pilih('BBRI');
        await t.pumpAndSettle();
        expect(teks(t, 'tanggal-sorot'), tgl(17));
      });

      testWidgets('TB4: panah kiri dan kanan saat panel berfokus', (t) async {
        await buka(t);
        await t.tapAt(kolom(t, 13));
        await t.pump();
        await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await t.pump();
        expect(teks(t, 'tanggal-sorot'), tgl(12));
        await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
        await t.pump();
        expect(teks(t, 'tanggal-sorot'), tgl(13));
      });

      testWidgets('TB5: bolong dan janggal "-", nol sungguhan "0"', (t) async {
        await buka(t, [
          hari(13, semua: 0),
          hari(16, semua: 7, janggal: true),
          hari(17, semua: 5),
        ]);
        await t.tapAt(kolom(t, 13));
        await t.pump();
        expect(teks(t, 'nilai-net-semua'), '◆ 0 lot');
        await t.tapAt(kolom(t, 16));
        await t.pump();
        expect(teks(t, 'nilai-net-semua'), '-');
        expect(teks(t, 'tanda-net-semua'), '✕ janggal');
        await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
        await t.pump();
        expect(teks(t, 'tanggal-sorot'), tgl(13));
      });

      testWidgets('TB5: hari bolong ditulis "-"', (t) async {
        await buka(t, [hari(13, semua: 4), hari(17, semua: 5)]);
        await t.tapAt(kolom(t, 16));
        await t.pump();
        expect(teks(t, 'nilai-net-semua'), '-');
        expect(teks(t, 'tanda-net-semua'), '○ bolong');
      });

      testWidgets('TB6: net asing kosong tidak menggeser grafik lain', (
        t,
      ) async {
        await buka(t, [hari(17, semua: 5, big: 1, ritel: -1)]);
        expect(find.byKey(const ValueKey('net-asing-kosong')), findsOneWidget);
        expect(teks(t, 'nilai-net-asing'), '-');
        Size uk(String id) => t.getSize(find.byKey(ValueKey('grafik-net-$id')));
        expect(uk('asing'), uk('semua'));
        expect(find.byKey(const ValueKey('sumbu-atas-asing')), findsNothing);
        // Skala baris memakai grafik yang ada.
        expect(teks(t, 'sumbu-atas-semua'), '+5');
      });

      testWidgets('data baru dua hari: dua kolom per grafik, tanpa overflow', (
        t,
      ) async {
        await buka(t, [
          hari(16, semua: 1, asing: 1, big: 1, ritel: 1),
          hari(17, semua: 2, asing: 2, big: 2, ritel: 2),
        ], 520);
        expect(find.bySemanticsLabel(RegExp(r'^\d+/11: ')), findsNWidgets(8));
        expect(t.takeException(), isNull);
      });
    });

    test('selTampil: membuang kolom sebelum data dimulai', () {
      final sel = susunSelNet(
        [NetHarianBroker(tanggal: DateTime.utc(2026, 11, 19), netSemuaLot: 1)],
        DateTime.utc(2026, 11, 20),
        4,
      );
      expect(selTampil(sel).map((s) => s.tanggal.day), [19, 20]);
      final kosong = susunSelNet(const [], DateTime.utc(2026, 11, 20), 4);
      expect(selTampil(kosong), hasLength(4));
    });

    test('susunSelNet: hari tanpa data tetap ada sebagai sel kosong', () {
      final data = [
        NetHarianBroker(tanggal: DateTime.utc(2026, 11, 20), netSemuaLot: 10),
      ];
      final sel = susunSelNet(data, DateTime.utc(2026, 11, 20), 3);
      expect(sel, hasLength(3));
      expect(sel.last.data?.netSemuaLot, 10);
      expect(sel.first.data, isNull);
    });

    test('status dari cakupan', () {
      expect(
        statusNetPerHari(const CakupanHari(terisi: 0, total: 5)),
        FreshnessStatus.kosong,
      );
      expect(
        statusNetPerHari(const CakupanHari(terisi: 2, total: 5)),
        FreshnessStatus.sebagian,
      );
      expect(
        statusNetPerHari(const CakupanHari(terisi: 5, total: 5)),
        FreshnessStatus.segar,
      );
    });
  });

  group('BrokerLanjutanRepositoryLive.susun', () {
    test('kelompok: hanya big_player dan ritel', () {
      final p = BrokerLanjutanRepositoryLive.susunKelompok([
        {'broker_code': 'AK', 'grp': 'big_player'},
        {'broker_code': 'YP', 'grp': 'ritel'},
        {'broker_code': 'ZZ', 'grp': 'lain'},
        {'broker_code': null, 'grp': 'ritel'},
      ]);
      expect(p, {'AK': KelompokBroker.big, 'YP': KelompokBroker.ritel});
    });

    test('net harian: beli dikurangi jual, satu batch per hari, janggal '
        'ditandai tanpa net, perlu_cek tidak lengkap', () {
      final batch = [
        {'id': 'b2', 'range_end': '2026-11-20', 'quality': 'perlu_cek'},
        {
          'id': 'b1',
          'range_end': '2026-11-20',
          'quality': 'ok',
        }, // duplikat hari
        {'id': 'b3', 'range_end': '2026-11-19', 'quality': 'janggal'},
        {'id': 'b4', 'range_end': '2026-11-18', 'quality': 'ok'},
      ];
      final baris = [
        {'batch_id': 'b2', 'side': 'buy', 'lot': 100, 'broker_code': 'A'},
        {'batch_id': 'b2', 'side': 'sell', 'lot': 30, 'broker_code': 'B'},
        {'batch_id': 'b1', 'side': 'buy', 'lot': 999, 'broker_code': 'A'},
        {'batch_id': 'b3', 'side': 'buy', 'lot': 5, 'broker_code': 'A'},
        {'batch_id': 'b4', 'side': 'buy', 'lot': 10, 'broker_code': 'A'},
        {'batch_id': 'b4', 'side': 'sell', 'lot': 40, 'broker_code': 'B'},
      ];
      final p = BrokerLanjutanRepositoryLive.susunPerHari(batch, baris);
      expect(p.keys.toList()..sort(), [
        DateTime.utc(2026, 11, 18),
        DateTime.utc(2026, 11, 19),
        DateTime.utc(2026, 11, 20),
      ]);
      // Hari janggal ada, tanpa net (tidak dihitung, bukan 0), bertanda janggal.
      expect(p[DateTime.utc(2026, 11, 19)]!.net, isNull);
      expect(p[DateTime.utc(2026, 11, 19)]!.janggal, isTrue);
      expect(p[DateTime.utc(2026, 11, 18)]!.janggal, isFalse);
      expect(p[DateTime.utc(2026, 11, 18)]!.net, -30);
      expect(p[DateTime.utc(2026, 11, 18)]!.lengkap, isTrue);
      expect(p[DateTime.utc(2026, 11, 20)]!.net, 70);
      expect(p[DateTime.utc(2026, 11, 20)]!.lengkap, isFalse);
    });

    test('gabung: net asing dari batch Foreign, null bila tidak ada', () {
      final semua = {
        DateTime.utc(2026, 11, 19): (net: 5.0, lengkap: true, janggal: false),
        DateTime.utc(2026, 11, 20): (net: 9.0, lengkap: true, janggal: false),
      };
      final asing = {
        DateTime.utc(2026, 11, 20): (net: -3.0, lengkap: true, janggal: false),
      };
      final seri = BrokerLanjutanRepositoryLive.gabung(semua, asing);
      expect(seri[0].netAsingLot, isNull);
      expect(seri[1].netAsingLot, -3);
      // Hari yang hanya punya batch Foreign tidak muncul.
      expect(BrokerLanjutanRepositoryLive.gabung(const {}, asing), isEmpty);
    });

    test(
      'gabung: hari janggal ikut dengan penanda, net asing janggal terpisah',
      () {
        final semua = {
          DateTime.utc(2026, 11, 19): (
            net: null,
            lengkap: false,
            janggal: true,
          ),
          DateTime.utc(2026, 11, 20): (net: 9.0, lengkap: true, janggal: false),
        };
        final asing = {
          DateTime.utc(2026, 11, 20): (
            net: null,
            lengkap: false,
            janggal: true,
          ),
        };
        final seri = BrokerLanjutanRepositoryLive.gabung(semua, asing);
        expect(seri[0].janggal, isTrue);
        expect(seri[0].netSemuaLot, isNull);
        expect(seri[0].asingJanggal, isFalse);
        expect(seri[1].janggal, isFalse);
        expect(seri[1].netAsingLot, isNull);
        expect(seri[1].asingJanggal, isTrue);
      },
    );

    test('info data hilang: cakupan dan streak', () {
      final info = BrokerLanjutanRepositoryLive.susunInfo(
        [
          {'trade_date': '2026-11-20', 'ada': true, 'quality': 'ok'},
          {'trade_date': '2026-11-19', 'ada': false, 'quality': null},
          {'trade_date': '2026-11-18', 'ada': true, 'quality': 'perlu_cek'},
        ],
        [
          {
            'bolong_terakhir': '2026-11-19',
            'hari_berturut': 1,
            'data_terakhir': '2026-11-20',
            'jumlah_perlu_cek': 1,
          },
        ],
      );
      expect(info.hari.first.tanggal, DateTime.utc(2026, 11, 18));
      expect(info.hari.last.ada, isTrue);
      expect(info.streak?.hariBerturut, 1);
      expect(info.streak?.bolongTerakhir, DateTime.utc(2026, 11, 19));
      expect(
        BrokerLanjutanRepositoryLive.susunInfo(const [], const []).streak,
        isNull,
      );
    });

    test('batch tanpa baris atau lot kosong: tidak ada hari itu (bukan 0)', () {
      final net = BrokerLanjutanRepositoryLive.susunPerHari(
        [
          {'id': 'x', 'range_end': '2026-11-20', 'quality': 'ok'},
          {'id': 'y', 'range_end': '2026-11-19', 'quality': 'ok'},
        ],
        [
          {'batch_id': 'y', 'side': 'buy', 'lot': null, 'broker_code': 'A'},
        ],
      );
      expect(net, isEmpty);
    });
  });
}
