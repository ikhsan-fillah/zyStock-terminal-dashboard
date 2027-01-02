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

  /// Memetakan satu baris `v_price_freshness` ke status panel Harga.
  ///
  /// **Pemetaan USULAN** (belum disetujui Ikhsan; docs/fase1/prompt-fase1-build.md
  /// P3 tugas 3). Kolom yang dibaca: `status`, `is_macro`, `lag_days`.
  /// - `'segar'` menjadi [segar].
  /// - `'terlambat'` menjadi [basi] untuk saham IDX; untuk data makro
  ///   ([isMacro] true) dengan [lagDays] <= 1 menjadi [segar].
  /// - `'basi'` menjadi [basi].
  /// - null atau nilai yang tidak dikenal menjadi [kosong]: tidak menebak,
  ///   dan tidak pernah tampil seolah segar.
  static FreshnessStatus dariViewHarga({
    required String? status,
    bool isMacro = false,
    int? lagDays,
  }) {
    switch (status) {
      case 'segar':
        return FreshnessStatus.segar;
      case 'terlambat':
        if (isMacro && lagDays != null && lagDays <= 1) {
          return FreshnessStatus.segar;
        }
        return FreshnessStatus.basi;
      case 'basi':
        return FreshnessStatus.basi;
      default:
        return FreshnessStatus.kosong;
    }
  }

  /// Label teks Indonesia (huruf kapital) untuk tag.
  String get label => switch (this) {
        FreshnessStatus.segar => 'SEGAR',
        FreshnessStatus.sebagian => 'SEBAGIAN',
        FreshnessStatus.basi => 'BASI',
        FreshnessStatus.kosong => 'KOSONG',
        FreshnessStatus.dimatikan => 'DIMATIKAN',
      };

  /// Ikon bentuk: ● penuh, ◐ separuh, ◔ basi (PUTUSAN 7 Des 2026, dibedakan
  /// dari sebagian), ○ kosong.
  String get ikon => switch (this) {
        FreshnessStatus.segar => '●',
        FreshnessStatus.sebagian => '◐',
        FreshnessStatus.basi => '◔',
        FreshnessStatus.kosong => '○',
        FreshnessStatus.dimatikan => '○',
      };
}
