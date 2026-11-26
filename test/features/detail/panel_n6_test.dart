import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/broker/cakupan_hari.dart';
import 'package:zystock/core/broker/top5_kelompok.dart';
import 'package:zystock/core/config/app_config.dart';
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
import 'package:zystock/features/shell/saham_terpilih.dart';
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
        home: Scaffold(body: SizedBox(width: 520, height: 700, child: panel)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('Big player vs ritel (N6)', () {
    testWidgets('Latest: tiga batang, total top 5, tiga baris info', (t) async {
      await _buka(t, const PanelBigRitel());
      expect(find.byKey(const ValueKey('total-top5')), findsOneWidget);
      for (final k in ['BIG', 'RITEL', 'BELUM']) {
        expect(find.bySemanticsLabel(RegExp('^$k: ')), findsWidgets, reason: k);
      }
      expect(find.textContaining('Beli:'), findsWidgets);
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
        expect(
          find.text('Kesimpulan dari net top 5 broker · $r'),
          findsOneWidget,
        );
      }
      expect(diminta, ['7D/all', '1M/all', '3M/all']);
    });

    test('lebar bar harian mengikuti kolom, dibatasi', () {
      expect(lebarBarNet(600, 15), 28);
      expect(lebarBarNet(438, 4), 72);
      expect(lebarBarNet(240, 15), closeTo(11.2, 1e-9));
      expect(lebarBarNet(60, 30), 3);
    });

    test('lebar tab Broker: net dibatasi, sisanya ke flow dan big', () {
      // Area pada jendela 1280, 1440, dan 1920.
      for (final (total, big, net, flow) in [
        (1268.0, 392.0, 264.0, 600.0),
        (1428.0, 392.0, 424.0, 600.0),
        (1908.0, 614.0, 460.0, 822.0),
      ]) {
        final l = lebarTabBroker(total);
        expect(l.bigRitel, closeTo(big, 1e-6), reason: '$total big');
        expect(l.net, closeTo(net, 1e-6), reason: '$total net');
        expect(l.flow, closeTo(flow, 1e-6), reason: '$total flow');
      }
    });

    test('teks net: simbol arah dan tanda, nol sungguhan "0"', () {
      expect(teksNetLot(1234), '▲ +1.234 lot');
      expect(teksNetLot(-50), '▼ −50 lot');
      expect(teksNetLot(0), '◆ 0 lot');
    });

    test('keterangan: kelompok tanpa broker di top 5', () {
      final h = hitungTop5(
        beli: [(kode: 'AA', lot: 5)],
        jual: const [],
        grup: {'AA': KelompokBroker.big},
      );
      expect(
        keteranganKelompok(h, KelompokBroker.ritel),
        'tidak ada broker kelompok ini di top 5',
      );
      expect(
        keteranganKelompok(h, KelompokBroker.big),
        contains('Beli: AA | Jual: -'),
      );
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
      expect(find.text('NET SEMUA BROKER (LOT)'), findsOneWidget);
      // Contoh punya net asing, jadi grafiknya tampil (bukan "-").
      expect(find.text('NET ASING (LOT)'), findsOneWidget);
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
      expect(find.text('NET BIG (% DARI TRANSAKSI) · USULAN'), findsOneWidget);
      expect(
        find.text('NET RITEL (% DARI TRANSAKSI) · USULAN'),
        findsOneWidget,
      );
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
