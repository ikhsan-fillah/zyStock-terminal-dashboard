/// Satu enum status kesegaran data untuk seluruh panel (CLAUDE.md aturan e).
///
/// Dibuat di P1, dilengkapi di P2 dengan label dan ikon bentuk. Fungsi
/// pemetaan dari `v_price_freshness` ditambahkan di P3.
library;

/// Status kesegaran sebuah panel. Panel baru wajib punya tampilan untuk
/// setiap nilai. Penanda selalu berupa tag teks plus bentuk, bukan warna
/// saja (aturan f).
enum FreshnessStatus {
  /// Data terbaru dan lengkap.
  segar,

  /// Sebagian data ada, sebagian belum.
  sebagian,

  /// Data ada tetapi sudah lewat batas kesegaran. Tabelnya diredupkan,
  /// bukan disembunyikan.
  basi,

  /// Tidak ada data. Ditampilkan sebagai "-", bukan 0.
  kosong,

  /// Sumber data sengaja dimatikan.
  dimatikan;

  /// Label teks Indonesia (huruf kapital) untuk tag.
  String get label => switch (this) {
        FreshnessStatus.segar => 'SEGAR',
        FreshnessStatus.sebagian => 'SEBAGIAN',
        FreshnessStatus.basi => 'BASI',
        FreshnessStatus.kosong => 'KOSONG',
        FreshnessStatus.dimatikan => 'DIMATIKAN',
      };

  /// Ikon bentuk: ● penuh, ◐ separuh, ○ kosong.
  String get ikon => switch (this) {
        FreshnessStatus.segar => '●',
        FreshnessStatus.sebagian => '◐',
        FreshnessStatus.basi => '◐',
        FreshnessStatus.kosong => '○',
        FreshnessStatus.dimatikan => '○',
      };
}
