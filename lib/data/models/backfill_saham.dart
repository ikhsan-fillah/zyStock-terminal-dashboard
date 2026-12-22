import 'json_helper.dart';

/// Satu baris `backfill_saham` (baca-saja): catatan percobaan pengambilan
/// riwayat 5 tahun oleh job pg_cron `sapu-backfill-saham` (sql/022).
class BackfillSaham {
  /// Membuat baris.
  const BackfillSaham({
    required this.ticker,
    required this.percobaan,
    this.terakhir,
  });

  /// Membaca baris `backfill_saham`. Wajib: `ticker`, `percobaan`.
  factory BackfillSaham.fromJson(Map<String, dynamic> json) {
    final p = PembacaJson(tabel, json);
    return BackfillSaham(
      ticker: p.teks('ticker'),
      percobaan: p.bulat('percobaan'),
      terakhir: p.waktuOpsional('terakhir'),
    );
  }

  /// Nama tabel.
  static const String tabel = 'backfill_saham';

  /// Kolom untuk `select(...)`.
  static const String kolomSelect = 'ticker, percobaan, terakhir';

  /// Kode saham, 4 huruf besar.
  final String ticker;

  /// Jumlah percobaan sejauh ini (0 sampai 3).
  final int percobaan;

  /// Waktu percobaan terakhir; null bila kolom kosong.
  final DateTime? terakhir;
}
