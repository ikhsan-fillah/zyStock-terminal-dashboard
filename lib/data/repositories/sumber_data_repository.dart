/// Antarmuka repositori lapis data. Provider hanya bicara ke antarmuka ini,
/// tidak ke Supabase langsung (arsitektur tiga lapis, docs/arsitektur.md).
library;

import '../../core/config/app_config.dart';

/// Repositori paling dasar: menyatakan dari mana data berasal.
///
/// Repositori per fitur (watchlist, harga, ML, berita) ditambahkan di tahap
/// berikutnya mengikuti pola yang sama: satu antarmuka, satu implementasi
/// [live] ke Supabase (hanya membaca), satu implementasi contoh.
abstract interface class SumberDataRepository {
  /// Mode data repositori ini.
  ModeData get mode;
}
