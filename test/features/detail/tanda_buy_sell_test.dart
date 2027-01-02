// Tahap T6: tanda Titik balik dan kartunya (BS5, BS6, BS6a, IN1, IN6, LB3
// sampai LB6). Dijalankan di Z1.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/data_siang.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/core/buy_sell/indikator_buy_sell.dart';
import 'package:zystock/core/buy_sell/letak_tanda.dart';
import 'package:zystock/core/buy_sell/siang.dart';
import 'package:zystock/core/buy_sell/titik_balik.dart';
import 'package:zystock/core/chart/rentang_chart.dart';
import 'package:zystock/core/format/format_angka.dart';
import 'package:zystock/core/status/sumber_status.dart' show tanggalSingkat;
import 'package:zystock/data/models/harga_siang.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/detail/buy_sell/data_buy_sell.dart';
import 'package:zystock/features/detail/buy_sell/lapisan_tanda.dart';
import 'package:zystock/features/utama/chart/data_chart.dart';
import 'package:zystock/features/utama/chart/scene_chart.dart';

const _kode = 'UNVR';

List<PriceBar> _bar(int n) => [
  for (var i = 0; i < n; i++)
    PriceBar(
      ticker: _kode,
      tradeDate: DateTime.utc(2026, 1, 1).add(Duration(days: i)),
      open: 1000 + (i % 24 - 12).abs() * 20,
      high: 1030 + (i % 24 - 12).abs() * 20,
      low: 970 + (i % 24 - 12).abs() * 20,
      close: 1000 + (i % 24 - 12).abs() * 20,
      volume: 1000000,
    ),
];

final _semua = _bar(120);
final _data = DataChart.dari(_kode, _semua);

/// Bar hari ini (belum selesai) di kolom sesudah [_semua], harganya sengaja
/// jauh dari candle titik supaya letaknya bisa dibedakan.
final _hariIni = PriceBar(
  ticker: _kode,
  tradeDate: _semua.last.tradeDate.add(const Duration(days: 1)),
  open: 1090,
  high: 1130,
  low: 1070,
  close: 1100,
  volume: 500000,
);
final _dataHariIni = DataChart.dari(_kode, [
  ..._semua,
  _hariIni,
], adaHariIni: true);

SceneChart _scene(double lebar, [DataChart? data]) => SceneChart.buat(
  data: data ?? _data,
  rentang: RentangChart.h90,
  konfig: const KonfigChart(sr: true),
  ukuran: ui.Size(lebar, 494),
);

const _nilai = NilaiPeluang(
  persen: 69,
  sumber: SumberPersen.saham,
  rentang: (45, 80),
  gabungan: 53,
  titikSaham: 82,
  titikBertahan: 43,
);

TitikBalik _titik(int i, {int umur = 4, double? harga, NilaiPeluang? nilai}) {
  final b = _semua[i];
  final n = nilai ?? _nilai;
  return TitikBalik(
    indeks: i,
    sisi: SisiTitik.buy,
    umur: umur,
    tanggal: b.tradeDate,
    harga: harga ?? b.low!,
    harian: [
      NilaiHarian(umur: 1, tanggal: b.tradeDate, tutup: b.close!, nilai: n),
    ],
    sekarang: umur < 10 ? n : null,
  );
}

TandaSiang _sementara({
  bool gugur = false,
  SisiTitik sisi = SisiTitik.buy,
  bool baru = true,
  int i = 119,
}) => TandaSiang(
  sisi: sisi,
  indeks: i,
  tanggalTitik: _semua[i].tradeDate,
  hargaTitik: _semua[i].low!,
  baru: baru,
  gugur: gugur,
  jamGugur: gugur ? '10.05' : null,
  jarak: 1.39,
  atr: 43,
  cek: const CekCalon(stoch: true, candle: true, macd: false),
  titik: 128,
  bertahan: 40,
);

final _harga = HargaSiang(
  kode: _kode,
  tanggal: DateTime.utc(2026, 5, 1),
  waktuHarga: DateTime.utc(2026, 5, 1, 6, 38),
  buka: 1200,
  tinggi: 1240,
  rendah: 1190,
  harga: 1230,
  volume: 1000,
  janggal: false,
  diambil: DateTime.utc(2026, 5, 1, 6, 38),
);

List<PotretSiang> _potret(int n) => [
  for (var i = 0; i < n; i++)
    PotretSiang(
      kode: _kode,
      waktuHarga: DateTime.utc(2026, 5, 1, 2, 5 + i * 5),
      tinggi: 1240,
      rendah: 1190,
      harga: 1200 + i * 3.0,
      volume: 100,
    ),
];

Future<void> _pasang(
  WidgetTester tester, {
  required List<TitikBalik> titik,
  List<TandaSiang> sementara = const [],
  int potret = 3,
  double lebar = 900,
  PilihanTanda pilihan = PilihanTanda.titikBalik,
  DataChart? data,
}) async {
  tester.view
    ..physicalSize = Size(lebar, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final scene = _scene(lebar, data);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        pilihanTandaAwalProvider.overrideWithValue(pilihan),
        titikBalikProvider(_kode).overrideWithValue(
          HasilTitikBalik(
            bar: _semua,
            dibuang: 0,
            titik: titik,
            macd: List.filled(_semua.length, 0),
            dimainkan: List.filled(_semua.length, false),
          ),
        ),
        tandaSementaraProvider(_kode).overrideWithValue(sementara),
        hargaSiangProvider(_kode).overrideWithValue(_harga),
        potretSiangProvider(_kode).overrideWith((ref) async => _potret(potret)),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: scene.ukuran.width,
              height: scene.ukuran.height,
              child: LapisanTanda(kode: _kode, scene: scene),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Finder _tanda(int i) =>
    find.byKey(Key('bs-tanda-buy-${kunciHari(_semua[i].tradeDate)}'));

void main() {
  group('letak', () {
    test('tidak saling menimpa dan tidak keluar di empat tepi', () {
      final k = letakTanda(
        [
          for (final x in [0.0, 0.0, 300.0, 300.0])
            (x: x, y: x == 0 ? 0.0 : 400.0, diAtas: x == 0, lebar: 60.0),
        ],
        lebarArea: 300,
        atasArea: 0,
        bawahArea: 400,
      );
      for (final (i, a) in k.indexed) {
        expect(a.kiri >= 0 && a.kiri + a.lebar <= 300, true);
        expect(a.atas >= 0 && a.atas + a.tinggi <= 400, true);
        for (final b in k.skip(i + 1)) {
          final timpa =
              a.kiri < b.kiri + b.lebar &&
              b.kiri < a.kiri + a.lebar &&
              a.atas < b.atas + b.tinggi &&
              b.atas < a.atas + a.tinggi;
          expect(timpa, false);
        }
      }
    });

    test('menjauhi candle bila masih ada tempat', () {
      final k = letakTanda(
        [(x: 100, y: 200, diAtas: false, lebar: 40)],
        lebarArea: 300,
        atasArea: 0,
        bawahArea: 400,
        candle: [(kiri: 80, atas: 200, lebar: 40, tinggi: 40)],
      );
      expect(k.single.atas >= 240, true);
    });
  });

  test('potensi awal tidak berubah saat bar baru masuk', () {
    final lama = hitungTitikBalik(_bar(118)).titik!.last;
    final baru = hitungTitikBalik(_bar(119)).titik!
        .firstWhere((t) => t.indeks == lama.indeks && t.sisi == lama.sisi);
    expect(lama.harian, isNotEmpty);
    expect(baru.harian.first.nilai.persen, lama.harian.first.nilai.persen);
    expect(baru.harian.first.nilai.rentang, lama.harian.first.nilai.rentang);
  });

  // Kotak cahaya di sekeliling candle tanda pada indeks [i].
  RRect neon(double lebar, int i) {
    final sc = _scene(lebar);
    final x = sc.petaX.xTengah(i - sc.awal);
    final setengah = sc.petaX.lebarBadan / 2 + 3;
    return RRect.fromRectAndRadius(
      Rect.fromLTRB(
        x - setengah,
        sc.petaHarga.y(_semua[i].high!) - 3,
        x + setengah,
        sc.petaHarga.y(_semua[i].low!) + 3,
      ),
      const Radius.circular(3),
    );
  }

  testWidgets('candle yang ditandai diberi cahaya neon', (t) async {
    await _pasang(t, titik: [_titik(100)]);
    expect(
      find.byKey(const Key('bs-neon')),
      paints
        ..rrect(rrect: neon(900, 100), style: PaintingStyle.stroke)
        ..rrect(rrect: neon(900, 100), style: PaintingStyle.stroke),
    );
  });

  testWidgets('tanda gugur tidak diberi cahaya', (t) async {
    await _pasang(t, titik: const [], sementara: [_sementara(gugur: true)]);
    expect(find.byKey(const Key('bs-neon')), paintsNothing);
  });

  testWidgets('tekan menampilkan rentang, lepas membuka kartu', (t) async {
    await _pasang(t, titik: [_titik(100)]);
    final g = await t.startGesture(t.getCenter(_tanda(100)));
    await t.pump();
    expect(find.text('BUY 45%–80%'), findsOneWidget);
    await g.up();
    await t.pumpAndSettle();
    expect(find.byKey(const Key('bs-rentang')), findsNothing);
    expect(find.text('Gabungan semua saham'), findsOneWidget);
    expect(find.text('53%'), findsWidgets);
    expect(find.text('Dari 82 titik BUY UNVR, 43 bertahan.'), findsOneWidget);
  });

  testWidgets('tekan tahan dan kursor keluar tidak membuka kartu', (t) async {
    await _pasang(t, titik: [_titik(100)]);
    final g = await t.startGesture(t.getCenter(_tanda(100)));
    await t.pump(const Duration(milliseconds: 400));
    await g.up();
    await t.pumpAndSettle();
    expect(find.text('Gabungan semua saham'), findsNothing);

    final m = await t.createGesture(kind: ui.PointerDeviceKind.mouse);
    await m.addPointer(location: Offset.zero);
    await m.moveTo(t.getCenter(_tanda(100)));
    await m.down(t.getCenter(_tanda(100)));
    await t.pump();
    await m.moveTo(Offset.zero);
    await t.pump();
    expect(find.byKey(const Key('bs-rentang')), findsNothing);
    await m.up();
    await t.pumpAndSettle();
    expect(find.text('Gabungan semua saham'), findsNothing);
    await m.removePointer();
  });

  testWidgets('Enter membuka kartu', (t) async {
    await _pasang(t, titik: [_titik(100)]);
    Focus.of(t.element(find.text('BUY 69%'))).requestFocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.text('Gabungan semua saham'), findsOneWidget);
    await t.tap(find.byKey(const Key('bs-kartu-tutup')));
    await t.pumpAndSettle();
    expect(find.text('Gabungan semua saham'), findsNothing);
  });

  testWidgets('di bawah Rp50 tanpa persen', (t) async {
    await _pasang(
      t,
      titik: [
        _titik(
          100,
          harga: 40,
          nilai: const NilaiPeluang(titikSaham: 30, titikBertahan: 9),
        ),
      ],
    );
    expect(find.text('BUY'), findsOneWidget);
    await t.tap(_tanda(100));
    await t.pumpAndSettle();
    expect(
      find.text('Harga di bawah Rp50, peluang belum bisa dihitung.'),
      findsOneWidget,
    );
    expect(find.textContaining('%'), findsNothing);
  });

  for (final n in [0, 1, 3]) {
    testWidgets('sementara dan kartunya dengan $n potret', (t) async {
      await _pasang(t, titik: const [], sementara: [_sementara()], potret: n);
      expect(find.text('BUY'), findsOneWidget);
      expect(find.textContaining('sementara'), findsNothing);
      expect(
        find.bySemanticsLabel(
          RegExp('BUY sementara, muncul hari ini.*Belum punya persen'),
        ),
        findsOneWidget,
      );
      await t.tap(_tanda(119));
      await t.pumpAndSettle();
      expect(find.text('▲ BUY sementara'), findsOneWidget);
      expect(find.text('keluar sekitar 20.00 WIB'), findsOneWidget);
      expect(
        find.text('Dari 128 titik BUY UNVR, 40 bertahan.'),
        findsOneWidget,
      );
      expect(find.text('2 dari 3, harga 13.38'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('gugur di chart dan kartunya', (t) async {
    await _pasang(t, titik: const [], sementara: [_sementara(gugur: true)]);
    expect(find.text('✕ BUY'), findsOneWidget);
    await t.tap(_tanda(119));
    await t.pumpAndSettle();
    expect(find.text('✕ BUY gugur 10.05'), findsOneWidget);
    expect(find.text('tidak jadi dihitung'), findsOneWidget);
  });

  testWidgets('tanda tidak terpotong di tiga lebar', (t) async {
    for (final lebar in [1080.0, 1280.0, 1920.0]) {
      await _pasang(t, titik: [_titik(30), _titik(119)], lebar: lebar);
      final plot = _scene(lebar).lebarPlot;
      for (final f in [_tanda(30), _tanda(119)]) {
        if (f.evaluate().isEmpty) continue;
        final r = t.getRect(f);
        expect(r.left >= 0 && r.right <= plot + 0.5, true);
      }
      expect(t.takeException(), isNull);
    }
  });

  group('LS: letak tanda sementara', () {
    final sc = _scene(900, _dataHariIni);
    final xHariIni = sc.petaX.xTengah(120 - sc.awal);
    double y(double harga) => sc.petaHarga.y(harga);
    RRect neonHariIni() => RRect.fromRectAndRadius(
      Rect.fromLTRB(
        xHariIni - sc.petaX.lebarBadan / 2 - 3,
        y(_hariIni.high!) - 3,
        xHariIni + sc.petaX.lebarBadan / 2 + 3,
        y(_hariIni.low!) + 3,
      ),
      const Radius.circular(3),
    );
    Finder sell(int i) =>
        find.byKey(Key('bs-tanda-sell-${kunciHari(_semua[i].tradeDate)}'));
    // Kotak tanda ada di kolom [x] dan di sisi luar candle. Jarak persisnya
    // urusan `letakTanda`, yang boleh menggesernya menjauhi candle lain.
    void diKolom(Rect r, double x) =>
        expect(r.left <= x && x <= r.right, true, reason: '$r, x $x');
    void diBawah(Rect r, double low) =>
        expect(r.center.dy, greaterThan(y(low)));
    void diAtas(Rect r, double high) => expect(r.center.dy, lessThan(y(high)));

    // Candle titik (110) sengaja jauh dari kolom hari ini.
    testWidgets('BUY sementara di candle hari ini, di bawah low-nya', (
      t,
    ) async {
      await _pasang(
        t,
        titik: const [],
        sementara: [_sementara(i: 110)],
        data: _dataHariIni,
      );
      final r = t.getRect(_tanda(110));
      diKolom(r, xHariIni);
      diBawah(r, _hariIni.low!);
    });

    testWidgets('SELL sementara di candle hari ini, di atas high-nya', (
      t,
    ) async {
      await _pasang(
        t,
        titik: const [],
        sementara: [_sementara(sisi: SisiTitik.sell, i: 110)],
        data: _dataHariIni,
      );
      final r = t.getRect(sell(110));
      diKolom(r, xHariIni);
      diAtas(r, _hariIni.high!);
    });

    testWidgets('neon hanya di candle hari ini', (t) async {
      await _pasang(
        t,
        titik: const [],
        sementara: [_sementara()],
        data: _dataHariIni,
      );
      final neon = find.byKey(const Key('bs-neon'));
      expect(neon, paints..rrect(rrect: neonHariIni()));
      expect(neon, paintsExactlyCountTimes(#drawRRect, 1));
    });

    testWidgets('tanda baru yang gugur di candle hari ini tanpa neon', (
      t,
    ) async {
      await _pasang(
        t,
        titik: const [],
        sementara: [_sementara(gugur: true, i: 110)],
        data: _dataHariIni,
      );
      final r = t.getRect(_tanda(110));
      diKolom(r, xHariIni);
      diBawah(r, _hariIni.low!);
      expect(find.byKey(const Key('bs-neon')), paintsNothing);
    });

    testWidgets('calon tadi malam dan calon lama gugur tidak berpindah', (
      t,
    ) async {
      await _pasang(
        t,
        titik: [_titik(90), _titik(100)],
        sementara: [_sementara(gugur: true, baru: false, i: 100)],
        data: _dataHariIni,
      );
      for (final i in [90, 100]) {
        final r = t.getRect(_tanda(i));
        expect(r.center.dx, closeTo(sc.petaX.xTengah(i - sc.awal), 1));
        diBawah(r, _semua[i].low!);
      }
    });

    testWidgets('ucapan dan kartu tetap menyebut titiknya', (t) async {
      await _pasang(
        t,
        titik: const [],
        sementara: [_sementara()],
        data: _dataHariIni,
      );
      final titik = _semua.last;
      final harga = formatHargaKode(_kode, titik.low!);
      final tanggal = tanggalSingkat(titik.tradeDate);
      expect(
        find.bySemanticsLabel(
          'BUY sementara, muncul hari ini. Titik $harga, $tanggal. '
          'Belum punya persen. Buka kartu.',
        ),
        findsOneWidget,
      );
      await t.tap(_tanda(119));
      await t.pumpAndSettle();
      expect(find.text('▲ BUY sementara'), findsOneWidget);
      expect(find.textContaining('$harga, $tanggal'), findsWidgets);
    });
  });

  testWidgets('Mati: tidak ada tanda', (t) async {
    await _pasang(t, titik: [_titik(100)], pilihan: PilihanTanda.mati);
    expect(_tanda(100), findsNothing);
  });

  testWidgets('ganti saham menutup kartu', (t) async {
    await _pasang(t, titik: [_titik(100)]);
    final c = ProviderScope.containerOf(t.element(find.byType(LapisanTanda)));
    c.read(sahamTerpilihProvider.notifier).pilih(_kode);
    await t.tap(_tanda(100));
    await t.pumpAndSettle();
    expect(find.text('Gabungan semua saham'), findsOneWidget);
    c.read(sahamTerpilihProvider.notifier).pilih('BBCA');
    await t.pumpAndSettle();
    expect(find.text('Gabungan semua saham'), findsNothing);
  });

  test('pilihan tersimpan', () {
    PilihanTanda? simpan;
    final c = ProviderContainer(
      overrides: [
        simpanPilihanTandaProvider.overrideWithValue((p) => simpan = p),
      ],
    );
    addTearDown(c.dispose);
    expect(c.read(pilihanTandaProvider), PilihanTanda.titikBalik);
    c.read(pilihanTandaProvider.notifier).pilih(PilihanTanda.mati);
    expect(
      (simpan, c.read(pilihanTandaProvider)),
      (PilihanTanda.mati, PilihanTanda.mati),
    );
  });
}
