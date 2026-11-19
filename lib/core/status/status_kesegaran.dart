/// Satu enum status kesegaran data untuk seluruh panel (CLAUDE.md aturan e).
library;

/// Status kesegaran sebuah panel. Panel baru wajib punya tampilan untuk
/// setiap nilai. Penanda selalu berupa tag teks, bukan warna saja (aturan f).
enum StatusKesegaran {
  /// Data terbaru dan lengkap.
  segar,

  /// Sebagian data ada, sebagian belum.
  sebagian,

  /// Data ada tetapi sudah lewat batas kesegaran.
  basi,

  /// Tidak ada data. Ditampilkan sebagai "-", bukan 0.
  kosong,

  /// Sumber data sengaja dimatikan.
  dimatikan;

  /// Teks tag untuk ditampilkan di antarmuka.
  String get tag => switch (this) {
        StatusKesegaran.segar => 'SEGAR',
        StatusKesegaran.sebagian => 'SEBAGIAN',
        StatusKesegaran.basi => 'BASI',
        StatusKesegaran.kosong => 'KOSONG',
        StatusKesegaran.dimatikan => 'DIMATIKAN',
      };
}
