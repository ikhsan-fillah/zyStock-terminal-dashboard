import '../models/harga_siang.dart';

/// Harga siang dan peringkat kekuatan (SG1, ST2). Hanya membaca.
///
/// Tabel yang belum ada bukan galat: daftar kosong, dan khusus
/// [putaranSejak] null (status dimatikan, SG6).
abstract interface class HargaSiangRepository {
  /// Putaran sejak [awal], terlama dulu. Null bila tabelnya belum ada.
  Future<List<PutaranSiang>?> putaranSejak(DateTime awal);

  /// Putaran terbaru yang sudah diolah, untuk pemeriksaan berkala (SG3).
  Future<PutaranSiang?> putaranTerakhir();

  /// Harga terakhir semua saham.
  Future<List<HargaSiang>> harga();

  /// Potret [kode] yang waktu harganya sesudah [sesudah], terlama dulu.
  Future<List<PotretSiang>> potret(String kode, {required DateTime sesudah});

  /// `kekuatan_harian` satu saham: tanggal ke peringkat (ST2).
  Future<Map<DateTime, double>> peringkat(String kode);
}
