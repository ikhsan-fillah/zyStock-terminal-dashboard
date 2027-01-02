import 'log_berita_repository.dart';

/// Contoh: tidak ada log, jadi hari tanpa berita ditulis "-" (tidak bisa
/// dibedakan dari hari yang tidak diambil).
class LogBeritaRepositoryContoh implements LogBeritaRepository {
  /// Membuat repositori contoh.
  const LogBeritaRepositoryContoh();

  @override
  Future<Set<DateTime>> hariDiambil(String kode, {int hari = 21}) async =>
      const {};
}
