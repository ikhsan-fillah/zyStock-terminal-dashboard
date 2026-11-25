import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/data/repositories/kategori_broker_repository_live.dart';

/// Baris nyata v_broker_kategori untuk BBCA, 23 Nov 2026: tiap rentang baru
/// terisi 1 hari (20 Nov), jadi huruf tidak boleh dibaca sebagai tren.
const _bbca = <String, dynamic>{
  'ticker': 'BBCA',
  'big': 'DDD',
  'ritel': 'AAA',
  'n_terisi_7d': 1,
  'n_bursa_7d': 5,
  'n_terisi_1m': 1,
  'n_bursa_1m': 24,
  'n_terisi_3m': 1,
  'n_bursa_3m': 66,
  'lengkap_7d_1m': false,
};

void main() {
  group('KategoriBrokerRepositoryLive.susun', () {
    test('baris nyata: huruf dibaca, ketersediaan "n dari N hari terisi"', () {
      final k = KategoriBrokerRepositoryLive.susun([_bbca])['BBCA']!;
      expect(k.big.kode, 'DDD');
      expect(k.ritel.kode, 'AAA');
      expect(k.cukup, isFalse);
      expect(
        k.ketersediaan!.teks,
        '7D 1 dari 5 hari terisi · 1M 1 dari 24 hari terisi · '
        '3M 1 dari 66 hari terisi',
      );
    });

    test('lengkap_7d_1m true: cukup; null: belum cukup', () {
      expect(
        KategoriBrokerRepositoryLive.susun([
          {..._bbca, 'lengkap_7d_1m': true},
        ])['BBCA']!.cukup,
        isTrue,
      );
      expect(
        KategoriBrokerRepositoryLive.susun([
          {..._bbca, 'lengkap_7d_1m': null},
        ])['BBCA']!.cukup,
        isFalse,
      );
    });

    test('huruf rusak atau tanpa ticker tidak ditebak', () {
      final peta = KategoriBrokerRepositoryLive.susun([
        {..._bbca, 'big': 'AD', 'ritel': null},
        {..._bbca, 'ticker': null},
      ]);
      expect(peta.keys, ['BBCA']);
      expect(peta['BBCA']!.big.adaIsi, isFalse);
      expect(peta['BBCA']!.ritel.adaIsi, isFalse);
    });

    test('hari terisi null ditulis "-", bukan 0', () {
      final k = KategoriBrokerRepositoryLive.susun([
        {..._bbca, 'n_terisi_7d': null, 'n_bursa_7d': null},
      ])['BBCA']!;
      expect(k.ketersediaan!.teksRentang.first, '7D -');
    });
  });

  group('kategori hanya tampil bila hari terisi cukup', () {
    final belum = KategoriBrokerRepositoryLive.susun([_bbca])['BBCA']!;
    final cukup = KategoriBrokerRepositoryLive.susun([
      {..._bbca, 'lengkap_7d_1m': true},
    ])['BBCA']!;

    test('Pemindai: belum cukup -> null ("-"); cukup -> huruf', () {
      expect(
        BarisPemindai(kode: 'BBCA', adaB: true, kategori: belum).kategoriTampil,
        isNull,
      );
      expect(
        BarisPemindai(kode: 'BBCA', adaB: true, kategori: cukup).kategoriTampil,
        isNotNull,
      );
      expect(
        BarisPemindai(
          kode: 'BBCA',
          adaB: false,
          kategori: cukup,
        ).kategoriTampil,
        isNull,
      );
    });
  });
}
