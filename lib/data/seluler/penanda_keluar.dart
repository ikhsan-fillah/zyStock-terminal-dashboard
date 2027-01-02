/// Penanda "sudah keluar akun" yang terbaca isolate latar.
///
/// Keluar akun menaikkan penanda SEBELUM menghapus cache. Pemeriksaan latar
/// membandingkan penanda sebelum dan sesudah menulis; bila berubah, tulisannya
/// dihapus lagi.
library;

import 'dart:io';

/// Angka naik di satu berkas.
class PenandaKeluar {
  /// Membuat penanda di [berkas].
  const PenandaKeluar(this.berkas);

  /// Berkas penanda (di luar folder cache).
  final File berkas;

  /// Nilai sekarang.
  int baca() {
    try {
      return int.parse(berkas.readAsStringSync().trim());
    } on Object {
      return 0;
    }
  }

  /// Menaikkan penanda.
  void naikkan() {
    try {
      berkas.parent.createSync(recursive: true);
      berkas.writeAsStringSync('${baca() + 1}', flush: true);
    } on Object {
      // Gagal menandai tidak boleh menghalangi keluar akun.
    }
  }
}
