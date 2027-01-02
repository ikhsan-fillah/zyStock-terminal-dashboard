// Tahap T8: sub tab BUY SELL (IN2 sampai IN5, BT5, LB7, LB10). Dijalankan
// di Z1.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_siang.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/buy_sell/siang.dart';
import 'package:zystock/core/buy_sell/titik_balik.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/harga_siang.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/detail/buy_sell/data_buy_sell.dart';
import 'package:zystock/features/detail/buy_sell/tab_buy_sell.dart';
import 'package:zystock/features/detail/tab_detail.dart';
import 'package:zystock/features/utama/chart/data_chart_siang.dart';
import 'package:zystock/features/utama/data_utama.dart';

List<PriceBar> _bar(int n) => [
  for (var i = 0; i < n; i++)
    PriceBar(
      ticker: 'UNVR',
      tradeDate: DateTime.utc(2026, 1, 1).add(Duration(days: i)),
      open: 1000 + (i % 24 - 12).abs() * 20,
      high: 1030 + (i % 24 - 12).abs() * 20,
      low: 970 + (i % 24 - 12).abs() * 20,
      close: 1000 + (i % 24 - 12).abs() * 20,
      volume: 1000000,
    ),
];

final _semua = _bar(200);
final _hasil = hitungTitikBalik(_semua);

final _harga = HargaSiang(
  kode: 'UNVR',
  tanggal: DateTime.utc(2026, 7, 20),
  waktuHarga: DateTime.utc(2026, 7, 20, 6, 38),
  buka: 1200,
  tinggi: 1240,
  rendah: 1190,
  harga: 1230,
  volume: 1000,
  janggal: false,
  diambil: DateTime.utc(2026, 7, 20, 6, 38),
);

TandaSiang _tanda({required bool gugur}) => TandaSiang(
  sisi: SisiTitik.buy,
  indeks: 199,
  tanggalTitik: _semua.last.tradeDate,
  hargaTitik: _semua.last.low!,
  baru: true,
  gugur: gugur,
  jamGugur: gugur ? '09.15' : null,
  jarak: 1.39,
  atr: 43,
  cek: _hasil.titik!.firstWhere((t) => t.cek != null).cek!,
  titik: 128,
  bertahan: 40,
);

class _Saham extends SahamTerpilihNotifier {
  @override
  String build() => 'UNVR';
}

Future<void> _pasang(
  WidgetTester tester, {
  PilihanTanda pilihan = PilihanTanda.titikBalik,
  HasilTitikBalik? hasil,
  List<TandaSiang> sementara = const [],
  double lebar = 1280,
}) async {
  tester.view
    ..physicalSize = Size(lebar, 2000)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sahamTerpilihProvider.overrideWith(_Saham.new),
        pilihanTandaAwalProvider.overrideWithValue(pilihan),
        kesegaranProvider('UNVR').overrideWith((ref) async => null),
        titikBalikProvider('UNVR').overrideWithValue(hasil ?? _hasil),
        terkuatProvider('UNVR').overrideWithValue(null),
        tandaSementaraProvider('UNVR').overrideWithValue(sementara),
        hargaSiangProvider('UNVR').overrideWithValue(_harga),
        dataChartSiangProvider('UNVR').overrideWithValue(const AsyncLoading()),
      ],
      child: const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: TabBuySell())),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  test('BUY SELL tab keenam', () {
    expect(TabDetail.values.indexOf(TabDetail.buySell), 5);
    expect(TabDetail.buySell.label, 'BUY SELL');
  });

  for (final lebar in [1080.0, 1280.0]) {
    testWidgets('tiga panel tanpa overflow pada $lebar px', (t) async {
      await _pasang(t, lebar: lebar);
      expect(find.text(kalimatTitikBalik), findsOneWidget);
      expect(find.text('Keadaan sekarang'), findsOneWidget);
      expect(find.text('Keadaan per hari'), findsOneWidget);
      expect(find.text('Tanda sebelumnya'), findsOneWidget);
      expect(find.text('Semua calon hari ini'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('sementara dan gugur', (t) async {
    await _pasang(t, sementara: [_tanda(gugur: false)]);
    expect(find.text('▲ BUY sementara'), findsOneWidget);
    expect(find.text('harga 13.38'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await _pasang(t, sementara: [_tanda(gugur: true)]);
    expect(find.text('✕ BUY gugur'), findsOneWidget);
    expect(find.text('pukul 09.15'), findsOneWidget);
  });

  testWidgets('Mati menampilkan Titik balik dengan catatan', (t) async {
    await _pasang(t, pilihan: PilihanTanda.mati);
    expect(find.text(kalimatTitikBalik), findsOneWidget);
    expect(find.text(' Tanda di chart sedang mati.'), findsOneWidget);
  });

  testWidgets('riwayat kurang', (t) async {
    await _pasang(t, hasil: hitungTitikBalik(_bar(40)));
    expect(find.text('Riwayat belum cukup'), findsOneWidget);
    expect(find.text(FreshnessStatus.kosong.name), findsNothing);
  });

  testWidgets('IN4: tab penjelasan berjajar satu baris (acuan 08)', (t) async {
    await _pasang(t, lebar: 1440);
    final kotak = [
      for (final n in ['cara', 'asal', 'uji', 'arti'])
        t.getRect(find.byKey(Key('bs-jelas-$n'))),
    ];
    for (var i = 1; i < kotak.length; i++) {
      expect(kotak[i].top, kotak.first.top);
      expect(kotak[i].left, greaterThan(kotak[i - 1].right));
    }
    expect(kotak.first.width, lessThan(200));
  });

  testWidgets('penjelasan per pilihan', (t) async {
    await _pasang(t);
    await t.tap(find.byKey(const Key('bs-jelas-asal')));
    await t.pump();
    expect(find.text('0,5–1'), findsOneWidget);
    expect(find.textContaining('0,1605 dibanding 0,1590'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await _pasang(t, pilihan: PilihanTanda.terkuat);
    expect(find.text(kalimatTerkuat), findsOneWidget);
    expect(find.byKey(const Key('bs-jelas-asal')), findsNothing);
  });
}
