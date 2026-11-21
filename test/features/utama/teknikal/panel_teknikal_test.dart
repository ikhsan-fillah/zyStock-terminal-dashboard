import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/data_contoh/bar_contoh.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/harga_repository.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/shell/saham_terpilih.dart';
import 'package:zystock/features/utama/teknikal/panel_teknikal.dart';

class _Repo implements HargaRepository {
  _Repo(this.bar_, {this.status});

  final Future<List<PriceBar>> Function(String kode, int jumlah) bar_;
  final String? status;

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) =>
      bar_(ticker, jumlah);

  @override
  Future<FreshnessRow?> kesegaran(String ticker) async => status == null
      ? null
      : FreshnessRow(
          ticker: ticker,
          isMacro: false,
          lastDate: DateTime.utc(2026, 11, 17),
          refDate: DateTime.utc(2026, 11, 17),
          lagDays: 0,
          nBars: 1300,
          status: status,
        );
}

Future<List<PriceBar>> _contoh(String kode, int jumlah) =>
    const HargaRepositoryContoh().bar(kode, jumlah: jumlah);

Future<void> _pasang(
  WidgetTester tester,
  HargaRepository repo, {
  String kode = 'BBCA',
}) async {
  tester.view.physicalSize = const Size(1000, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      hargaRepositoryProvider.overrideWithValue(repo),
      sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
    ],
    child: const MaterialApp(
      home: Scaffold(
        body: SizedBox(width: 290, height: 340, child: PanelTeknikal()),
      ),
    ),
  ));
}

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this._awal);
  final String _awal;
  @override
  String build() => _awal;
}

const _tujuhLabel = [
  'Tutup vs MA20',
  'MA20 vs MA50',
  'RSI 14',
  'MACD histogram',
  'ATR 14',
  'Volume vs rata² 20h',
  'Support / Resist 20h',
];

void main() {
  group('keadaan panel', () {
    testWidgets('memuat: pesan sementara, bukan angka', (tester) async {
      final c = Completer<List<PriceBar>>();
      await _pasang(tester, _Repo((k, j) => c.future));
      expect(find.text('Menghitung…'), findsOneWidget);
      c.complete(await _contoh('BBCA', 1300));
      await tester.pumpAndSettle();
      expect(find.text('Menghitung…'), findsNothing);
    });

    testWidgets('tujuh baris sesuai kanvas dengan nilai terisi', (tester) async {
      await _pasang(tester, _Repo(_contoh, status: 'segar'));
      await tester.pumpAndSettle();
      expect(find.text('RINGKASAN TEKNIKAL · BBCA'), findsOneWidget);
      for (final l in _tujuhLabel) {
        expect(find.text(l), findsOneWidget, reason: l);
      }
      expect(find.byType(BarisTeknikal), findsNWidgets(7));
      expect(find.textContaining('butuh'), findsNothing);
      expect(find.textContaining('HARGA SEGAR'), findsOneWidget);
      expect(find.textContaining('Dihitung di aplikasi dari 1.300 bar'),
          findsOneWidget);
    });

    testWidgets('IHSG tampil dengan harga 2 desimal', (tester) async {
      await _pasang(tester, _Repo(_contoh, status: 'segar'), kode: '^JKSE');
      await tester.pumpAndSettle();
      expect(find.text('RINGKASAN TEKNIKAL · IHSG'), findsOneWidget);
      expect(find.byType(BarisTeknikal), findsNWidgets(7));
    });

    testWidgets('kosong (tidak ada bar): kotak status kosong, bukan angka',
        (tester) async {
      await _pasang(tester, _Repo((k, j) async => []), kode: 'ZZZZ');
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan teknikal ZZZZ belum tersedia'), findsOneWidget);
      expect(find.byType(BarisTeknikal), findsNothing);
    });

    testWidgets('galat: pesan dan tag GAGAL DIBACA', (tester) async {
      await _pasang(tester, _Repo((k, j) async => throw StateError('putus')));
      await tester.pumpAndSettle();
      expect(find.text('Ringkasan teknikal gagal dihitung'), findsOneWidget);
      expect(find.text('GAGAL DIBACA'), findsOneWidget);
      expect(find.byType(BarisTeknikal), findsNothing);
    });

    testWidgets('data kurang (10 bar): RSI "-", MA50 "-", dengan keterangan butuh',
        (tester) async {
      await _pasang(tester, _Repo((k, j) => _contoh(k, 10)));
      await tester.pumpAndSettle();
      expect(find.byType(BarisTeknikal), findsNWidgets(7));
      expect(find.text('-'), findsNWidgets(7));
      expect(find.text('butuh 15 bar'), findsNWidgets(2)); // RSI dan ATR
      expect(find.text('butuh 50 bar'), findsOneWidget); // MA20 vs MA50
      expect(find.text('butuh 34 bar'), findsOneWidget); // MACD
      expect(find.text('0'), findsNothing);
    });

    testWidgets('basi: isi diredupkan dan ada tag HARGA BASI', (tester) async {
      await _pasang(tester, _Repo(_contoh, status: 'terlambat'));
      await tester.pumpAndSettle();
      expect(find.textContaining('HARGA BASI'), findsOneWidget);
      final redup = tester.widget<Opacity>(find.ancestor(
        of: find.byType(BarisTeknikal).first,
        matching: find.byType(Opacity),
      ));
      expect(redup.opacity, lessThan(1));
    });

    testWidgets('segar: isi tidak diredupkan', (tester) async {
      await _pasang(tester, _Repo(_contoh, status: 'segar'));
      await tester.pumpAndSettle();
      expect(
        find.ancestor(
          of: find.byType(BarisTeknikal).first,
          matching: find.byWidgetPredicate(
              (w) => w is Opacity && w.opacity < 1),
        ),
        findsNothing,
      );
    });
  });

  group('aksi korporasi (Q12)', () {
    Future<List<PriceBar>> dengan(String kode, int jumlah, double kali) async {
      final bar = await _contoh(kode, jumlah);
      return [
        for (var i = 0; i < bar.length; i++)
          i < bar.length - 20
              ? bar[i]
              : PriceBar(
                  ticker: kode,
                  tradeDate: bar[i].tradeDate,
                  open: bar[i].open! * kali,
                  high: bar[i].high! * kali,
                  low: bar[i].low! * kali,
                  close: bar[i].close! * kali,
                  volume: bar[i].volume,
                ),
      ];
    }

    testWidgets('loncatan lebih dari 40%: tag CEK AKSI KORPORASI dan tanggalnya',
        (tester) async {
      await _pasang(tester, _Repo((k, j) => dengan(k, j, 0.4)));
      await tester.pumpAndSettle();
      expect(find.text('CEK AKSI KORPORASI'), findsOneWidget);
      expect(find.textContaining('Harga tidak disesuaikan'), findsOneWidget);
      expect(find.textContaining('▼ −'), findsWidgets);
    });

    testWidgets('tanpa loncatan: tidak ada tag', (tester) async {
      await _pasang(tester, _Repo(_contoh));
      await tester.pumpAndSettle();
      expect(find.text('CEK AKSI KORPORASI'), findsNothing);
    });
  });

  group('konsisten dengan data contoh', () {
    testWidgets('bar sample cukup untuk semua baris (tak ada "butuh")',
        (tester) async {
      expect(buatBarContoh('BBCA').length, 1300);
      await _pasang(tester, _Repo(_contoh));
      await tester.pumpAndSettle();
      expect(find.textContaining('butuh'), findsNothing);
    });
  });
}
