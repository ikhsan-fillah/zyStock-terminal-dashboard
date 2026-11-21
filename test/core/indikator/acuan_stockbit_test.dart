import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/indikator/indikator.dart';

/// Membandingkan MACD 12/26/9 fungsi P3 dengan nilai terminal Stockbit (BBCA).
///
/// Masukan: `test/fixtures/harga_bbca.json` (penutupan `price_history`, 1 Nov
/// 2021 sampai 17 Nov 2026, tanpa penyesuaian apa pun). Acuan:
/// `test/fixtures/acuan_stockbit.json`, dibulatkan Stockbit ke 2 desimal.
///
/// Toleransi 0,005 = setengah satuan desimal terakhir acuan. Itu batas
/// pembulatan, bukan pelonggaran: selisih lebih besar berarti rumus atau data
/// berbeda. Jangan dinaikkan tanpa bukti penyebabnya.
void main() {
  const toleransi = 0.005;

  List<Map<String, dynamic>> muat(String berkas) =>
      (jsonDecode(File(berkas).readAsStringSync()) as List)
          .cast<Map<String, dynamic>>();

  // Dimuat saat main berjalan karena daftar acuan menentukan uji yang dibuat.
  final harga = muat('test/fixtures/harga_bbca.json');
  final acuan = muat('test/fixtures/acuan_stockbit.json');
  final hasil = macd([
    for (final e in harga) double.parse(e['close_price'] as String),
  ]);

  int indeks(String tanggal) =>
      harga.indexWhere((e) => e['trade_date'] == tanggal);

  test('riwayat cukup panjang dan berakhir di tanggal acuan terakhir', () {
    expect(harga.length, greaterThan(1000));
    expect(harga.last['trade_date'], '2026-11-17');
  });

  test('penutupan Stockbit sama dengan price_history bila ada', () {
    var dicek = 0;
    for (final a in acuan) {
      final tutup = a['close_price'] as String?;
      if (tutup == null) continue;
      final i = indeks(a['trade_date'] as String);
      expect(i, isNonNegative, reason: a['trade_date'] as String);
      expect(
        double.parse(harga[i]['close_price'] as String),
        double.parse(tutup),
        reason: 'tutup ${a['trade_date']}',
      );
      dicek++;
    }
    expect(dicek, greaterThanOrEqualTo(3));
  });

  group('MACD BBCA cocok dengan Stockbit (selisih <= 0,005)', () {
    for (final a in acuan) {
      final tanggal = a['trade_date'] as String;
      test(tanggal, () {
        final i = indeks(tanggal);
        expect(i, isNonNegative);
        void cocok(String nama, double? aktual, String harapan) {
          expect(aktual, isNotNull, reason: '$nama $tanggal');
          expect(
            (aktual! - double.parse(harapan)).abs(),
            lessThanOrEqualTo(toleransi + 1e-9),
            reason: '$nama $tanggal: $aktual vs $harapan',
          );
        }

        cocok('macd_line', hasil.garis[i], a['macd_line'] as String);
        cocok('macd_signal', hasil.sinyal[i], a['macd_signal'] as String);
        cocok('macd_hist', hasil.histogram[i], a['macd_hist'] as String);
      });
    }
  });
}
