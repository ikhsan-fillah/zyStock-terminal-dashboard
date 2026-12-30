import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/broker/kategori_broker.dart';
import 'package:zystock/core/orbit/orbit_filter.dart';
import 'package:zystock/core/orbit/orbit_model.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/core/seluler/saring.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/features/orbit/orbit_state.dart';
import 'package:zystock/features/seluler/data_saring.dart';
import 'package:zystock/features/seluler/layar_saring.dart';
import 'package:zystock/features/seluler/panel_kategori_saring.dart';
import 'package:zystock/features/seluler/panel_saring_ihsg.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import 'pasang_seluler.dart';
import 'tiruan_seluler.dart';

const _ukuran = [Size(360, 800), Size(412, 915)];
const _skala = [1.0, 1.3, 2.0];

Future<void> _pasang(
  WidgetTester tester,
  Widget isi, {
  Size ukuran = const Size(360, 800),
  double skala = 1,
}) async {
  tester.view.physicalSize = ukuran;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = skala;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(const SizedBox());
  // Barisnya sumber kartu mekar, jadi butuh ProviderScope seperti di app.
  await tester.pumpWidget(
    ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: isi,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

OrbitSaham _saham(int i, {double? ubah = 1}) => OrbitSaham(
  kode: 'AA${String.fromCharCode(65 + i)}A',
  hari: [
    OrbitHari(
      tanggal: jumat,
      tutup: 123456,
      vsMa20Pct: 1,
      ubahPct: ubah,
      sinyal: const SinyalSaham(
        label: LabelSinyal.naik,
        skor: 4,
        maks: 6,
        c20: 1,
        m2050: 1,
        kd: 1,
        ms: 1,
        m0: 0,
        vc: 0,
      ),
    ),
    ...List<OrbitHari?>.filled(jumlahHariOrbit - 1, null),
  ],
);

OrbitSnapshot _snapshot(List<OrbitSaham> saham) =>
    OrbitSnapshot(matahari: null, saham: saham, sektor: const []);

Widget _isiSaring(
  OrbitSnapshot d, {
  FreshnessStatus status = FreshnessStatus.segar,
  PilihanSaring pilihan = PilihanSaring.sinyalNaik,
  ValueChanged<PilihanSaring>? onPilih,
}) => IsiSaring(
  d,
  pilihan: pilihan,
  status: status,
  onPilih: onPilih ?? (_) {},
  onBuka: (_) {},
  onSemua: () {},
);

KategoriBroker _kategori(String big, String ritel, {bool cukup = true}) =>
    KategoriBroker(
      big: KategoriKelompok.dariString(big),
      ritel: KategoriKelompok.dariString(ritel),
      ketersediaan: KetersediaanKategori(
        terisi7d: cukup ? 5 : 1,
        bursa7d: 5,
        terisi1m: cukup ? 22 : 1,
        bursa1m: 22,
        terisi3m: null,
        bursa3m: null,
        lengkap7d1m: cukup,
      ),
    );

final List<SahamB> _sahamB = [
  (kode: 'BBCA', kategori: _kategori('AA ', 'DD ')),
  (kode: 'MMIX', kategori: _kategori('DDD', 'AD ')),
  (kode: 'CUAN', kategori: _kategori('AD ', 'AA ')),
  (kode: 'GOTO', kategori: _kategori('AA ', 'AA ', cukup: false)),
  (kode: 'DOOH', kategori: null),
];

Widget _isiKategori(
  List<SahamB> saham, {
  SisiBroker sisi = SisiBroker.big,
  bool basi = false,
}) => IsiKategori(
  saham,
  sisi: sisi,
  utama: PilihanSaring.akum,
  basi: basi,
  onSisi: (_) {},
  onBuka: (_) {},
);

void main() {
  group('bagian di tab IHSG', () {
    testWidgets('paling banyak 5 saham, lalu "Lihat semua N saham"', (
      tester,
    ) async {
      await _pasang(
        tester,
        _isiSaring(_snapshot([for (var i = 0; i < 8; i++) _saham(i)])),
      );
      expect(find.text('123.456'), findsNWidgets(batasSaringIhsg));
      expect(find.text('Lihat semua 8 saham'), findsOneWidget);
      expect(find.text('8 saham, 4 Des'), findsOneWidget);
      expect(find.bySemanticsLabel('Sinyal naik, 8 saham'), findsOneWidget);
      // Chip tanpa saham adalah nol sungguhan, bukan "-".
      expect(find.bySemanticsLabel('Akum, 0 saham'), findsOneWidget);
      expect(find.textContaining('belum diuji'), findsOneWidget);
    });

    testWidgets('perubahan null ditulis "-"', (tester) async {
      await _pasang(tester, _isiSaring(_snapshot([_saham(0, ubah: null)])));
      expect(find.text('-'), findsOneWidget);
    });

    testWidgets('chip tanpa saham menjelaskan sebabnya', (tester) async {
      await _pasang(
        tester,
        _isiSaring(_snapshot([_saham(0)]), pilihan: PilihanSaring.akum),
      );
      expect(find.text(teksSaringKosong(PilihanSaring.akum)), findsOneWidget);
      expect(find.text('Buka saring saham'), findsOneWidget);
    });

    testWidgets('menekan chip melapor pilihannya', (tester) async {
      PilihanSaring? dipilih;
      await _pasang(
        tester,
        _isiSaring(_snapshot([_saham(0)]), onPilih: (p) => dipilih = p),
      );
      await tester.tap(find.bySemanticsLabel('Akum, 0 saham'));
      expect(dipilih, PilihanSaring.akum);
    });

    for (final status in FreshnessStatus.values) {
      testWidgets('status ${status.name} tanpa overflow', (tester) async {
        for (final ukuran in _ukuran) {
          for (final skala in _skala) {
            await _pasang(
              tester,
              _isiSaring(
                _snapshot([for (var i = 0; i < 6; i++) _saham(i)]),
                status: status,
              ),
              ukuran: ukuran,
              skala: skala,
            );
            expect(tester.takeException(), isNull);
          }
        }
        final tanpaAngka =
            status == FreshnessStatus.kosong ||
            status == FreshnessStatus.dimatikan;
        expect(
          find.text('123.456'),
          tanpaAngka ? findsNothing : findsNWidgets(batasSaringIhsg),
        );
        // Tanpa data, angka chip "-" dan bukan 0.
        expect(
          find.bySemanticsLabel('Akum, - saham'),
          tanpaAngka ? findsOneWidget : findsNothing,
        );
      });
    }
  });

  group('kategori per saham B', () {
    testWidgets('empat kelompok; tanpa data masuk "Belum ada data"', (
      tester,
    ) async {
      await _pasang(tester, _isiKategori(_sahamB));
      expect(find.text('Akumulasi'), findsOneWidget);
      expect(find.text('Distribusi'), findsOneWidget);
      expect(find.text('Belum ada data'), findsOneWidget);
      expect(find.bySemanticsLabel('Akum konsisten: 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Dist konsisten: 1'), findsOneWidget);
      expect(find.bySemanticsLabel('Campur: 1'), findsOneWidget);
      expect(find.bySemanticsLabel('DOOH, Kosong'), findsOneWidget);
      // Hari belum lengkap: hurufnya tidak dibaca.
      expect(
        find.bySemanticsLabel(RegExp('^GOTO, Sebagian, 7D 1 dari 5')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('BBCA, BIG, 7D akumulasi, 1M akumulasi, 3M -'),
        findsOneWidget,
      );
    });

    testWidgets('RITEL dihitung sendiri', (tester) async {
      await _pasang(tester, _isiKategori(_sahamB, sisi: SisiBroker.ritel));
      expect(
        find.bySemanticsLabel(
          'BBCA, RITEL, 7D distribusi, 1M distribusi, 3M -',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Akum konsisten: 1'), findsOneWidget);
    });

    testWidgets('tanpa satu pun yang terkelompok, ringkasan "-"', (
      tester,
    ) async {
      await _pasang(tester, _isiKategori([(kode: 'DOOH', kategori: null)]));
      expect(find.bySemanticsLabel('Akum konsisten: -'), findsOneWidget);
      expect(find.byType(TagStatus), findsNWidgets(2));
    });

    testWidgets('tanpa saham B', (tester) async {
      await _pasang(tester, _isiKategori(const []));
      expect(find.text('Belum ada saham B'), findsOneWidget);
    });

    test('status kategori', () {
      FreshnessStatus s(List<SahamB> d, {bool basi = false}) =>
          statusKategori(d, SisiBroker.big, basi: basi);
      final penuh = [_sahamB[0], _sahamB[1]];
      expect(s(penuh), FreshnessStatus.segar);
      expect(s(penuh, basi: true), FreshnessStatus.basi);
      expect(s(_sahamB), FreshnessStatus.sebagian);
      expect(s([_sahamB[3]]), FreshnessStatus.sebagian);
      expect(s([_sahamB[4]]), FreshnessStatus.kosong);
    });

    testWidgets('tanpa overflow pada dua ukuran dan tiga skala', (
      tester,
    ) async {
      for (final ukuran in _ukuran) {
        for (final skala in _skala) {
          await _pasang(
            tester,
            _isiKategori(_sahamB, basi: true),
            ukuran: ukuran,
            skala: skala,
          );
          expect(tester.takeException(), isNull);
        }
      }
    });
  });

  group('layar utuh', () {
    Future<void> kePanel(WidgetTester tester) async {
      await tester.scrollUntilVisible(
        find.byType(BagianSaring),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }

    Future<void> tekan(WidgetTester tester, Finder f) async {
      await Scrollable.ensureVisible(tester.element(f), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    ProviderContainer wadah(WidgetTester tester) => ProviderScope.containerOf(
      tester.element(find.byType(BarisChipSaring).first),
    );

    testWidgets('chip sama dengan Orbit, "Lihat semua" membuka layar lengkap', (
      tester,
    ) async {
      await pasangSeluler(tester);
      await kePanel(tester);
      final d = wadah(tester).read(orbitSnapshotProvider).requireValue;
      final orbit = hitungFilter(d, 0);
      for (final p in PilihanSaring.values) {
        expect(
          find.bySemanticsLabel('${p.label}, ${orbit[p.filter]} saham'),
          findsOneWidget,
          reason: p.label,
        );
      }

      wadah(tester)
          .read(pilihanSaringProvider.notifier)
          .pilih(PilihanSaring.perhatian);
      await tester.pumpAndSettle();
      final n = orbit[FilterOrbit.perhatian]!;
      expect(n, greaterThan(0));
      await tekan(tester, find.bySemanticsLabel('Lihat semua $n saham'));
      expect(find.byType(LayarSaring), findsOneWidget);
      // Chip Sektor disembunyikan sampai tabel sektor terisi (K19).
      expect(find.text('Sektor'), findsNothing);

      await tekan(tester, find.bySemanticsLabel('Kembali'));
      expect(find.byType(LayarSaring), findsNothing);
    });

    testWidgets('ketuk saham membuka Detail saham itu', (tester) async {
      await pasangSeluler(tester);
      await kePanel(tester);
      final c = wadah(tester);
      c.read(pilihanSaringProvider.notifier).pilih(PilihanSaring.perhatian);
      await tester.pumpAndSettle();
      final d = c.read(orbitSnapshotProvider).requireValue;
      final pertama = daftarSaring(d, PilihanSaring.perhatian).first.kode;
      await tekan(
        tester,
        find.descendant(
          of: find.byType(DaftarSaham),
          matching: find.bySemanticsLabel(RegExp('^$pertama, harga ')),
        ),
      );
      expect(c.read(sahamTerpilihProvider), pertama);
      expect(find.byType(BagianSaring), findsNothing);
    });

    for (final ukuran in _ukuran) {
      for (final skala in _skala) {
        testWidgets('layar lengkap ${ukuran.width.toInt()} skala $skala', (
          tester,
        ) async {
          await pasangSeluler(tester, ukuran: ukuran, skalaTeks: skala);
          await kePanel(tester);
          final c = wadah(tester);
          await tekan(
            tester,
            find.bySemanticsLabel(
              RegExp(r'^(Lihat semua \d+ saham|Buka saring saham)$'),
            ),
          );
          for (final p in PilihanSaring.values) {
            c.read(pilihanSaringProvider.notifier).pilih(p);
            await tester.pumpAndSettle();
            await tester.drag(find.byType(LayarSaring), const Offset(0, -3000));
            await tester.pumpAndSettle();
            await tester.drag(find.byType(LayarSaring), const Offset(0, 3000));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: p.label);
          }
        });
      }
    }
  });
}
