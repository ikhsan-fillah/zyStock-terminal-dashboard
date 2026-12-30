import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/analysis_result.dart';
import 'package:zystock/data/models/freshness_row.dart';
import 'package:zystock/data/models/json_helper.dart';
import 'package:zystock/data/models/market_signal.dart';
import 'package:zystock/data/models/ml_cycle.dart';
import 'package:zystock/data/models/ml_model_info.dart';
import 'package:zystock/data/models/ml_prediction.dart';
import 'package:zystock/data/models/news_item.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/models/watchlist_item.dart';

Map<String, dynamic> _muat(String berkas) =>
    jsonDecode(File('test/fixtures/json/$berkas').readAsStringSync())
        as Map<String, dynamic>;

List<Map<String, dynamic>> _baris(Map<String, dynamic> j, String kunci) =>
    (j[kunci] as List).cast<Map<String, dynamic>>();

/// Kolom dari string `select(...)`.
List<String> _kolom(String select) =>
    select.split(',').map((e) => e.trim()).toList();

void main() {
  final lain = _muat('lain.json');

  group('kolomSelect (tanpa select(*), disebut satu per satu)', () {
    final semua = {
      'PriceBar': PriceBar.kolomSelect,
      'FreshnessRow': FreshnessRow.kolomSelect,
      'WatchlistItem': WatchlistItem.kolomSelect,
      'WatchlistItem (cadangan)': WatchlistItem.kolomSelectLama,
      'MlPrediction': MlPrediction.kolomSelect,
      'MlModelInfo': MlModelInfo.kolomSelect,
      'MlCycle': MlCycle.kolomSelect,
      'MarketSignal': MarketSignal.kolomSelect,
      'AnalysisResult': AnalysisResult.kolomSelect,
      'NewsItem': NewsItem.kolomSelect,
    };
    semua.forEach((nama, select) {
      test('$nama tidak memakai * dan tidak membaca params/user_id', () {
        expect(select.contains('*'), isFalse);
        final k = _kolom(select);
        expect(k, isNot(contains('params')));
        expect(k, isNot(contains('user_id')));
        expect(k.toSet().length, k.length, reason: 'tidak ada kolom ganda');
      });
    });
  });

  group('PriceBar', () {
    final baris = _baris(_muat('price_history.json'), 'baris');

    test('angka sebagai int, double, dan String', () {
      final b = PriceBar.fromJson(baris[0]);
      expect(b.ticker, 'BBCA');
      expect(b.tradeDate, DateTime.utc(2026, 11, 17));
      expect(b.open, 9800.0, reason: 'int');
      expect(b.high, 9900.0, reason: 'double');
      expect(b.low, 9750.0, reason: 'String');
      expect(b.close, 9875.5, reason: 'String desimal');
      expect(b.volume, 12345600);
      expect(b.source, 'yahoo');
      expect(b.fetchedAt, DateTime.utc(2026, 11, 17, 13, 5));
      expect(b.lengkap, isTrue);
    });

    test('nilai null tetap null (bukan 0)', () {
      final b = PriceBar.fromJson(baris[1]);
      expect(b.open, isNull);
      expect(b.close, isNull);
      expect(b.volume, isNull);
      expect(b.fetchedAt, isNull);
      expect(b.lengkap, isFalse);
    });

    test(
      'volume 0 pada IHSG tetap 0 (Q10 diputuskan di P9, bukan di model)',
      () {
        final b = PriceBar.fromJson(baris[2]);
        expect(b.ticker, '^JKSE');
        expect(b.volume, 0);
        expect(b.close, 7123.456);
      },
    );

    test('string kosong menjadi null; volume bigint dari String', () {
      final b = PriceBar.fromJson(baris[3]);
      expect(b.open, isNull);
      expect(b.high, isNull);
      expect(b.low, 3000.0);
      expect(b.volume, 98765432100);
    });

    test('kolom ekstra diabaikan', () {
      expect(() => PriceBar.fromJson(baris[0]), returnsNormally);
    });

    test('kolom wajib hilang: galat yang jelas', () {
      final tanpaTanggal = Map<String, dynamic>.of(baris[0])
        ..remove('trade_date');
      expect(
        () => PriceBar.fromJson(tanpaTanggal),
        throwsA(
          isA<ParsingGalat>()
              .having((e) => e.kolom, 'kolom', 'trade_date')
              .having((e) => e.tabel, 'tabel', 'price_history'),
        ),
      );
      final tanpaTicker = Map<String, dynamic>.of(baris[0])..['ticker'] = null;
      expect(
        () => PriceBar.fromJson(tanpaTicker),
        throwsA(isA<ParsingGalat>()),
      );
    });

    test('harga rusak ("abc") melempar, tidak jadi null diam-diam', () {
      final rusak = Map<String, dynamic>.of(baris[0])..['close_price'] = 'abc';
      expect(
        () => PriceBar.fromJson(rusak),
        throwsA(
          isA<ParsingGalat>().having((e) => e.kolom, 'kolom', 'close_price'),
        ),
      );
    });

    test('semua kolom kolomSelect ada pada baris contoh lengkap', () {
      final kunci = baris[0].keys.toSet();
      for (final k in _kolom(PriceBar.kolomSelect)) {
        expect(kunci, contains(k));
      }
    });
  });

  group('FreshnessRow', () {
    final baris = _baris(lain, 'v_price_freshness');

    test('baris segar', () {
      final r = FreshnessRow.fromJson(baris[0]);
      expect(r.ticker, 'BBCA');
      expect(r.isMacro, isFalse);
      expect(r.lastDate, DateTime.utc(2026, 11, 18));
      expect(r.lagDays, 0, reason: '0 sungguhan');
      expect(r.nBars, 1210);
      expect(r.statusPanel, FreshnessStatus.segar);
    });

    test('makro terlambat 1 hari (angka sebagai String) menjadi segar', () {
      final r = FreshnessRow.fromJson(baris[1]);
      expect(r.lagDays, 1);
      expect(r.nBars, 2500);
      expect(r.status, 'terlambat');
      expect(r.statusPanel, FreshnessStatus.segar);
    });

    test('basi', () {
      expect(FreshnessRow.fromJson(baris[2]).statusPanel, FreshnessStatus.basi);
    });

    test('semua kosong: null dan status panel kosong', () {
      final r = FreshnessRow.fromJson(baris[3]);
      expect(r.lagDays, isNull);
      expect(r.nBars, isNull);
      expect(r.status, isNull);
      expect(r.statusPanel, FreshnessStatus.kosong);
    });

    test('ticker wajib', () {
      expect(
        () => FreshnessRow.fromJson({'status': 'segar'}),
        throwsA(isA<ParsingGalat>()),
      );
    });
  });

  group('WatchlistItem', () {
    final baris = _baris(lain, 'watchlist');

    test('baris lengkap; user_id tidak dibaca', () {
      final w = WatchlistItem.fromJson(baris[0]);
      expect(w.id, '11111111-1111-1111-1111-111111111111');
      expect(w.ticker, 'BBCA');
      expect(w.aktif, isTrue);
      expect(w.note, 'inti');
      expect(w.createdAt, DateTime.utc(2026, 10, 1, 2));
    });

    test('id numerik dibaca sebagai teks; tidak aktif', () {
      final w = WatchlistItem.fromJson(baris[1]);
      expect(w.id, '7');
      expect(w.aktif, isFalse);
      expect(w.note, isNull);
    });

    test('kolom opsional hilang: is_active null dianggap tidak aktif', () {
      final w = WatchlistItem.fromJson(baris[2]);
      expect(w.isActive, isNull);
      expect(w.aktif, isFalse);
    });

    test('id dan ticker wajib', () {
      expect(
        () => WatchlistItem.fromJson({'ticker': 'BBCA'}),
        throwsA(isA<ParsingGalat>().having((e) => e.kolom, 'kolom', 'id')),
      );
      expect(
        () => WatchlistItem.fromJson({'id': 1}),
        throwsA(isA<ParsingGalat>().having((e) => e.kolom, 'kolom', 'ticker')),
      );
    });
  });

  group('MlPrediction', () {
    final baris = _baris(_muat('ml_prediction.json'), 'baris');

    test('baris berjalan: outcome_* null, drivers terbaca', () {
      final p = MlPrediction.fromJson(baris[0]);
      expect(p.ticker, 'BBCA');
      expect(p.modelVersion, 'ml-logit-ta-tb10-2026-11-01');
      expect(p.horizonDays, 10);
      expect(p.probUp, 0.31);
      expect(p.baseRate, 0.27, reason: 'String');
      expect(p.selisihDariBase, closeTo(0.04, 1e-12));
      expect(p.signal, SinyalMl.netral);
      expect(p.drivers!.length, 3);
      expect(p.drivers![0].feature, 'rsi14');
      expect(p.drivers![0].contribution, 0.12);
      expect(p.drivers![1].value, 0.04, reason: 'String');
      expect(p.drivers![1].contribution, -0.03);
      expect(p.drivers![2].value, isNull);
      expect(p.selesai, isFalse);
      expect(p.outcomeWin, isNull);
      expect(p.outcomeRetNet, isNull);
    });

    test('baris selesai: outcome_* terisi', () {
      final p = MlPrediction.fromJson(baris[1]);
      expect(p.signal, SinyalMl.peluang);
      expect(p.drivers, isEmpty);
      expect(p.selesai, isTrue);
      expect(p.outcomeDate, DateTime.utc(2026, 11, 17));
      expect(p.outcomeWin, isTrue);
      expect(p.outcomeHitUpper, isFalse);
      expect(p.outcomeRetNet, 0.0196);
    });

    test('hanya kolom wajib: sisanya null', () {
      final p = MlPrediction.fromJson(baris[2]);
      expect(p.probUp, isNull);
      expect(p.selisihDariBase, isNull);
      expect(p.signal, isNull);
      expect(p.drivers, isNull);
    });

    test('sinyal tidak dikenal melempar', () {
      final b = Map<String, dynamic>.of(baris[0])..['signal'] = 'beli';
      expect(
        () => MlPrediction.fromJson(b),
        throwsA(isA<ParsingGalat>().having((e) => e.kolom, 'kolom', 'signal')),
      );
    });

    test('elemen drivers yang bukan objek melempar', () {
      final b = Map<String, dynamic>.of(baris[0])..['drivers'] = [1, 2];
      expect(() => MlPrediction.fromJson(b), throwsA(isA<ParsingGalat>()));
    });

    test('drivers tanpa feature melempar', () {
      final b = Map<String, dynamic>.of(baris[0])
        ..['drivers'] = [
          {'value': 1},
        ];
      expect(() => MlPrediction.fromJson(b), throwsA(isA<ParsingGalat>()));
    });

    test('wajib: ticker, trade_date, model_version', () {
      for (final k in ['ticker', 'trade_date', 'model_version']) {
        final b = Map<String, dynamic>.of(baris[0])..remove(k);
        expect(
          () => MlPrediction.fromJson(b),
          throwsA(isA<ParsingGalat>().having((e) => e.kolom, 'kolom', k)),
          reason: k,
        );
      }
    });
  });

  group('MlModelInfo', () {
    final baris = _baris(lain, 'ml_model');

    test('kolom params dan lainnya diabaikan; metrics terbaca', () {
      final m = MlModelInfo.fromJson(baris[0]);
      expect(m.version, 'ml-logit-ta-tb10-2026-11-01');
      expect(m.isActive, isTrue);
      expect(m.horizonDays, 10);
      expect(m.metrics!.keys, containsAll(['folds', 'backtest', 'gate']));
    });

    test('kandidat tidak aktif dengan metrics null', () {
      final m = MlModelInfo.fromJson(baris[1]);
      expect(m.isActive, isFalse);
      expect(m.metrics, isNull);
      expect(m.trainedAt, isNull);
    });

    test('version wajib', () {
      expect(
        () => MlModelInfo.fromJson({'is_active': true}),
        throwsA(isA<ParsingGalat>()),
      );
    });
  });

  group('MlCycle', () {
    final baris = _baris(lain, 'ml_cycle');

    test('siklus lengkap; rev_prob tidak dimuat', () {
      final c = MlCycle.fromJson(baris[0]);
      expect(c.cycleStart, DateTime.utc(2026, 11, 5));
      expect(c.close0, 9500.0);
      expect(c.signal10, SinyalMl.peluang);
      expect(c.prob5, 0.30, reason: 'String');
      expect(c.signal5, SinyalMl.netral);
      expect(c.revDate, DateTime.utc(2026, 11, 12));
      expect(c.revState, StatusRevisi.atasTersentuh);
    });

    test('model 5 hari boleh null', () {
      final c = MlCycle.fromJson(baris[1]);
      expect(c.model5, isNull);
      expect(c.prob5, isNull);
      expect(c.signal5, isNull);
      expect(c.revState, StatusRevisi.diperbarui);
    });

    test('kolom rev_prob tidak ada di select', () {
      expect(_kolom(MlCycle.kolomSelect), isNot(contains('rev_prob')));
    });

    test('rev_state tidak dikenal melempar; cycle_start wajib', () {
      expect(
        () => MlCycle.fromJson({'cycle_start': '2026-11-05', 'rev_state': 'x'}),
        throwsA(isA<ParsingGalat>()),
      );
      expect(
        () => MlCycle.fromJson({'close0': 1}),
        throwsA(isA<ParsingGalat>()),
      );
    });
  });

  group('MarketSignal', () {
    test('baris terbaca; drivers disimpan mentah', () {
      final m = MarketSignal.fromJson(_baris(lain, 'market_signal')[0]);
      expect(m.tradeDate, DateTime.utc(2026, 11, 17));
      expect(m.probUp, 0.3);
      expect(m.baseDown, 0.22);
      expect(m.drivers, [
        {'apa': 'saja'},
      ]);
      expect(m.note, isNull);
    });

    test('tabel boleh kosong: daftar kosong tidak butuh parsing apa pun', () {
      final kosong = <Map<String, dynamic>>[];
      expect(kosong.map(MarketSignal.fromJson).toList(), isEmpty);
    });

    test('wajib: trade_date dan model_version', () {
      expect(
        () => MarketSignal.fromJson({'model_version': 'x'}),
        throwsA(isA<ParsingGalat>()),
      );
      expect(
        () => MarketSignal.fromJson({'trade_date': '2026-11-17'}),
        throwsA(isA<ParsingGalat>()),
      );
    });
  });

  group('AnalysisResult', () {
    test('baris terbaca; user_id tidak dibaca', () {
      final a = AnalysisResult.fromJson(_baris(lain, 'analysis_result')[0]);
      expect(a.id, 'a-1');
      expect(a.rangeLabel, 'Latest');
      expect(a.technicalNote, 'catatan teknikal otomatis');
      expect(a.brokerNote, isNull);
      expect(a.ruleVersion, 'ml-logit-ta-tb10-2026-11-01');
    });

    test('wajib: id, ticker, trade_date', () {
      expect(
        () => AnalysisResult.fromJson({
          'ticker': 'BBCA',
          'trade_date': '2026-11-17',
        }),
        throwsA(isA<ParsingGalat>()),
      );
    });
  });

  group('NewsItem', () {
    final baris = _baris(lain, 'news_item');

    test('baris lengkap news_item: semua kolom dibaca, kode tanpa news_ticker kosong', () {
      final n = NewsItem.fromJson(baris[0]);
      expect(n.id, '1');
      expect(n.title, 'Judul A');
      expect(n.source, 'CNBC Indonesia');
      expect(n.sentiment, 0.4, reason: 'String');
      expect(n.label, SentimenLabel.positif);
      expect(n.cuplikan, 'Cuplikan A');
      expect(n.ringkasanAi, 'Ringkasan A');
      expect(n.namaModel, 'model-x');
      expect(n.versiPrompt, 'v1-2026-11-21');
      expect(n.kodeSaham, isNull);
      expect(n.kodeTag, isEmpty);
    });

    test(
      'label tak dikenal atau null = belum dinilai (null), bukan netral',
      () {
        expect(NewsItem.fromJson(baris[1]).label, isNull);
        expect(NewsItem.fromJson(baris[1]).sentiment, isNull);
        expect(NewsItem.fromJson(baris[2]).label, isNull);
      },
    );

    test('kode dari news_ticker: IHSG dibedakan, saham didahulukan, semua tag dibawa', () {
      expect(NewsItem.pilihKodeBerita(['IHSG']), '^JKSE');
      expect(NewsItem.pilihKodeBerita(['IHSG', 'BBCA']), 'BBCA');
      expect(NewsItem.pilihKodeBerita(['TLKM', 'BBCA']), 'BBCA');
      expect(NewsItem.pilihKodeBerita(const []), isNull);
      expect(NewsItem.kodeDariTag([' IHSG ', 'BBCA', 'BBCA', '']), [
        'BBCA',
        '^JKSE',
      ]);
      final n = NewsItem.fromJson(
        baris[0],
        kodeSaham: 'BBCA',
        kodeTag: NewsItem.kodeDariTag(['IHSG', 'BBCA']),
      );
      expect(n.menyebut('BBCA'), isTrue);
      expect(n.menyebut('^JKSE'), isTrue);
      expect(n.menyebut('TLKM'), isFalse);
    });

    test('id/url/title wajib', () {
      for (final k in ['id', 'url', 'title']) {
        final x = Map<String, dynamic>.of(baris[0])..remove(k);
        expect(
          () => NewsItem.fromJson(x),
          throwsA(isA<ParsingGalat>()),
          reason: k,
        );
      }
    });

    test('label belumDinilai tersedia untuk berita gagal dinilai', () {
      expect(SentimenLabel.values, contains(SentimenLabel.belumDinilai));
    });
  });
}
