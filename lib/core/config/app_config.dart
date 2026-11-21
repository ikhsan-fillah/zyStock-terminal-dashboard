/// Konfigurasi aplikasi dari `--dart-define-from-file=env/app.json`.
///
/// Nilai masuk saat kompilasi lewat `String.fromEnvironment`. Hanya kunci
/// publishable yang boleh ada di sini (CLAUDE.md aturan c). Nilai kunci TIDAK
/// PERNAH dicetak ke log, ke layar galat, maupun ke `toString()`.
library;

/// Sumber data yang dipakai aplikasi.
enum ModeData {
  /// Membaca Supabase (butuh `SUPABASE_URL` dan `SUPABASE_PUBLISHABLE_KEY`).
  live,

  /// Data contoh lokal, tanpa jaringan.
  sample;

  /// Teks untuk ditampilkan di antarmuka.
  String get label => switch (this) {
        ModeData.live => 'live',
        ModeData.sample => 'sample',
      };

  /// Mengurai nilai `DATA_MODE`. Kosong berarti [live]. Nilai tak dikenal
  /// menghasilkan `null` agar dilaporkan sebagai masalah konfigurasi.
  static ModeData? urai(String mentah) => switch (mentah.trim().toLowerCase()) {
        '' || 'live' => ModeData.live,
        'sample' => ModeData.sample,
        _ => null,
      };
}

/// Konfigurasi hasil baca lingkungan kompilasi.
class AppConfig {
  /// Membuat konfigurasi dari nilai mentah (dipakai uji dan [dariLingkungan]).
  const AppConfig({
    required this.supabaseUrl,
    required this.supabasePublishableKey,
    required this.modeMentah,
  });

  /// Membaca nilai yang di-define saat kompilasi.
  factory AppConfig.dariLingkungan() => const AppConfig(
        supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
        supabasePublishableKey:
            String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
        modeMentah: String.fromEnvironment('DATA_MODE'),
      );

  /// URL proyek Supabase. Kosong jika belum diisi.
  final String supabaseUrl;

  /// Kunci publishable. Kosong jika belum diisi. Jangan dicetak.
  final String supabasePublishableKey;

  /// Nilai mentah `DATA_MODE` (kosong berarti live).
  final String modeMentah;

  /// Mode data hasil urai, atau `null` bila `DATA_MODE` tidak dikenal.
  ModeData? get mode => ModeData.urai(modeMentah);

  /// Daftar masalah konfigurasi. Hanya memuat NAMA variabel, tidak pernah
  /// nilainya. Kosong berarti konfigurasi siap dipakai.
  ///
  /// Mode sample tidak menyentuh jaringan sehingga tidak butuh kunci Supabase.
  List<String> get masalah {
    final modeTerurai = mode;
    if (modeTerurai == null) {
      return const ['DATA_MODE (nilai harus "live" atau "sample")'];
    }
    if (modeTerurai == ModeData.sample) return const [];
    return [
      if (supabaseUrl.trim().isEmpty) 'SUPABASE_URL',
      if (supabasePublishableKey.trim().isEmpty) 'SUPABASE_PUBLISHABLE_KEY',
    ];
  }

  /// Apakah konfigurasi siap dipakai.
  bool get siap => masalah.isEmpty;

  @override
  String toString() =>
      'AppConfig(mode: ${mode?.label ?? 'tidak dikenal'}, siap: $siap)';
}
