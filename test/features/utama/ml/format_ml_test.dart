import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/ml/rekam_jejak.dart';
import 'package:zystock/data/models/ml_model_info.dart';
import 'package:zystock/data/models/ml_prediction.dart';
import 'package:zystock/features/utama/ml/data_ml.dart';
import 'package:zystock/features/utama/ml/format_ml.dart';
import 'package:zystock/ui/komponen/zy_change_text.dart';
import 'package:zystock/ui/tema/zy_colors.dart';

MlPrediction _p({
  DateTime? outcomeDate,
  bool? win,
  double? ret,
  double? prob = 0.357,
  double? base = 0.272,
}) =>
    MlPrediction(
      ticker: 'BBCA',
      tradeDate: DateTime.utc(2026, 11, 3),
      modelVersion: 'ml-logit-ta-tb10-2026-11-01',
      probUp: prob,
      baseRate: base,
      outcomeDate: outcomeDate,
      outcomeWin: win,
      outcomeRetNet: ret,
    );

void main() {
  group('teksSkor: skor SELALU bersama base rate', () {
    test('kalimat sesuai kontrak, angka dari data', () {
      expect(
        teksSkor(0.357, 0.272),
        'Peluang menyentuh batas atas lebih dulu: 0,357 vs base 0,272',
      );
      expect(teksSkor(0.5, 0.27)!.contains('0,500'), isTrue);
    });

    test('base rate kosong: skor tidak ditampilkan (null)', () {
      expect(teksSkor(0.357, null), isNull);
      expect(teksSkor(null, 0.272), isNull);
      expect(teksSkor(null, null), isNull);
    });

    test('tidak ada klaim "peluang naik" dan tidak ada garis 0,50', () {
      final t = teksSkor(0.357, 0.272)!;
      expect(t.toLowerCase().contains('naik'), isFalse);
      expect(t.contains('0,50'), isFalse);
    });
  });

  group('teksSelisihBase', () {
    test('di atas base: ▲ +', () {
      expect(teksSelisihBase(0.357, 0.272), '▲ +0,085 dari base');
    });
    test('di bawah base: ▼ dengan minus sebenarnya', () {
      expect(teksSelisihBase(0.2, 0.272), '▼ −0,072 dari base');
    });
    test('sama: ◆', () => expect(teksSelisihBase(0.272, 0.272), '◆ sama dengan base'));
    test('kosong: null', () => expect(teksSelisihBase(null, 0.272), isNull));
  });

  group('labelSinyal: simbol dan kata, bukan warna saja', () {
    test('peluang ▲, netral ◆, risiko ▼, kosong "-"', () {
      expect(labelSinyal(SinyalMl.peluang).teks, '▲ PELUANG');
      expect(labelSinyal(SinyalMl.netral).teks, '◆ NETRAL');
      expect(labelSinyal(SinyalMl.risiko).teks, '▼ RISIKO');
      expect(labelSinyal(null).teks, '-');
    });
    test('tidak memakai istilah kanvas "CONDONG NAIK/TURUN"', () {
      for (final s in [...SinyalMl.values, null]) {
        final t = labelSinyal(s);
        expect('${t.teks} ${t.arti}'.contains('CONDONG'), isFalse);
      }
    });
    test('arti merujuk base rate, bukan 0,5', () {
      for (final s in SinyalMl.values) {
        expect(labelSinyal(s).arti.contains('base rate'), isTrue);
      }
    });
  });

  group('batas atas dan bawah', () {
    test('persen dari pecahan; atas +, bawah − (U+2212)', () {
      expect(teksBatasAtas(0.0612), '+6,12%');
      expect(teksBatasBawah(0.0581), '−5,81%');
    });
    test('tanda lower_pct di database tidak mengubah tampilan (PERLU DICEK)', () {
      expect(teksBatasBawah(-0.0581), teksBatasBawah(0.0581));
    });
    test('kosong menjadi "-"', () {
      expect(teksBatasAtas(null), '-');
      expect(teksBatasBawah(null), '-');
    });
  });

  group('hasil 10H', () {
    test('belum selesai: "berjalan", bukan menang atau kalah', () {
      final h = hasil10H(_p());
      expect(h.kata, 'berjalan');
      expect(h.teks, 'berjalan');
      expect(h.arah, ZyArah.kosong);
    });

    test('menang dengan hasil bersih bertanda', () {
      final h = hasil10H(_p(outcomeDate: DateTime.utc(2026, 11, 17), win: true, ret: 0.0231));
      expect(h.kata, 'menang');
      expect(h.teks, 'menang ▲ +2,31%');
      expect(h.arah, ZyArah.naik);
    });

    test('kalah dengan minus sebenarnya', () {
      final h = hasil10H(_p(outcomeDate: DateTime.utc(2026, 11, 17), win: false, ret: -0.011));
      expect(h.teks, 'kalah ▼ −1,10%');
    });

    test('selesai tetapi outcome_win kosong: "-"', () {
      expect(hasil10H(_p(outcomeDate: DateTime.utc(2026, 11, 17))).teks, '-');
    });
  });

  group('teksRekamJejak: dihitung dari data, bukan angka tetap', () {
    RekamJejak rj(int menang, int kalah) => hitungRekamJejak(
        [...List.filled(menang, true), ...List.filled(kalah, false)]);

    test('kalimat mengikuti input (10 dari 19)', () {
      final t = teksRekamJejak(rj(10, 9));
      expect(t, startsWith('Rekam jejak live: 10 dari 19 (52,6%).'));
      expect(t, contains('Interval 95% sekitar 32–73%'));
      expect(t, contains('belum bisa disimpulkan model ini lebih baik dari tebakan'));
    });

    test('kalimat berubah bila datanya berubah (bukan "8 dari 15" tetap)', () {
      final t = teksRekamJejak(rj(8, 7));
      expect(t, startsWith('Rekam jejak live: 8 dari 15 (53,3%).'));
      expect(teksRekamJejak(rj(10, 9)) == t, isFalse);
    });

    test('N di bawah 30: ada kata "terlalu sedikit"', () {
      expect(teksRekamJejak(rj(10, 9)), contains('terlalu sedikit'));
    });

    test('N sama dengan atau di atas 30: tanpa "terlalu sedikit"', () {
      expect(teksRekamJejak(rj(16, 14)), isNot(contains('terlalu sedikit')));
    });

    test('N = 0: "-", bukan 0%', () {
      final t = teksRekamJejak(rj(0, 0));
      expect(t, startsWith('Rekam jejak live: -.'));
      expect(t.contains('0%'), isFalse);
      expect(t.contains('0 dari 0'), isFalse);
    });

    test('interval yang tidak mencakup 50% tidak diklaim "tidak bisa disimpulkan"',
        () {
      final t = teksRekamJejak(rj(95, 5));
      expect(t, contains('tidak mencakup 50%'));
      expect(t, isNot(contains('lebih baik dari tebakan')));
      expect(t, isNot(contains('model akurat')));
    });

    test('tidak pernah mengklaim model akurat atau andal', () {
      for (final (m, k) in [(10, 9), (95, 5), (0, 0), (1, 0)]) {
        final t = teksRekamJejak(rj(m, k)).toLowerCase();
        expect(t.contains('akurat'), isFalse);
        expect(t.contains('andal'), isFalse);
      }
    });
  });

  group('kelompokkanModel', () {
    MlModelInfo m(String v, {bool? aktif}) =>
        MlModelInfo(version: v, isActive: aktif, horizonDays: 10);

    test('produksi, model aktif lain, dan kandidat dipisah', () {
      final k = kelompokkanModel([
        m('ml-logit-ta-tb10-2026-11-01', aktif: true),
        m('ml-ta5-2026-11-06', aktif: true),
        m('ml-rev10-2026-11-06', aktif: true),
        m('ml-ihsg-tb5-2026-10-31-cand', aktif: false),
        m('ml-logit-ta-tb10-2026-11-20-cand', aktif: false),
      ]);
      expect(k.produksi!.version, 'ml-logit-ta-tb10-2026-11-01');
      expect(k.lainAktif.map((e) => e.version),
          ['ml-ta5-2026-11-06', 'ml-rev10-2026-11-06']);
      expect(k.kandidat.map((e) => e.version),
          ['ml-ihsg-tb5-2026-10-31-cand', 'ml-logit-ta-tb10-2026-11-20-cand']);
    });

    test('is_active null dianggap tidak aktif (kandidat), tidak ditebak aktif',
        () {
      final k = kelompokkanModel([m('ml-ta5-2026-11-06')]);
      expect(k.produksi, isNull);
      expect(k.kandidat, hasLength(1));
    });

    test('tanpa model produksi: produksi null', () {
      expect(kelompokkanModel([m('ml-ta5-2026-11-06', aktif: true)]).produksi, isNull);
    });
  });

  test('teks bukan saran dan warna sinyal netral memakai warna redup', () {
    expect(teksBukanSaran, 'Bukan saran investasi.');
    expect(labelSinyal(SinyalMl.netral).warna, ZyColors.dim);
  });
}
