import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/market_signal.dart';
import 'package:zystock/data/models/ml_cycle.dart';
import 'package:zystock/data/models/ml_model_info.dart';
import 'package:zystock/data/models/ml_prediction.dart';
import 'package:zystock/data/repositories/backfill_repository_contoh.dart';
import 'package:zystock/data/repositories/ml_repository.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/bersama/saham_terpilih.dart';
import 'package:zystock/features/utama/ml/bar_pendorong.dart';
import 'package:zystock/features/utama/ml/panel_ml.dart';
import 'package:zystock/features/utama/ml/tabel_riwayat.dart';

import '../../shell/fake_harga.dart';

const _produksi = 'ml-logit-ta-tb10-2026-11-01';

MlModelInfo _model(String v, {bool aktif = true, int horizon = 10, Map<String, dynamic>? metrics}) =>
    MlModelInfo(
      version: v,
      trainedAt: DateTime.utc(2026, 11, 6),
      horizonDays: horizon,
      isActive: aktif,
      metrics: metrics,
    );

final List<MlModelInfo> _modelBiasa = [
  _model(_produksi),
  _model('ml-ta5-2026-11-06', horizon: 5),
  _model('ml-rev10-2026-11-06'),
  _model('ml-ihsg-tb5-2026-10-31-cand', aktif: false, horizon: 5),
];

MlPrediction _pred({
  DateTime? tanggal,
  double? prob = 0.357,
  double? base = 0.272,
  SinyalMl? sinyal = SinyalMl.peluang,
  DateTime? outcomeDate,
  bool? win,
  double? ret,
  List<MlDriver>? drivers,
}) =>
    MlPrediction(
      ticker: 'BBCA',
      tradeDate: tanggal ?? DateTime.utc(2026, 11, 17),
      modelVersion: _produksi,
      horizonDays: 10,
      probUp: prob,
      baseRate: base,
      signal: sinyal,
      upperPct: 0.0612,
      lowerPct: 0.0581,
      closePrice: 9875,
      createdAt: DateTime.utc(2026, 11, 17, 13, 3),
      outcomeDate: outcomeDate,
      outcomeWin: win,
      outcomeRetNet: ret,
      drivers: drivers ??
          const [
            MlDriver(feature: 'jarak_ma20', value: 0.42, contribution: 0.31),
            MlDriver(feature: 'rsi14', value: 61.5, contribution: -0.22),
            MlDriver(feature: 'vol_rasio', value: 1.3, contribution: 0.1),
            MlDriver(feature: 'macd_hist', value: -0.5, contribution: -0.05),
          ],
    );

class _RepoMl implements MlRepository {
  _RepoMl({
    this.model,
    this.prediksi_,
    this.selesai_,
    this.sinyal_,
  });

  final Future<List<MlModelInfo>> Function()? model;
  final Future<List<MlPrediction>> Function(String kode)? prediksi_;
  final Future<List<MlPrediction>> Function()? selesai_;
  final Future<List<MarketSignal>> Function()? sinyal_;
  final dipanggilPrediksi = <String>[];

  @override
  Future<List<MlModelInfo>> semuaModel() async => (model ?? () async => _modelBiasa)();

  @override
  Future<List<MlModelInfo>> modelAktif() async =>
      [for (final m in await semuaModel()) if (m.isActive == true) m];

  @override
  Future<List<MlPrediction>> prediksi(String ticker,
      {int batas = 30, String? modelVersion}) async {
    dipanggilPrediksi.add(ticker);
    return (prediksi_ ?? (_) async => [_pred()])(ticker);
  }

  @override
  Future<List<MlPrediction>> prediksiSelesai(String modelVersion,
          {int batas = 5000}) async =>
      (selesai_ ?? () async => _selesai(10, 9))();

  @override
  Future<List<MlPrediction>> prediksiKalibrasi(String modelVersion,
          {int batas = 5000}) async =>
      const [];

  @override
  Future<List<MlCycle>> siklus(String ticker) async => const [];

  @override
  Future<List<MarketSignal>> sinyalPasar({int batas = 30}) async =>
      (sinyal_ ?? () async => const <MarketSignal>[])();
}

List<MlPrediction> _selesai(int menang, int kalah) => [
      for (var i = 0; i < menang + kalah; i++)
        _pred(
          outcomeDate: DateTime.utc(2026, 11, 10),
          win: i < menang,
          ret: i < menang ? 0.02 : -0.01,
        ),
    ];

class _Terpilih extends SahamTerpilihNotifier {
  _Terpilih(this._awal);
  final String _awal;
  @override
  String build() => _awal;
}

Future<_RepoMl> _pasang(
  WidgetTester tester, {
  _RepoMl? repo,
  String kode = 'BBCA',
}) async {
  final r = repo ?? _RepoMl();
  tester.view.physicalSize = const Size(1000, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      mlRepositoryProvider.overrideWithValue(r),
      hargaRepositoryProvider.overrideWithValue(const HargaTiruan()),
      backfillRepositoryProvider.overrideWithValue(
        const BackfillRepositoryContoh(),
      ),
      sahamTerpilihProvider.overrideWith(() => _Terpilih(kode)),
    ],
    child: const MaterialApp(
      home: Scaffold(body: SizedBox(width: 560, child: PanelMl())),
    ),
  ));
  return r;
}

Finder _t(String s) => find.textContaining(s);

void main() {
  group('BBCA: skor, base rate, rekam jejak dalam satu panel', () {
    testWidgets('semua unsur wajib tampil dengan angka dari data', (tester) async {
      await _pasang(tester);
      await tester.pumpAndSettle();

      expect(find.text('ML · BBCA'.toUpperCase()), findsOneWidget);
      expect(find.text('MODEL AKTIF'), findsWidgets);
      expect(find.text(_produksi), findsOneWidget);
      expect(_t('Horizon 10 hari bursa · diperbarui 17 Nov 2026'), findsOneWidget);
      expect(
        find.text('Peluang menyentuh batas atas lebih dulu: 0,357 vs base 0,272'),
        findsOneWidget,
      );
      expect(find.text('▲ PELUANG'), findsOneWidget);
      expect(_t('▲ +0,085 dari base'), findsOneWidget);
      expect(find.text('Batas atas +6,12%'), findsOneWidget);
      expect(find.text('Batas bawah −5,81%'), findsOneWidget);
      expect(_t('bukan peluang harga naik'), findsOneWidget);
      expect(find.byType(BarPendorong), findsOneWidget);
      for (final f in ['jarak_ma20', 'rsi14', 'vol_rasio', 'macd_hist']) {
        expect(find.text(f), findsOneWidget, reason: f);
      }
      expect(_t('Rekam jejak live: 10 dari 19 (52,6%).'), findsOneWidget);
      expect(_t('terlalu sedikit'), findsOneWidget);
      expect(find.text('Bukan saran investasi.'), findsOneWidget);
      expect(_t('PREDIKSI SEGAR'), findsOneWidget);
    });

    testWidgets('tidak ada klaim 0,50 netral, CONDONG, atau model akurat',
        (tester) async {
      await _pasang(tester);
      await tester.pumpAndSettle();
      for (final s in ['0,50 = netral', '0.50 = netral', 'skala 0', 'CONDONG', 'akurat', 'AUC', 'GAGAL GATE']) {
        expect(_t(s), findsNothing, reason: s);
      }
    });

    testWidgets('pendorong berarah: ▲ + untuk naik, ▼ − untuk turun', (tester) async {
      await _pasang(tester);
      await tester.pumpAndSettle();
      expect(find.text('▲ +0,31'), findsOneWidget);
      expect(find.text('▼ −0,22'), findsOneWidget);
    });

    testWidgets('memuat: pesan sementara tanpa angka', (tester) async {
      final c = Completer<List<MlPrediction>>();
      await _pasang(tester, repo: _RepoMl(prediksi_: (_) => c.future));
      await tester.pumpAndSettle();
      expect(find.text('Memuat prediksi…'), findsOneWidget);
      expect(_t('vs base'), findsNothing);
      c.complete([_pred()]);
      await tester.pumpAndSettle();
      expect(_t('vs base'), findsOneWidget);
    });
  });

  group('tidak pernah ada skor tanpa base rate', () {
    testWidgets('base rate kosong: skor tidak ditampilkan', (tester) async {
      await _pasang(
        tester,
        repo: _RepoMl(prediksi_: (_) async => [_pred(base: null)]),
      );
      await tester.pumpAndSettle();
      expect(_t('Peluang menyentuh batas atas lebih dulu:'), findsNothing);
      expect(_t('0,357'), findsNothing);
      expect(_t('skor tidak ditampilkan tanpa pembandingnya'), findsOneWidget);
      expect(find.text('▲ PELUANG'), findsNothing);
    });

    testWidgets('setiap kemunculan skor memuat "vs base" (satu widget)',
        (tester) async {
      await _pasang(tester);
      await tester.pumpAndSettle();
      final skor = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data ?? '')
          .where((s) => s.startsWith('Peluang menyentuh batas atas lebih dulu:'));
      expect(skor, isNotEmpty);
      expect(skor.every((s) => s.contains(' vs base ')), isTrue);
    });
  });

  group('keadaan', () {
    testWidgets('kosong: tidak ada prediksi, alasan jelas, tanpa angka',
        (tester) async {
      await _pasang(tester, repo: _RepoMl(prediksi_: (_) async => []));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada prediksi untuk BBCA'), findsOneWidget);
      expect(
        _t('Prediksi muncul setelah proses harian pukul 20.00 WIB'),
        findsOneWidget,
      );
      expect(_t('Aplikasi tidak menebak angkanya'), findsOneWidget);
      expect(_t('vs base'), findsNothing);
      expect(_t('PREDIKSI KOSONG'), findsOneWidget);
      // Rekam jejak dan peringatan tetap ada.
      expect(_t('Rekam jejak live:'), findsOneWidget);
      expect(find.text('Bukan saran investasi.'), findsOneWidget);
    });

    testWidgets('basi: prediksi tertinggal dari ref_date harga', (tester) async {
      await _pasang(
        tester,
        repo: _RepoMl(
          prediksi_: (_) async => [_pred(tanggal: DateTime.utc(2026, 11, 10))],
        ),
      );
      await tester.pumpAndSettle();
      expect(_t('PREDIKSI BASI'), findsOneWidget);
      expect(_t('PREDIKSI SEGAR'), findsNothing);
    });

    testWidgets('galat membaca model: pesan, tanpa skor', (tester) async {
      await _pasang(
        tester,
        repo: _RepoMl(model: () async => throw StateError('putus')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Data ML gagal dibaca'), findsOneWidget);
      expect(find.text('GAGAL DIBACA'), findsOneWidget);
      expect(_t('vs base'), findsNothing);
    });

    testWidgets('galat membaca prediksi: pesan, tanpa skor', (tester) async {
      await _pasang(
        tester,
        repo: _RepoMl(prediksi_: (_) async => throw StateError('putus')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Prediksi gagal dibaca'), findsOneWidget);
      expect(_t('vs base'), findsNothing);
    });

    testWidgets('model produksi tidak ditemukan: tidak menebak model lain',
        (tester) async {
      final repo = _RepoMl(model: () async => [_model('ml-rev10-2026-11-06')]);
      await _pasang(tester, repo: repo);
      await tester.pumpAndSettle();
      expect(find.text('Model produksi tidak ditemukan'), findsOneWidget);
      expect(_t('vs base'), findsNothing);
      expect(repo.dipanggilPrediksi, isEmpty);
    });

    testWidgets('rekam jejak N = 0: "-", bukan 0 dari 0', (tester) async {
      await _pasang(tester, repo: _RepoMl(selesai_: () async => []));
      await tester.pumpAndSettle();
      expect(_t('Rekam jejak live: -.'), findsOneWidget);
      expect(_t('0 dari 0'), findsNothing);
    });

    testWidgets('rekam jejak gagal dibaca: peringatan, skor tetap di layar',
        (tester) async {
      await _pasang(
        tester,
        repo: _RepoMl(selesai_: () async => throw StateError('putus')),
      );
      await tester.pumpAndSettle();
      expect(_t('Rekam jejak live tidak bisa dibaca'), findsOneWidget);
    });

    testWidgets('saham berriwayat kurang (backfill): RIWAYAT PENDEK',
        (tester) async {
      final repo = await _pasang(tester, kode: 'BARU');
      await tester.pumpAndSettle();
      expect(find.text('RIWAYAT PENDEK'), findsOneWidget);
      expect(_t('vs base'), findsNothing);
      expect(repo.dipanggilPrediksi, isEmpty);
    });
  });

  group('IHSG: semua "-" dan keterangan', () {
    testWidgets('market_signal kosong', (tester) async {
      final repo = await _pasang(tester, kode: '^JKSE');
      await tester.pumpAndSettle();
      expect(find.text('ML · IHSG'.toUpperCase()), findsOneWidget);
      expect(find.text('Belum ada model IHSG yang lolos gate'), findsOneWidget);
      expect(find.text('-'), findsNWidgets(4));
      expect(find.text('MODEL: -'), findsOneWidget);
      expect(_t('vs base'), findsNothing);
      expect(find.text('Bukan saran investasi.'), findsOneWidget);
      expect(repo.dipanggilPrediksi, isEmpty);
    });

    testWidgets('market_signal terisi: tidak menampilkan angka tanpa tampilan',
        (tester) async {
      await _pasang(
        tester,
        kode: '^JKSE',
        repo: _RepoMl(
          sinyal_: () async => [
            MarketSignal(tradeDate: DateTime.utc(2026, 11, 17), modelVersion: 'ml-ihsg-x'),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(_t('market_signal berisi 1 baris'), findsOneWidget);
      expect(_t('vs base'), findsNothing);
    });

    testWidgets('galat membaca market_signal', (tester) async {
      await _pasang(
        tester,
        kode: '^JKSE',
        repo: _RepoMl(sinyal_: () async => throw StateError('putus')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Sinyal pasar gagal dibaca'), findsOneWidget);
    });
  });

  group('kandidat dan model lain', () {
    testWidgets('kandidat bertag KANDIDAT dengan keterangan aktivasi manual',
        (tester) async {
      await _pasang(tester);
      await tester.pumpAndSettle();
      expect(find.text('KANDIDAT'), findsOneWidget);
      expect(find.text('ml-ihsg-tb5-2026-10-31-cand'), findsOneWidget);
      expect(find.text('ml-ta5-2026-11-06'), findsOneWidget);
      expect(find.text('Aktivasi kandidat manual lewat repo, bukan dari aplikasi ini.'),
          findsOneWidget);
    });

    testWidgets('ml-rev10: "perkiraan mekanis", tanpa angka AUC', (tester) async {
      await _pasang(tester);
      await tester.pumpAndSettle();
      expect(
        find.text('* perkiraan mekanis dari jalur harga 5 hari, bukan akurasi model'),
        findsOneWidget,
      );
      expect(_t('AUC'), findsNothing);
    });

    testWidgets('metrics.gate ada: "gate: PERLU DICEK", JSON debug, TANPA GAGAL GATE',
        (tester) async {
      await _pasang(
        tester,
        repo: _RepoMl(
          model: () async => [
            _model(_produksi),
            _model('ml-ihsg-tb5-2026-10-31-cand',
                aktif: false,
                metrics: {
                  'gate': {'ok': false, 'alasan': 'x'}
                }),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('gate: PERLU DICEK'), findsOneWidget);
      expect(_t('debug metrics.gate: {"ok":false,"alasan":"x"}'), findsOneWidget);
      expect(_t('GAGAL GATE'), findsNothing);
    });

    testWidgets('tanpa metrics.gate: tidak ada baris gate', (tester) async {
      await _pasang(tester);
      await tester.pumpAndSettle();
      expect(_t('gate:'), findsNothing);
    });
  });

  group('TabelRiwayatPrediksi', () {
    Future<void> tampil(WidgetTester tester, List<MlPrediction> p) =>
        tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: SizedBox(width: 560, child: TabelRiwayatPrediksi(prediksi: p)),
          ),
        ));

    testWidgets('paling banyak 6 baris, header dan keterangan definisi',
        (tester) async {
      final p = [
        for (var i = 0; i < 9; i++)
          _pred(tanggal: DateTime.utc(2026, 11, 17).subtract(Duration(days: i))),
      ];
      await tampil(tester, p);
      expect(find.text('Tanggal'), findsOneWidget);
      expect(find.text('Skor / base'), findsOneWidget);
      expect(find.text('Arah'), findsOneWidget);
      expect(find.text('Hasil 10H'), findsOneWidget);
      expect(find.text('0,357 / 0,272'), findsNWidgets(6));
      expect(_t('menang = hasil bersih setelah biaya 0,4%'), findsOneWidget);
    });

    testWidgets('belum selesai tertulis "berjalan", selesai menang atau kalah',
        (tester) async {
      await tampil(tester, [
        _pred(),
        _pred(
            tanggal: DateTime.utc(2026, 11, 3),
            outcomeDate: DateTime.utc(2026, 11, 17),
            win: true,
            ret: 0.0231),
        _pred(
            tanggal: DateTime.utc(2026, 11, 2),
            outcomeDate: DateTime.utc(2026, 11, 16),
            win: false,
            ret: -0.011),
      ]);
      expect(find.text('berjalan'), findsOneWidget);
      expect(find.text('menang ▲ +2,31%'), findsOneWidget);
      expect(find.text('kalah ▼ −1,10%'), findsOneWidget);
      expect(_t('benar'), findsNothing);
      expect(_t('salah'), findsNothing);
    });

    testWidgets('tanpa prediksi: "-"', (tester) async {
      await tampil(tester, []);
      expect(find.text('-'), findsOneWidget);
    });
  });

  group('BarPendorong', () {
    testWidgets('tanpa data: "-"', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: SizedBox(width: 560, child: BarPendorong(drivers: null))),
      ));
      expect(find.text('-'), findsOneWidget);
      expect(find.text('Pendorong skor (kontribusi log-odds)'), findsOneWidget);
    });

    testWidgets('kontribusi kosong tidak digambar sebagai 0', (tester) async {
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 560,
            child: BarPendorong(drivers: [MlDriver(feature: 'f')]),
          ),
        ),
      ));
      expect(find.text('-'), findsOneWidget);
      expect(find.text('nilai -'), findsOneWidget);
    });
  });
}
