// H4: pil kondisi di bawah harga, garis support di chart, dan lembar istilah
// (bagian kedua HJ3 dan HJ14).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_status.dart' show waktuSekarangProvider;
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/core/pemindai/jenuh_bawah.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/teks_jenuh.dart';
import 'package:zystock/data/models/kondisi_jenuh_harian.dart';
import 'package:zystock/data/repositories/harian_saham_repository.dart';
import 'package:zystock/data/repositories/kondisi_jenuh_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/detail/jenuh_bawah/data_jenuh_bawah.dart';
import 'package:zystock/features/seluler/data_teknikal_hp.dart';
import 'package:zystock/features/seluler/layar_detail_seluler.dart';
import 'package:zystock/features/seluler/panel_jenuh_hp.dart';
import 'package:zystock/features/seluler/pelukis_candle.dart';
import 'package:zystock/features/seluler/lembar_seluler.dart';

import '../detail/jenuh_bawah/bantu_jenuh.dart';

import 'package:zystock/data/models/freshness_row.dart';

import 'pasang_seluler.dart';

/// Rabu 23 Des 2026 21.00 WIB: sama dengan bar terakhir contoh ADRO.
final _kini = DateTime.utc(2026, 12, 23, 14);
final _hari = DateTime.utc(2026, 12, 23);
const _kode = 'ADRO';

class _Harian implements HarianSahamRepository {
  const _Harian();

  @override
  Future<List<BarisPemindai>> semua() async => [
    BarisPemindai(kode: _kode, tanggal: _hari, tutup: 2370),
  ];
}

/// SG4: riwayat panjang membuang bar sesudah ref_date, jadi ref_date uji
/// harus mengikuti bar terakhirnya.
class _HargaSelaras extends HargaJenuh {
  _HargaSelaras(super.isi);

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async {
    final b = isi[ticker];
    if (b == null) return super.kesegaran(ticker);
    return FreshnessRow(
      ticker: ticker,
      lastDate: b.last.tradeDate,
      refDate: b.last.tradeDate,
      lagDays: 0,
      nBars: b.length,
      status: 'ok',
    );
  }
}

class _Kondisi implements KondisiJenuhRepository {
  const _Kondisi(this.baris);

  final List<KondisiJenuhHarian> baris;

  @override
  Future<List<KondisiJenuhHarian>> semua() async => baris;
}

/// Baris server: Pantau hari ke-4 kecuali diubah.
KondisiJenuhHarian _server({
  KondisiJenuh kondisi = KondisiJenuh.pantau,
  int umur = 4,
  double support = 2280,
  DateTime? tanggal,
}) => KondisiJenuhHarian(
  kode: _kode,
  tanggal: tanggal ?? _hari,
  terhitung: true,
  kondisi: kondisi,
  mulai: DateTime.utc(2026, 12, 17),
  umurBar: umur,
  support: support,
);

Finder get _pil => find.byKey(const ValueKey('jenuh-pil'));
Finder _diPil(String t) => find.descendant(of: _pil, matching: find.text(t));
Finder get _gulir => find
    .descendant(
      of: find.byType(LayarDetailSeluler),
      matching: find.byType(Scrollable),
    )
    .first;

ProviderContainer _wadah(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LayarDetailSeluler)));

PelukisCandle _lukis(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((c) => c.painter)
    .whereType<PelukisCandle>()
    .last;

Future<void> _detail(
  WidgetTester tester, {
  List<KondisiJenuhHarian> server = const [],
  KondisiJenuh? app = KondisiJenuh.berbalik,
  bool dimatikan = false,
  double lebar = 412,
  double skala = 1,
  double tinggi = 4000,
  String kode = _kode,
}) async {
  await pasangSeluler(
    tester,
    ukuran: Size(lebar, tinggi),
    skalaTeks: skala,
    overrides: [
      hargaRepositoryProvider.overrideWithValue(
        _HargaSelaras({
          _kode: barBerakhir(_kode, app),
          kodeIhsgYahoo: barIhsg(),
        }),
      ),
      harianSahamRepositoryProvider.overrideWithValue(const _Harian()),
      kondisiJenuhRepositoryProvider.overrideWithValue(_Kondisi(server)),
      waktuSekarangProvider.overrideWith((ref) => _kini),
      if (dimatikan) jenuhBawahDimatikanProvider.overrideWithValue(true),
    ],
  );
  await tester.tap(tombolTab('Detail'));
  await tester.pumpAndSettle();
  _wadah(tester).read(sahamTerpilihProvider.notifier).pilih(kode);
  await tester.pumpAndSettle();
}

Future<void> _bagian(WidgetTester tester, BagianDetail b) async {
  _wadah(tester).read(bagianDetailProvider.notifier).pilih(b);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('hanya server: pil dan garis dari daftar harian', (tester) async {
    await _detail(tester, server: [_server()]);
    expect(_diPil('Pantau'), findsOneWidget);
    expect(_diPil('hari ke-4 dari 5'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Pantau, hari ke-4 dari 5. Buka Jenuh bawah'),
      findsOneWidget,
    );
    expect(find.byType(JenuhBawahHp), findsNothing);
    expect(_lukis(tester).scene.garisJenuh, isNotEmpty);
    expect(find.text('Support 2.280'), findsOneWidget);
  });

  testWidgets('hasil app menggantikan server begitu sudah ada', (tester) async {
    await _detail(tester, server: [_server()]);
    await _bagian(tester, BagianDetail.jenuh);
    expect(_diPil('Berbalik'), findsOneWidget);
    expect(_diPil('sejak 3 hari bursa lalu'), findsOneWidget);
    // Tetap dipakai sesudah pindah bagian.
    await _bagian(tester, BagianDetail.broker);
    expect(_diPil('Berbalik'), findsOneWidget);
  });

  testWidgets('hanya hasil app: pil muncul sesudah bagian dibuka', (
    tester,
  ) async {
    await _detail(tester);
    expect(_pil, findsNothing);
    expect(_lukis(tester).scene.garisJenuh, isEmpty);
    await _bagian(tester, BagianDetail.jenuh);
    expect(_diPil('Berbalik'), findsOneWidget);
    expect(_lukis(tester).scene.garisJenuh, isNotEmpty);
  });

  testWidgets('keduanya tidak ada: tidak ada pil, garis, atau legenda', (
    tester,
  ) async {
    await _detail(tester, app: null);
    await _bagian(tester, BagianDetail.jenuh);
    expect(_pil, findsNothing);
    expect(find.textContaining('Support 2.'), findsNothing);
  });

  testWidgets('tanggal server berbeda dari angka harian tidak dipakai', (
    tester,
  ) async {
    await _detail(
      tester,
      server: [_server(tanggal: DateTime.utc(2026, 12, 22))],
    );
    expect(_pil, findsNothing);
    expect(_lukis(tester).scene.garisJenuh, isEmpty);
  });

  testWidgets('server hari ini tanpa tahu pembaruan ditulis "hari ini"', (
    tester,
  ) async {
    await _detail(
      tester,
      server: [_server(kondisi: KondisiJenuh.batal, umur: 0)],
    );
    expect(_diPil('Batal'), findsOneWidget);
    expect(_diPil('hari ini'), findsOneWidget);
  });

  testWidgets('support di luar sumbu tidak digambar', (tester) async {
    await _detail(tester, server: [_server(support: 100)]);
    expect(_pil, findsOneWidget);
    expect(_lukis(tester).scene.garisJenuh, isEmpty);
    expect(find.text('Support 100 (di luar chart)'), findsOneWidget);
  });

  testWidgets('chart layar penuh tidak berubah', (tester) async {
    await _detail(tester, server: [_server()]);
    await tester.tap(find.bySemanticsLabel('Chart layar penuh'));
    await tester.pumpAndSettle();
    expect(_lukis(tester).scene.garisJenuh, isEmpty);
  });

  testWidgets('dimatikan dan IHSG: tidak ada pil', (tester) async {
    await _detail(tester, server: [_server()], dimatikan: true);
    expect(_pil, findsNothing);
    _wadah(tester).read(sahamTerpilihProvider.notifier).pilih(kodeIhsgYahoo);
    await tester.pumpAndSettle();
    expect(_pil, findsNothing);
  });

  testWidgets('ketuk pil membuka dan menggulir ke bagian Jenuh bawah', (
    tester,
  ) async {
    await _detail(tester, server: [_server()], tinggi: 900);
    await tester.tap(_pil);
    await tester.pumpAndSettle();
    expect(_wadah(tester).read(bagianDetailProvider), BagianDetail.jenuh);
    final atas = tester.getTopLeft(find.byType(JenuhBawahHp)).dy;
    expect(atas, inInclusiveRange(0, 400));
  });

  testWidgets('tanda tanya membuka lembar istilah', (tester) async {
    await _detail(tester);
    await _bagian(tester, BagianDetail.jenuh);
    final tanya = find.bySemanticsLabel('Penjelasan Jenuh bawah');
    await tester.scrollUntilVisible(
      tanya,
      200,
      scrollable: _gulir,
      maxScrolls: 100,
    );
    await Scrollable.ensureVisible(tester.element(tanya), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(tanya);
    await tester.pumpAndSettle();
    final lembar = find.byKey(kunciBadanLembar); // LB1
    Finder di(Finder f) => find.descendant(of: lembar, matching: f);
    expect(di(find.text('Jenuh bawah')), findsOneWidget);
    for (final kata in ['Pantau', 'Berbalik', 'Batal', 'Support']) {
      expect(di(find.text(kata)), findsOneWidget);
    }
    expect(di(find.text(kalimatKondisiJenuh)), findsOneWidget);
    expect(di(find.textContaining('286 hari')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final skala in [1.0, 2.0]) {
    testWidgets('360 px teks ${skala}x: pil tanpa overflow', (tester) async {
      await _detail(
        tester,
        server: [_server()],
        lebar: 360,
        skala: skala,
        tinggi: 900,
      );
      expect(_pil, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
