import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/perubahan.dart';
import '../../../core/teknikal/ringkasan_teknikal.dart';
import '../../../data/models/price_bar.dart';
import '../../../data/repositories/providers.dart';
import '../chart/data_chart.dart';

/// Jumlah bar terakhir per saham untuk tabel Pemindai: cukup untuk MA50 dan
/// MACD, lebih ringan daripada 5 tahun (panduan P9).
const int jumlahBarPemindai = 150;

/// Ringkasan teknikal beserta penanda aksi korporasi dan volume terakhir.
class HasilTeknikal {
  /// Membuat hasil.
  const HasilTeknikal({
    required this.ringkasan,
    this.lonjakan,
    this.tanggalLonjakan,
    this.volumeTerakhirLembar,
  });

  /// Angka teknikal bar terakhir.
  final RingkasanTeknikal ringkasan;

  /// Loncatan tutup > 40% dalam satu tahun terakhir (USULAN Q12), atau null.
  final LonjakanHarga? lonjakan;

  /// Tanggal bar setelah loncatan.
  final DateTime? tanggalLonjakan;

  /// Volume bar terakhir dalam LEMBAR setelah aturan Q10; null bila kosong.
  final int? volumeTerakhirLembar;
}

/// Menghitung [HasilTeknikal] dari [bar] (terlama dulu). Bar tanpa OHLC
/// lengkap dibuang (tidak diisi angka pengganti). Null bila tidak ada bar
/// lengkap sama sekali.
HasilTeknikal? hitungTeknikalDariBar(String kode, List<PriceBar> bar) {
  final lengkap = [
    for (final b in bar)
      if (b.lengkap) b,
  ];
  if (lengkap.isEmpty) return null;
  final tutup = [for (final b in lengkap) b.close!];
  final volume = [for (final b in lengkap) volumeBermakna(kode, b.volume)];
  final lonjakan = cariLonjakanHarga(tutup);
  return HasilTeknikal(
    ringkasan: hitungTeknikal(
      tutup: tutup,
      tinggi: [for (final b in lengkap) b.high!],
      rendah: [for (final b in lengkap) b.low!],
      volume: volume,
    ),
    lonjakan: lonjakan,
    tanggalLonjakan:
        lonjakan == null ? null : lengkap[lonjakan.indeks].tradeDate,
    volumeTerakhirLembar: volume.last,
  );
}

/// Teknikal saham terpilih dari SEMUA bar chart (sampai 1.300), bar dan
/// fungsi yang sama dengan chart, jadi RSI di legenda chart sama dengan panel.
final teknikalProvider =
    Provider.family<AsyncValue<HasilTeknikal?>, String>((ref, kode) {
  return ref
      .watch(dataChartProvider(kode))
      .whenData((d) => hitungTeknikalDariBar(kode, d.bar));
});

/// Bar terakhir untuk Pemindai ([jumlahBarPemindai]). Tanpa pengulangan
/// otomatis.
final barPemindaiProvider = FutureProvider.family<List<PriceBar>, String>(
  (ref, kode) => ref
      .watch(hargaRepositoryProvider)
      .bar(kode, jumlah: jumlahBarPemindai),
  retry: (_, _) => null,
);

/// Teknikal satu baris Pemindai, dihitung dari [jumlahBarPemindai] bar.
final teknikalPemindaiProvider =
    Provider.family<AsyncValue<HasilTeknikal?>, String>((ref, kode) {
  return ref
      .watch(barPemindaiProvider(kode))
      .whenData((bar) => hitungTeknikalDariBar(kode, bar));
});
