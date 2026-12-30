/// Kondisi jenuh bawah satu saham dari bar chart, dengan memo supaya tidak
/// dihitung ulang tiap kali layar dibangun.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/pemindai/jenuh_bawah.dart';
import '../../../data/models/price_bar.dart';
import '../../utama/chart/data_chart.dart';

/// Memo per daftar bar. Data yang dimuat ulang dihitung lagi, juga bila
/// tanggal dan jumlah barnya sama (harga hari itu bisa dikoreksi).
class MemoJenuhBawah {
  final Expando<HasilJenuh> _isi = Expando();
  int _jumlah = 0;

  /// Banyak hitungan yang dijalankan (untuk tes).
  int get jumlah => _jumlah;

  /// Hasil untuk [bar]; dihitung hanya bila daftar itu belum pernah dihitung.
  HasilJenuh ambil(List<PriceBar> bar) => _isi[bar] ??= _hitung(bar);

  HasilJenuh _hitung(List<PriceBar> bar) {
    _jumlah++;
    return hitungJenuhBawah(bar);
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
  return ref.read(memoJenuhBawahProvider).ambil(data.bar);
}, retry: (_, _) => null);

/// Tab dimatikan. USULAN: app belum punya pengaturan lokal per fitur, jadi ini
/// hanya parameter yang bisa ditimpa (tes), sama dengan Teknikal saham.
final jenuhBawahDimatikanProvider = Provider<bool>((ref) => false);
