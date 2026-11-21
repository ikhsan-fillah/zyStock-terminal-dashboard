import '../../core/berita/hari_bursa.dart';
import '../../core/status/freshness_status.dart';
import 'json_helper.dart';

/// Satu baris view `v_price_freshness` (baca-saja, `security_invoker`).
///
/// `ref_date` adalah hari bursa terbaru di antara saham IDX. Simbol makro AS
/// wajar `terlambat` 1 hari.
class FreshnessRow {
  /// Membuat baris.
  const FreshnessRow({
    required this.ticker,
    this.isMacro,
    this.lastDate,
    this.refDate,
    this.lagDays,
    this.nBars,
    this.status,
  });

  /// Membaca baris `v_price_freshness`. Wajib: `ticker`.
  factory FreshnessRow.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return FreshnessRow(
      ticker: p.teks('ticker'),
      isMacro: p.boolOpsional('is_macro'),
      lastDate: p.tanggalOpsional('last_date'),
      refDate: p.tanggalOpsional('ref_date'),
      lagDays: p.bulatOpsional('lag_days'),
      nBars: p.bulatOpsional('n_bars'),
      status: p.teksOpsional('status'),
    );
  }

  /// Nama view.
  static const String tabel = 'v_price_freshness';

  /// Kolom untuk `select(...)`.
  static const String kolomSelect =
      'ticker, is_macro, last_date, ref_date, lag_days, n_bars, status';

  /// Kode saham atau simbol makro.
  final String ticker;

  /// Apakah simbol makro.
  final bool? isMacro;

  /// Tanggal bar terakhir.
  final DateTime? lastDate;

  /// Hari bursa acuan.
  final DateTime? refDate;

  /// Ketertinggalan dalam hari.
  final int? lagDays;

  /// Jumlah bar.
  final int? nBars;

  /// Status mentah: `segar` | `terlambat` | `basi`.
  final String? status;

  /// Hari bursa [lastDate] tertinggal dari [refDate] (akhir pekan tidak
  /// dihitung; libur BEI belum, PERLU DICEK). Null bila salah satu tanggal
  /// kosong.
  int? get hariBursaTertinggal => (lastDate == null || refDate == null)
      ? null
      : selisihHariBursa(lastDate!, refDate!);

  /// Status panel menurut pemetaan USULAN di [FreshnessStatus.dariViewHarga].
  FreshnessStatus get statusPanel => FreshnessStatus.dariViewHarga(
        status: status,
        isMacro: isMacro ?? false,
        lagDays: lagDays,
      );
}
