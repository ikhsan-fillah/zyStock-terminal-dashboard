import '../models/backfill_saham.dart';

/// Status backfill riwayat saham (`backfill_saham`), hanya dibaca. Aplikasi
/// tidak menulis tabel ini; job pg_cron di server yang mengisinya.
abstract interface class BackfillRepository {
  /// Catatan backfill untuk [kode], atau null bila belum ada barisnya (belum
  /// pernah dicoba, atau sudah selesai dan barisnya dibuang server).
  Future<BackfillSaham?> status(String kode);
}
