/// Ukuran bentuk dan jarak app HP (kanvas 6 Des 2026).
library;

/// Radius, jarak, dan ukuran sentuh.
abstract final class BentukSeluler {
  /// Radius blok hero.
  static const double radiusHero = 32;

  /// Radius kartu.
  static const double radiusKartu = 24;

  /// Radius elemen di dalam kartu (kolom isian).
  static const double radiusDalam = 16;

  /// Jarak antarbagian.
  static const double antarBagian = 28;

  /// Jarak tepi halaman.
  static const double tepi = 16;

  /// Jarak antar kartu dalam satu bagian.
  static const double antarKartu = 12;

  /// Area sentuh minimum (USULAN, K20 terbuka: kanvas menulis 44 px).
  static const double sentuhMinimum = 48;

  /// Tinggi dock mengambang pada teks normal.
  static const double tinggiDock = 72;

  /// Jarak dock dari bawah layar.
  static const double bawahDock = 18;
}
