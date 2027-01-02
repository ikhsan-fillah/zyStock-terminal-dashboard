// Chat umum (CH8c): kode yang disebut, pertanyaan pasar dan fundamental, serta
// teks data tambahannya.
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/konteks_umum.dart';
import 'package:zystock/core/chat/penyusun_tambahan_chat.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/data/models/fundamental_models.dart';

const _dikenal = {'BBCA', 'BMRI', 'MMIX', 'CUAN', 'BUMI', 'DATA', 'TLKM'};
const _watchlist = {'BBCA', 'MMIX', 'CUAN'};

List<String> _kode(String teks, {String kecuali = 'BBCA'}) => kodeDisebut(
  teks,
  dikenal: _dikenal,
  watchlist: _watchlist,
  kecuali: kecuali,
);

void main() {
  group('kode yang disebut', () {
    test('kode watchlist dikenali dengan huruf apa pun', () {
      expect(_kode('mmix gimana?'), ['MMIX']);
    });

    test('kode di luar watchlist harus huruf besar', () {
      expect(_kode('BMRI gimana?'), ['BMRI']);
      expect(_kode('bmri gimana?'), isEmpty);
    });

    test('kata sehari-hari tidak dianggap kode kecuali huruf besar', () {
      expect(_kode('kapan cuan, datanya bisa dipercaya? data apa'), isEmpty);
      expect(_kode('CUAN sama DATA gimana'), ['CUAN', 'DATA']);
    });

    test('saham yang sedang dibuka tidak diulang, paling banyak tiga', () {
      expect(_kode('BBCA vs MMIX, BMRI, TLKM, BUMI'), ['MMIX', 'BMRI', 'TLKM']);
      expect(_kode('mmix.JK sama MMIX'), ['MMIX']);
    });

    test('kode yang tidak dikenal dilewati', () {
      expect(_kode('ZZZZ gimana? bandingkan'), isEmpty);
    });

    test('IHSG, pasar, dan market menambah IHSG di luar batas tiga', () {
      expect(_kode('ihsg hari ini gimana'), ['^JKSE']);
      expect(_kode('market lagi merah ya'), ['^JKSE']);
      expect(_kode('pasar gimana? MMIX BMRI TLKM'), [
        '^JKSE',
        'MMIX',
        'BMRI',
        'TLKM',
      ]);
      expect(_kode('ihsg gimana', kecuali: '^JKSE'), isEmpty);
    });
  });

  group('jenis pertanyaan', () {
    test('pasar atau watchlist', () {
      for (final t in [
        'saham apa yang lagi menarik?',
        'Saham mana yang kuat hari ini',
        'watchlist-ku gimana',
        'market gimana',
        'ada rekomendasi?',
      ]) {
        expect(tanyaPasar(t), isTrue, reason: t);
      }
      expect(tanyaPasar('support satunya di mana?'), isFalse);
    });

    test('fundamental atau valuasi', () {
      for (final t in [
        'PER-nya berapa',
        'pbv MMIX',
        'sudah murah belum?',
        'labanya naik gak',
        'dividennya kapan',
        'valuasinya mahal?',
        'siapa pemegang sahamnya',
      ]) {
        expect(tanyaFundamental(t), isTrue, reason: t);
      }
      for (final t in ['harga per lembar', 'support 1 di mana', 'pertama']) {
        expect(tanyaFundamental(t), isFalse, reason: t);
      }
    });
  });

  group('ringkasan watchlist', () {
    test('satu baris per saham; yang tidak ada ditulis "-"', () {
      final teks = susunRingkasanWatchlist(
        ['MMIX', 'BBCA'],
        [
          BarisPemindai(
            kode: 'BBCA',
            tanggal: DateTime(2026, 12, 23),
            tutup: 8000,
            ubahPct: 1.25,
            vsMa20Pct: -2.5,
            vsMa50Pct: 0,
            stochK: 12.5,
            volumeRasio: 0.4,
            sinyal: const SinyalSaham(
              label: LabelSinyal.turun,
              skor: -4,
              maks: 6,
            ),
          ),
        ],
      );
      expect(teks, contains('# Ringkasan watchlist (2 saham)'));
      expect(
        teks,
        contains(
          'BBCA | 2026-12-23 | 8.000 | +1,25% | −2,50% | 0,00% | 12,5 | 0,40 | '
          'TURUN −4/6',
        ),
      );
      expect(teks, contains('MMIX | - | - | - | - | - | - | - | -'));
    });

    test('watchlist kosong ditulis "-"', () {
      expect(susunRingkasanWatchlist([], []), contains('\n-'));
    });
  });

  group('fundamental', () {
    test('rasio dihitung dari penutupan; yang tidak ada ditulis "-"', () {
      final teks = susunFundamentalChat(
        'BBCA',
        const DataFundamental(
          snapshot: FundamentalSnapshot(
            ticker: 'BBCA',
            periodeKode: '2026-Q3',
            epsTtm: 400,
            nilaiBukuPerSaham: 2000,
            dividenTtm: 0,
            roeTtm: 0.2,
            source: 'stockbit',
          ),
          kuartal: [KuartalLaba(periodeKode: '2026-Q3', labaBersih: 1000000)],
        ),
        tutup: 8000,
      );
      expect(teks, contains('# Fundamental BBCA'));
      expect(teks, contains('PER 20,00'));
      expect(teks, contains('PBV 4,00'));
      expect(teks, contains('ROE 20,00%'));
      expect(teks, contains('yield dividen 0,00%'));
      expect(teks, contains('DER -'));
      expect(teks, contains('2026-Q3: laba bersih 1.000.000, pendapatan -'));
    });

    test('tanpa data sama sekali', () {
      expect(
        susunFundamentalChat('MMIX', DataFundamental.kosong, tutup: null),
        contains('Data fundamental MMIX belum ada: -.'),
      );
    });
  });
}
