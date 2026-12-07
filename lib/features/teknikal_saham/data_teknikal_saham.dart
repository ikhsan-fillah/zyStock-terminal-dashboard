/// Penyedia hasil "Teknikal saham". Membaca bar dari `dataChartProvider` (bar
/// dan fungsi yang sama dengan chart Detail, tanpa kueri baru), lalu
/// menghitung sekali per (kode, tanggal bar terakhir, hari bursa terakhir).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/status/sumber_status.dart';
import '../../data/models/price_bar.dart';
import '../../bersama/data_status.dart';
import '../utama/chart/data_chart.dart';
import 'domain/hitung_teknikal_saham.dart';
import 'domain/model_hasil.dart';

/// Sub tab dimatikan. USULAN (spesifikasi bagian 5): app belum punya
/// mekanisme pengaturan lokal untuk fitur, jadi saklarnya belum dibuat; ini
/// hanya parameter yang bisa ditimpa (tes) dan dibaca halaman.
final teknikalSahamDimatikanProvider = Provider<bool>((ref) => false);

/// Memoisasi hasil per (kode, tanggal bar terakhir, hari bursa terakhir, dan
/// jumlah bar). Bar yang masih berjalan tidak dipakai: bar terakhir dianggap
/// bar akhir hari.
class MemoTeknikalSaham {
  final Map<(String, DateTime?, DateTime, int), HasilTeknikalSaham> _isi = {};

  /// Banyak hasil tersimpan (untuk tes).
  int get jumlah => _isi.length;

  /// Hasil untuk [kode]; dihitung hanya bila kuncinya belum ada.
  HasilTeknikalSaham ambil(
    String kode,
    List<PriceBar> bar,
    DateTime hariBursaTerakhir,
  ) {
    final tanggal = bar.isEmpty ? null : bar.last.tradeDate;
    final kunci = (kode, tanggal, hariBursaTerakhir, bar.length);
    return _isi.putIfAbsent(
      kunci,
      () => hitungTeknikalSaham(kode, bar, hariBursaTerakhir),
    );
  }
}

/// Memo bersama (satu per `ProviderScope`).
final memoTeknikalSahamProvider = Provider<MemoTeknikalSaham>(
  (ref) => MemoTeknikalSaham(),
);

/// Hasil Teknikal saham untuk satu kode.
final hasilTeknikalSahamProvider =
    FutureProvider.family<HasilTeknikalSaham, String>((ref, kode) async {
      final data = await ref.watch(dataChartProvider(kode).future);
      final hariBursa = hariBursaSeharusnya(ref.watch(waktuSekarangProvider));
      return ref
          .read(memoTeknikalSahamProvider)
          .ambil(kode, data.bar, hariBursa);
    }, retry: (_, _) => null);
