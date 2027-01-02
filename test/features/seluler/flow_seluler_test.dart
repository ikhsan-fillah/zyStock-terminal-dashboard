import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/broker/flow/daftar_popup.dart';
import 'package:zystock/core/broker/flow/pilihan_flow.dart';
import 'package:zystock/core/broker/flow/seri_flow.dart';
import 'package:zystock/core/broker/top5_kelompok.dart' show KelompokBroker;
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/broker_master_repository_live.dart';
import 'package:zystock/features/detail/broker/data_broker.dart';
import 'package:zystock/features/detail/broker_flow/chart_broker_flow.dart';
import 'package:zystock/features/detail/broker_flow/data_broker_flow.dart';
import 'package:zystock/features/seluler/data_flow_hp.dart';
import 'package:zystock/features/seluler/grafik_flow_hp.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/lembar_broker_hp.dart';
import 'package:zystock/features/seluler/panel_flow_hp.dart';
import 'package:zystock/features/utama/data_utama.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';
import 'package:zystock/features/seluler/lembar_seluler.dart';

import 'pasang_seluler.dart';

DateTime _hari(int tgl) => DateTime.utc(2026, 11, tgl);

const _grup = {'AA': KelompokBroker.big, 'RR': KelompokBroker.ritel};

HariFlow _h(int tgl, Map<String, double> net, {bool lengkap = true}) =>
    HariFlow(tanggal: _hari(tgl), lengkap: lengkap, net: net);

SeriBrokerFlow _seri(List<HariFlow> hari) =>
    SeriBrokerFlow(hari: hari, grup: _grup);

final _penuh = _seri([
  _h(16, {'AA': 100, 'RR': -60, 'CC': -40}),
  _h(17, {'AA': 50, 'RR': -50, 'CC': 0}),
]);

/// Mengganti sumber data panel: net broker, harga (tanpa tanggal tambahan), dan
/// kelompok. Penyusunan seri dan statusnya tetap kode asli.
List<Override> _isi(SeriBrokerFlow? seri) => [
  seriFlowProvider.overrideWith((ref, kode) async => seri?.hari),
  barUtamaProvider.overrideWith((ref, kode) async => const <PriceBar>[]),
  kelompokBrokerProvider.overrideWith((ref) async => _grup),
];

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LayarDetailSeluler)));

Future<void> _detail(
  WidgetTester tester, {
  List<Override> overrides = const [],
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
  _wadah(tester).read(sahamTerpilihProvider.notifier).pilih('BBCA');
  await tester.pumpAndSettle();
}

Finder _diFlow(Finder f) =>
    find.descendant(of: find.byType(BrokerFlowHp), matching: f);

Finder _chip(String nama) => find.bySemanticsLabel('Hapus $nama dari grafik');

Future<void> _bukaLembar(WidgetTester tester) async {
  final tombol = find.byTooltip('Tambah broker');
  await tester.ensureVisible(tombol);
  await tester.pumpAndSettle();
  await tester.tap(tombol);
  await tester.pumpAndSettle();
}

void main() {
  group('angka', () {
    test('kumulatif akhir tiap garis mengikuti core/broker/flow', () {
      final pilihan = PilihanFlow.bawaan(_penuh);
      expect(
        [for (final v in nilaiAkhirFlow(_penuh, pilihan)) v.garis.nama],
        [for (final g in pilihan.garis) g.nama],
      );
      expect(
        {
          for (final v in nilaiAkhirFlow(_penuh, pilihan))
            v.garis.nama: v.nilai,
        },
        {'Big': 150.0, 'Ritel': -110.0, 'AA': 150.0, 'RR': -110.0, 'CC': -40.0},
      );
    });

    test('tanpa data "-", nol sungguhan "0 lot"', () {
      final seri = _seri([
        _h(16, {'AA': 10}, lengkap: false),
        _h(17, {'AA': -10}, lengkap: false),
      ]);
      var p = const PilihanFlow();
      for (final k in ['B:AA', 'B:ZZ', 'G:rit']) {
        p = p.alih(k).pilihan;
      }
      expect(
        [for (final v in nilaiAkhirFlow(seri, p)) teksKumulatifHp(v.nilai)],
        ['0 lot', '-', '-'],
      );
      expect(teksKumulatifHp(1234), '+1.234 lot');
      expect(teksKumulatifHp(-850), '−850 lot');
    });

    test('nama sekuritas: baris tanpa kode atau nama dilewati', () {
      expect(
        BrokerMasterRepositoryLive.susun([
          {'broker_code': 'AA', 'nama_sekuritas': ' Satu '},
          {'broker_code': 'BB', 'nama_sekuritas': ''},
          {'broker_code': null, 'nama_sekuritas': 'Dua'},
        ]),
        {'AA': 'Satu'},
      );
    });

    test('cari mencocokkan nama sekuritas', () {
      final d = daftarPopup(
        _penuh,
        cari: 'mandala',
        nama: const {'CC': 'Mandala Sekuritas'},
      );
      expect([for (final b in d.distribusi) b.label], ['CC']);
      expect(d.akumulasi, isEmpty);
      expect(d.kelompok, isEmpty);
    });
  });

  testWidgets('angka sama dengan panel desktop untuk data yang sama', (
    tester,
  ) async {
    await _detail(tester);
    final wadah = _wadah(tester);
    final seri = susunSeriFlow(
      tanggalHarga: wadah
          .read(barUtamaProvider('BBCA'))
          .value!
          .map((b) => b.tradeDate),
      data: wadah.read(seriFlowProvider('BBCA')).value!,
      grup: wadah.read(kelompokBrokerProvider).value!,
      jumlah: hariFlowTermuat,
    );
    final pilihan = PilihanFlow.bawaan(seri);
    // Scene yang digambar desktop (mulai dari hari berdata pertama).
    final desktop = SceneFlow.susun(
      seri: seri.mulaiBerdata(),
      pilihan: pilihan,
      bar: wadah.read(barUtamaProvider('BBCA')).value!,
      tampilHarga: true,
    );
    expect(pilihan.garis, isNotEmpty);
    for (final g in desktop.garis) {
      final akhir = g.kumulatif.lastWhere((v) => v != null);
      expect(
        _diFlow(
          find.bySemanticsLabel(
            RegExp(
              '^${g.nama} (naik|turun|netral) '
              '${RegExp.escape(teksKumulatifHp(akhir))}\$',
            ),
          ),
        ),
        findsOneWidget,
        reason: g.nama,
      );
      expect(_chip(g.nama), findsOneWidget);
    }
  });

  final kasus = <FreshnessStatus, SeriBrokerFlow?>{
    FreshnessStatus.segar: _penuh,
    FreshnessStatus.sebagian: _seri([
      _h(16, {'AA': 5}, lengkap: false),
      _h(17, {'AA': 5, 'RR': -5}),
    ]),
    FreshnessStatus.basi: _seri([
      _h(16, {'AA': 5, 'RR': -5}),
      _h(17, const {}, lengkap: false),
    ]),
    FreshnessStatus.kosong: null,
  };
  for (final MapEntry(key: status, value: seri) in kasus.entries) {
    testWidgets('status ${status.name}', (tester) async {
      await _detail(tester, overrides: _isi(seri));
      expect(
        _diFlow(
          find.byWidgetPredicate((w) => w is TagStatus && w.status == status),
        ),
        findsOneWidget,
      );
      expect(
        _diFlow(find.byType(GrafikFlowHp)),
        seri == null ? findsNothing : findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('status dimatikan', (tester) async {
    await _detail(
      tester,
      overrides: [brokerFlowAktifProvider.overrideWithValue(false)],
    );
    expect(
      _diFlow(
        find.byWidgetPredicate(
          (w) => w is TagStatus && w.status == FreshnessStatus.dimatikan,
        ),
      ),
      findsOneWidget,
    );
    expect(_diFlow(find.byType(GrafikFlowHp)), findsNothing);
  });

  testWidgets('chip x menghapus garis; ganti rentang kembali ke bawaan', (
    tester,
  ) async {
    await _detail(tester, overrides: _isi(_penuh));
    expect(_chip('Big'), findsOneWidget);
    await tester.tap(_chip('Big'));
    await tester.pumpAndSettle();
    expect(_chip('Big'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Broker flow 7 hari'));
    await tester.pumpAndSettle();
    expect(_chip('Big'), findsOneWidget);
  });

  testWidgets('maksimal 8 garis', (tester) async {
    final seri = _seri([
      _h(17, {for (var i = 0; i < 12; i++) 'B$i': (100 - i * 15).toDouble()}),
    ]);
    await _detail(tester, overrides: _isi(seri));
    await _bukaLembar(tester);
    final awal = PilihanFlow.bawaan(seri).garis.length;
    expect(find.text('$awal dari 8 garis terpakai'), findsOneWidget);

    // Tambah sampai penuh, lalu satu lagi.
    var ditambah = 0;
    for (var i = 0; i < 12 && ditambah <= maksGaris - awal; i++) {
      final baris = find.bySemanticsLabel(RegExp('^B$i, '));
      if (baris.evaluate().isEmpty) continue;
      final terpilih = PilihanFlow.bawaan(seri).memuat('B:B$i');
      if (terpilih) continue;
      await tester.ensureVisible(baris);
      await tester.pumpAndSettle();
      await tester.tap(baris);
      await tester.pumpAndSettle();
      ditambah++;
    }
    expect(ditambah, maksGaris - awal + 1);
    expect(find.text('8 dari 8 garis terpakai'), findsOneWidget);
    expect(find.text(pesanGarisPenuh), findsOneWidget);

    await tester.tap(find.textContaining('Terapkan '));
    await tester.pumpAndSettle();
    expect(find.byType(LembarBroker), findsNothing);
    expect(
      _diFlow(find.bySemanticsLabel(RegExp('^Hapus .* dari grafik'))),
      findsNWidgets(maksGaris),
    );
  });

  testWidgets('lembar broker 360x740 teks 2x: tanpa overflow (LB2)', (
    tester,
  ) async {
    await _detail(tester, overrides: _isi(_penuh));
    await _bukaLembar(tester);
    // Halaman dibuka dengan layar tinggi; lembarnya diuji di layar kecil.
    tester.view.physicalSize = const Size(360, 740);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byKey(kunciBadanLembar)).height,
      lessThanOrEqualTo(740 * 0.88 + 0.5),
    );
  });

  testWidgets('lembar: tutup tanpa menerapkan, Asing nonaktif', (tester) async {
    await _detail(tester, overrides: _isi(_penuh));
    await _bukaLembar(tester);
    expect(find.text(catatanAsingFlow), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Saring Asing'));
    await tester.pumpAndSettle();
    // Filter tidak berpindah: baris kelompok (hanya di Semua) tetap ada.
    final big = find.bySemanticsLabel(RegExp('^Big player, '));
    expect(big, findsOneWidget);

    await tester.tap(big);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TombolTutupLembar)); // LB2
    await tester.pumpAndSettle();
    expect(_chip('Big'), findsOneWidget);
  });

  testWidgets('pilihan dan rentang bertahan setelah digulir keluar layar', (
    tester,
  ) async {
    await pasangSeluler(
      tester,
      ukuran: const Size(412, 800),
      overrides: _isi(_penuh),
    );
    await tester.tap(tombolTab('Detail'));
    await tester.pumpAndSettle();
    _wadah(tester).read(sahamTerpilihProvider.notifier).pilih('BBCA');
    await tester.pumpAndSettle();
    final gulir = find
        .descendant(
          of: find.byType(LayarDetailSeluler),
          matching: find.byType(Scrollable),
        )
        .first;
    Future<void> keFlow() =>
        tester.scrollUntilVisible(_chip('Ritel'), 300, scrollable: gulir);
    Future<void> ketuk(Finder f) async {
      // Tengah layar: di tepi atas, kontrol tertutup bilah Detail menempel.
      await Scrollable.ensureVisible(tester.element(f), alignment: 0.4);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await keFlow();
    await ketuk(find.bySemanticsLabel('Broker flow 7 hari'));
    await ketuk(_chip('Big'));
    expect(_chip('Big'), findsNothing);

    tester.state<ScrollableState>(gulir).position.jumpTo(0);
    await tester.pumpAndSettle();
    expect(find.byType(BrokerFlowHp), findsNothing);

    await keFlow();
    expect(_chip('Big'), findsNothing);
    expect(_wadah(tester).read(tampilanFlowProvider).hari, 7);

    // Ganti saham: kembali ke bawaan.
    _wadah(tester).read(sahamTerpilihProvider.notifier).pilih('TLKM');
    await tester.pumpAndSettle();
    expect(_wadah(tester).read(tampilanFlowProvider).pilihan, isNull);
    expect(_wadah(tester).read(tampilanFlowProvider).hari, hariFlowTermuat);
  });

  testWidgets('gagal baca: "Coba lagi" juga membaca ulang kelompok', (
    tester,
  ) async {
    var rusak = true;
    await _detail(
      tester,
      overrides: [
        seriFlowProvider.overrideWith((ref, kode) async {
          if (rusak) throw StateError('putus');
          return _penuh.hari;
        }),
        barUtamaProvider.overrideWith((ref, kode) async => const <PriceBar>[]),
        kelompokBrokerProvider.overrideWith(
          (ref) async => rusak ? const {} : _grup,
        ),
      ],
    );
    expect(find.byType(GrafikFlowHp), findsNothing);
    rusak = false;
    // Satu-satunya "Coba lagi" yang tersisa milik Broker flow.
    final coba = find.text('Coba lagi');
    expect(coba, findsOneWidget);
    await tester.ensureVisible(coba);
    await tester.tap(coba);
    await tester.pumpAndSettle();
    expect(_diFlow(find.bySemanticsLabel('Big naik +150 lot')), findsOneWidget);
    // Harga kosong disebut, grafik broker tetap tampil.
    expect(_diFlow(find.bySemanticsLabel(RegExp('Harga -'))), findsOneWidget);
  });

  testWidgets('papan ketik terbuka: hasil cari tetap terlihat', (tester) async {
    await _detail(tester, overrides: _isi(_penuh));
    await _bukaLembar(tester);
    tester.view.physicalSize =
        const Size(360, 640) * tester.view.devicePixelRatio;
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'CC');
    await tester.pumpAndSettle();
    final baris = find.bySemanticsLabel(RegExp('^CC, '));
    expect(baris, findsOneWidget);
    expect(tester.getTopLeft(baris).dy, lessThan(640 - 300 - 40));
    expect(find.textContaining('Terapkan '), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final skala in [1.0, 2.0]) {
    testWidgets('muat di 360 dp, teks ${skala}x', (tester) async {
      await _detail(tester, ukuran: const Size(360, 16000), skala: skala);
      expect(find.byType(BrokerFlowHp), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _bukaLembar(tester);
      expect(tester.takeException(), isNull);
    });
  }
}
