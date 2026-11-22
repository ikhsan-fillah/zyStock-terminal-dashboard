/// Log pengambilan berita (`news_fetch_log`), hanya dibaca.
library;

/// Antarmuka log pengambilan berita. Dipakai untuk membedakan "0" (pengambilan
/// berjalan tanpa hasil) dari "-" (hari tidak diambil), aturan d.
abstract interface class LogBeritaRepository {
  /// Tanggal (UTC, tanpa jam) yang tercatat DIAMBIL untuk [kode] dalam [hari]
  /// hari kalender terakhir: ada minimal satu baris log dengan `ok` benar pada
  /// `run_date` itu. Baris dengan `ok` salah saja tidak membuat hari itu
  /// dianggap diambil. Log berbentuk per kode (Google News) dan pasar umum
  /// (CNBC, `ticker` null): kode saham memakai baris kodenya; IHSG
  /// (`^JKSE`) memakai baris `IHSG` atau `ticker` null.
  Future<Set<DateTime>> hariDiambil(String kode, {int hari = 21});
}
