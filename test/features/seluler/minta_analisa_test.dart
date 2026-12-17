import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/seluler/analisa_otomatis.dart';
import 'package:zystock/data/models/permintaan_analisa.dart';
import 'package:zystock/data/repositories/permintaan_analisa_repository.dart';
import 'package:zystock/features/seluler/data_permintaan_hp.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/panel_minta_analisa_hp.dart';
import 'package:zystock/ui/tema_seluler/komponen_seluler.dart';

import 'pasang_seluler.dart';

class _Antrean implements PermintaanAnalisaRepository {
  _Antrean([List<PermintaanAnalisa>? awal]) : baris = [...?awal];

  List<PermintaanAnalisa> baris;
  final List<String> dikirim = [];
  final List<String> dibatalkan = [];
  KirimGagal? galat;

  @override
  Future<List<PermintaanAnalisa>> terbaru(DateTime sejak) async => [...baris];

  @override
  Future<String> kirim(String ticker) async {
    final g = galat;
    if (g != null) throw g;
    dikirim.add(ticker);
    baris.insert(0, _p(ticker, StatusPermintaan.antre, id: 'baru'));
    return 'baru';
  }

  @override
  Future<void> batalkan(String id) async {
    dibatalkan.add(id);
    baris = [
      for (final p in baris)
        p.id == id ? _p(p.ticker, StatusPermintaan.batal, id: id) : p,
    ];
  }
}

PermintaanAnalisa _p(
  String ticker,
  StatusPermintaan status, {
  String id = 'a',
  TahapPermintaan? tahap,
  String? alasan,
  DateTime? dibuat,
  bool tanpaKuota = false,
  int? durasiMs,
}) => PermintaanAnalisa(
  id: id,
  ticker: ticker,
  status: status,
  dibuat: dibuat ?? DateTime.now(),
  tahap: tahap,
  alasan: alasan,
  tanpaKuota: tanpaKuota,
  durasiMs: durasiMs,
);

Future<void> _bukaDetail(
  WidgetTester tester,
  _Antrean? antrean, {
  double skala = 1,
}) async {
  await pasangSeluler(
    tester,
    ukuran: const Size(412, 915),
    skalaTeks: skala,
    overrides: [
      if (antrean != null)
        permintaanAnalisaRepositoryProvider.overrideWithValue(antrean),
    ],
  );
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  // Bawaan tab Detail adalah IHSG, yang tidak punya analisa per saham.
  ProviderScope.containerOf(tester.element(find.byType(LayarDetailSeluler)))
      .read(sahamTerpilihProvider.notifier)
      .pilih('BBCA');
  await tester.pumpAndSettle();
}

Future<void> _gulirKe(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await Scrollable.ensureVisible(tester.element(f), alignment: 0.3);
  await tester.pumpAndSettle();
}

/// Tombol di Detail; panel ML juga menyebut "analisa Claude".
final Finder _tombolMinta = find.byWidgetPredicate(
  (w) => w is TombolPil && w.label.endsWith('Claude'),
);

/// Menunggu satu putaran pantau.
Future<void> _pantau(WidgetTester tester) async {
  await tester.pump(selangPantauPermintaan);
  await tester.pump();
}

void main() {
  test('kuota hari ini memakai aturan server', () {
    final kini = DateTime.utc(2026, 12, 14, 3); // 10.00 WIB
    DateTime jam(int hari, int utc) => DateTime.utc(2026, 12, hari, utc);
    final daftar = [
      _p('AAAA', StatusPermintaan.selesai, dibuat: jam(14, 1)),
      _p('BBBB', StatusPermintaan.gagal, dibuat: jam(13, 18)), // 01.00 WIB
      _p('CCCC', StatusPermintaan.antre, dibuat: jam(14, 2)),
      _p('DDDD', StatusPermintaan.batal, dibuat: jam(14, 2)),
      _p('EEEE', StatusPermintaan.ditolak, dibuat: jam(14, 2)),
      _p('FFFF', StatusPermintaan.gagal, dibuat: jam(14, 2), tanpaKuota: true),
      _p('GGGG', StatusPermintaan.selesai, dibuat: jam(13, 10)), // kemarin
    ];
    expect(terpakaiHariIni(daftar, kini), 3);
  });

  test('baris server yang bentuknya tidak dikenal dilewati', () {
    expect(PermintaanAnalisa.dariJson({'status': 'aneh'}), isNull);
    final p = PermintaanAnalisa.dariJson({
      'id': 'x',
      'ticker': 'BBCA',
      'status': 'berjalan',
      'tahap': 'ambil_data',
      'dibuat': '2026-12-14T01:00:00+00:00',
    })!;
    expect(p.tahap, TahapPermintaan.ambilData);
    expect(langkahPermintaan(p), 1);
  });

  test('lama proses', () {
    expect(teksLama(null), '-');
    expect(teksLama(28400), '28 detik');
    expect(teksLama(135000), '2 mnt 15 dtk');
  });

  testWidgets('tanpa antrean tombol tidak tampil', (tester) async {
    await _bukaDetail(tester, null);
    expect(find.byType(PanelMintaAnalisaHp), findsNothing);
  });

  testWidgets('kirim, pantau tahap, lalu gagal', (tester) async {
    final antrean = _Antrean();
    await _bukaDetail(tester, antrean);
    final tombol = _tombolMinta;
    await _gulirKe(tester, tombol);
    await tester.tap(tombol);
    await tester.pumpAndSettle();
    expect(find.text('0 dari 5'), findsOneWidget);

    await tester.ensureVisible(find.text('Kirim permintaan'));
    await tester.tap(find.text('Kirim permintaan'));
    await tester.pumpAndSettle();
    final kode = antrean.dikirim.single;
    expect(find.text('Menunggu antrean'), findsOneWidget);
    expect(find.text('Batalkan'), findsOneWidget);

    antrean.baris = [
      _p(
        kode,
        StatusPermintaan.berjalan,
        id: 'baru',
        tahap: TahapPermintaan.analisa,
      ),
    ];
    await _pantau(tester);
    expect(find.text('Claude sedang menganalisa'), findsOneWidget);
    expect(find.text('Claude menganalisa'), findsOneWidget);
    expect(find.text('Batalkan'), findsNothing);

    antrean.baris = [
      _p(
        kode,
        StatusPermintaan.gagal,
        id: 'baru',
        alasan: 'tidak lolos pemeriksaan: urutan level salah',
      ),
    ];
    await _pantau(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('urutan level salah'), findsOneWidget);
    // Satu tombol saja: "Coba lagi" menggantikan tombol minta.
    await _gulirKe(tester, find.text('Coba lagi'));
    expect(_tombolMinta, findsNothing);
  });

  testWidgets('batalkan selagi antre', (tester) async {
    final antrean = _Antrean([_p('BBCA', StatusPermintaan.antre)]);
    await _bukaDetail(tester, antrean);
    await _gulirKe(tester, find.text('Batalkan'));
    await tester.tap(find.text('Batalkan'));
    await tester.pumpAndSettle();
    expect(antrean.dibatalkan, ['a']);
    expect(find.text('Batalkan'), findsNothing);
  });

  testWidgets('galat kirim tampil di lembar', (tester) async {
    final antrean = _Antrean()
      ..galat = const KirimGagal('Server tidak terjangkau.');
    await _bukaDetail(tester, antrean);
    final tombol = _tombolMinta;
    await _gulirKe(tester, tombol);
    await tester.tap(tombol);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Kirim permintaan'));
    await tester.tap(find.text('Kirim permintaan'));
    await tester.pumpAndSettle();
    expect(find.text('Server tidak terjangkau.'), findsOneWidget);
  });

  for (final skala in [1.0, 2.0]) {
    testWidgets('daftar di tab Analisa, skala $skala', (tester) async {
      final antrean = _Antrean([
        _p('BBCA', StatusPermintaan.selesai, id: '1', durasiMs: 28000),
        _p(
          'CUAN',
          StatusPermintaan.ditolak,
          id: '2',
          alasan: 'sudah ada analisa untuk penutupan 2026-12-11',
        ),
      ]);
      await pasangSeluler(
        tester,
        ukuran: const Size(360, 800),
        skalaTeks: skala,
        overrides: [
          permintaanAnalisaRepositoryProvider.overrideWithValue(antrean),
        ],
      );
      await tester.tap(tombolTab('Analisa'));
      await tester.pumpAndSettle();
      await _gulirKe(tester, find.text('Minta analisa saham lain'));
      expect(find.text('Permintaan analisa'), findsOneWidget);
      expect(find.text('sudah ada'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('kartu kemajuan tanpa overflow pada teks 200%', (tester) async {
    final antrean = _Antrean([_p('BBCA', StatusPermintaan.antre)]);
    await _bukaDetail(tester, antrean, skala: 2);
    await _gulirKe(tester, find.text('Batalkan'));
    expect(tester.takeException(), isNull);
  });
}
