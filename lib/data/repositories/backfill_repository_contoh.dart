import '../models/backfill_saham.dart';
import 'backfill_repository.dart';
import 'harga_repository_contoh.dart';

/// Contoh: dua kode uji sudah habis percobaannya ([kodeTanpaDataContoh] tanpa
/// bar, [kodeBaruContoh] dengan riwayat pendek); kode lain belum ada barisnya.
class BackfillRepositoryContoh implements BackfillRepository {
  /// Membuat repositori contoh.
  const BackfillRepositoryContoh();

  @override
  Future<BackfillSaham?> status(String kode) async =>
      (kode == kodeTanpaDataContoh || kode == kodeBaruContoh)
      ? BackfillSaham(ticker: kode, percobaan: 3)
      : null;
}
