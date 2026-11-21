import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/utama/chart/chart_harga.dart';

/// Repositori tiruan: [aksi] menentukan hasil `bar`.
class _Repo implements HargaRepository {
  _Repo(this.aksi);

  final Future<List<PriceBar>> Function(String kode, int jumlah) aksi;
  int panggilan = 0;

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) {
    panggilan++;
    return aksi(ticker, jumlah);
  }

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async => null;
}

Future<List<PriceBar>> _contoh(String kode, int jumlah) =>
    const HargaRepositoryContoh().bar(kode, jumlah: jumlah);

Future<void> _pasang(
  WidgetTester tester,
  HargaRepository repo, {
  String kode = 'BBCA',
  double lebar = 756,
}) async {
  tester.view.physicalSize = const Size(1440, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [hargaRepositoryProvider.overrideWithValue(repo)],
    child: MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: SizedBox(width: lebar, child: ChartHarga(kode: kode)),
        ),
      ),
    ),
  ));
}

Finder _teksLegenda(String awalan) => find.textContaining(awalan);

void main() {
  group('keadaan chart', () {
    testWidgets('memuat: kerangka, lalu chart setelah data tiba',
        (tester) async {
      final selesai = Completer<List<PriceBar>>();
      await _pasang(tester, _Repo((k, j) => selesai.future));
      expect(find.byType(KerangkaChart), findsOneWidget);
      expect(find.text('Memuat chart…'), findsOneWidget);

      selesai.complete(await _contoh('BBCA', 1300));
      await tester.pumpAndSettle();
      expect(find.byType(KerangkaChart), findsNothing);
      expect(find.byType(IsiChart), findsOneWidget);
    });

    testWidgets('kosong: BELUM ADA RIWAYAT, bukan chart dan bukan angka 0',
        (tester) async {
      await _pasang(tester, _Repo((k, j) async => []), kode: 'ZZZZ');
      await tester.pumpAndSettle();
      expect(find.textContaining('BELUM ADA RIWAYAT'), findsOneWidget);
      expect(find.byType(IsiChart), findsNothing);
    });

    testWidgets('semua bar tanpa OHLC lengkap juga dianggap kosong',
        (tester) async {
      await _pasang(
        tester,
        _Repo((k, j) async =>
            [PriceBar(ticker: 'BBCA', tradeDate: DateTime.utc(2026, 11, 17))]),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('BELUM ADA RIWAYAT'), findsOneWidget);
      expect(find.byType(IsiChart), findsNothing);
    });

    testWidgets('galat: pesan dan tombol coba lagi yang benar-benar mencoba',
        (tester) async {
      var gagal = true;
      final repo = _Repo((k, j) async {
        if (gagal) throw StateError('jaringan putus');
        return _contoh(k, j);
      });
      await _pasang(tester, repo);
      await tester.pumpAndSettle();
      expect(find.text('CHART GAGAL DIMUAT'), findsOneWidget);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.byType(IsiChart), findsNothing);
      // Tidak diulang otomatis: tepat satu permintaan.
      expect(repo.panggilan, 1);

      gagal = false;
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(repo.panggilan, 2);
      expect(find.byType(IsiChart), findsOneWidget);
      expect(find.text('CHART GAGAL DIMUAT'), findsNothing);
    });

    testWidgets('data kurang: garis tidak digambar, legenda "-", ada catatan',
        (tester) async {
      await _pasang(tester, _Repo((k, j) => _contoh(k, 20)));
      await tester.pumpAndSettle();
      expect(find.byType(IsiChart), findsOneWidget);
      // MA20 ada (20 bar), MA50 dan MACD belum.
      expect(_teksLegenda('MA50 -'), findsOneWidget);
      expect(find.textContaining('MACD -  Sinyal -  Hist -'), findsOneWidget);
      expect(
        find.textContaining('Riwayat 20 bar belum cukup untuk MA50, Stoch RSI, MACD'),
        findsOneWidget,
      );
      expect(_teksLegenda('MA20 -'), findsNothing);
    });

    testWidgets('data cukup: tidak ada catatan kurang data', (tester) async {
      await _pasang(tester, _Repo(_contoh));
      await tester.pumpAndSettle();
      expect(find.textContaining('belum cukup untuk'), findsNothing);
      expect(_teksLegenda('MA50 -'), findsNothing);
    });
  });

  group('interaksi', () {
    testWidgets('toolbar: 60H 90H 120H 1Y dan lima indikator', (tester) async {
      await _pasang(tester, _Repo(_contoh));
      await tester.pumpAndSettle();
      for (final t in ['60H', '90H', '120H', '1Y', 'MA20', 'MA50', 'Vol', 'Stoch RSI', 'MACD']) {
        expect(find.text(t), findsOneWidget, reason: t);
      }
    });

    testWidgets('ganti rentang tidak memuat ulang data', (tester) async {
      final repo = _Repo(_contoh);
      final semantik = tester.ensureSemantics();
      await _pasang(tester, repo);
      await tester.pumpAndSettle();
      expect(repo.panggilan, 1);
      expect(find.bySemanticsLabel(RegExp('120 hari bursa terakhir')), findsOneWidget);

      for (final (label, hari) in [('60H', 60), ('90H', 90), ('1Y', 250)]) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel(RegExp('$hari hari bursa terakhir')),
          findsOneWidget,
          reason: label,
        );
      }
      expect(repo.panggilan, 1);
      semantik.dispose();
    });

    testWidgets('toggle indikator menyembunyikan dan menampilkan legendanya',
        (tester) async {
      await _pasang(tester, _Repo(_contoh));
      await tester.pumpAndSettle();
      expect(_teksLegenda('Stoch RSI 14'), findsOneWidget);
      expect(_teksLegenda('MACD'), findsWidgets);

      await tester.tap(find.text('Stoch RSI'));
      await tester.pumpAndSettle();
      expect(_teksLegenda('Stoch RSI 14'), findsNothing);

      await tester.tap(find.text('MA20'));
      await tester.pumpAndSettle();
      expect(_teksLegenda('MA20 '), findsNothing);

      await tester.tap(find.text('Stoch RSI'));
      await tester.pumpAndSettle();
      expect(_teksLegenda('Stoch RSI 14'), findsOneWidget);
    });

    testWidgets('semua indikator mati tetap menggambar tanpa galat',
        (tester) async {
      await _pasang(tester, _Repo(_contoh));
      await tester.pumpAndSettle();
      for (final t in ['MA20', 'MA50', 'Vol', 'Stoch RSI', 'MACD']) {
        await tester.tap(find.text(t));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
      expect(find.byType(IsiChart), findsOneWidget);
    });

    testWidgets('hover mengubah legenda ke bar yang ditunjuk, keluar kembali',
        (tester) async {
      await _pasang(tester, _Repo(_contoh));
      await tester.pumpAndSettle();

      String legendaMa20() => tester
          .widgetList<Text>(_teksLegenda('MA20 '))
          .map((t) => t.data!)
          .single;

      final awal = legendaMa20();
      final area = find.byKey(const ValueKey('area-gambar-chart'));
      final kotak = tester.getRect(area);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      await mouse.moveTo(Offset(kotak.left + 4, kotak.top + 40));
      await tester.pump();
      final kiri = legendaMa20();

      await mouse.moveTo(Offset(kotak.left + 300, kotak.top + 40));
      await tester.pump();
      final tengah = legendaMa20();

      expect(kiri, isNot(tengah), reason: 'bar berbeda, nilai MA20 berbeda');

      await mouse.moveTo(Offset(kotak.left + 1, kotak.bottom + 200));
      await tester.pump();
      expect(legendaMa20(), awal, reason: 'di luar chart kembali ke bar terakhir');
      expect(tester.takeException(), isNull);
    });

    testWidgets('lebar sempit tidak overflow', (tester) async {
      await _pasang(tester, _Repo(_contoh), lebar: 320);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('IHSG dan kode contoh', () {
    testWidgets('IHSG tampil dengan lima indikator', (tester) async {
      await _pasang(tester, _Repo(_contoh), kode: '^JKSE');
      await tester.pumpAndSettle();
      expect(find.byType(IsiChart), findsOneWidget);
      expect(_teksLegenda('MA20 '), findsOneWidget);
      expect(_teksLegenda('MA50 '), findsOneWidget);
      expect(_teksLegenda('Stoch RSI 14'), findsOneWidget);
      expect(_teksLegenda('MACD'), findsWidgets);
    });
  });
}
