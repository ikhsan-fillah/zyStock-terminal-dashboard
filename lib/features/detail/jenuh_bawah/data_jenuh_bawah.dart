/// Kondisi jenuh bawah satu saham dari bar chart, dengan memo supaya tidak
/// dihitung ulang tiap kali layar dibangun.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/pemindai/jenuh_bawah.dart';
import '../../../data/models/price_bar.dart';
import '../../utama/chart/data_chart.dart';

/// Memo hasil per (kode, tanggal bar terakhir, jumlah bar).
class MemoJenuhBawah {
  final Map<(String, DateTime?, int), HasilJenuh> _isi = {};

  /// Banyak hasil tersimpan (untuk tes).
  int get jumlah => _isi.length;

  /// Hasil untuk [kode]; dihitung hanya bila kuncinya belum ada.
  HasilJenuh ambil(String kode, List<PriceBar> bar) {
    final tanggal = bar.isEmpty ? null : bar.last.tradeDate;
    return _isi.putIfAbsent((
      kode,
      tanggal,
      bar.length,
    ), () => hitungJenuhBawah(bar));
  }
}

/// Memo bersama (satu per `ProviderScope`).
final memoJenuhBawahProvider = Provider<MemoJenuhBawah>(
  (ref) => MemoJenuhBawah(),
);

/// Hasil jenuh bawah untuk satu kode, dari bar yang sama dengan chart.
final hasilJenuhBawahProvider = FutureProvider.family<HasilJenuh, String>((
  ref,
  kode,
) async {
  final data = await ref.watch(dataChartProvider(kode).future);
  return ref.read(memoJenuhBawahProvider).ambil(kode, data.bar);
}, retry: (_, _) => null);
