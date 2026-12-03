/// Istilah analisa swing yang dipakai bersama: hasil, bias, sumber argumen,
/// dan tingkat keyakinan. Murni Dart.
///
/// Nilai-nilainya mengikuti Lampiran C.10 di panduan. Skema penyimpanannya
/// belum ada di database (Q6, permintaan-skema B1), jadi tipe ini hanya diisi
/// oleh implementasi contoh.
library;

/// Hasil akhir sebuah analisa swing (Lampiran C.10).
///
/// **Definisi hasil adalah USULAN** (Q6 belum diputuskan); lihat
/// `evaluasiHasil`.
enum HasilSwing {
  /// Belum selesai (masih berjalan, atau hasilnya belum tercatat).
  berjalan('BERJALAN', '●'),

  /// TP1 tercapai.
  tp1('TP1 TERCAPAI', '✓'),

  /// TP2 tercapai.
  tp2('TP2 TERCAPAI', '✓'),

  /// Cut loss (SL tersentuh).
  cutLoss('CUT LOSS', '✗'),

  /// Sideways (kedaluwarsa tanpa menyentuh level).
  sideways('SIDEWAYS', '◆');

  const HasilSwing(this.label, this.simbol);

  /// Label tag (huruf kapital).
  final String label;

  /// Simbol bentuk di depan label, supaya warna bukan satu-satunya penanda.
  final String simbol;

  /// Apakah analisa sudah selesai. Hanya yang selesai dihitung di donat.
  bool get selesai => this != HasilSwing.berjalan;
}

/// Bias analisa (Lampiran C.10).
enum BiasSwing {
  /// Bias naik.
  naik('BIAS NAIK', '▲'),

  /// Belum ada konfirmasi.
  menungguKonfirmasi('MENUNGGU KONFIRMASI', '◆');

  const BiasSwing(this.label, this.simbol);

  /// Label tag (huruf kapital).
  final String label;

  /// Simbol bentuk.
  final String simbol;
}

/// Arah tren analisa: kolom `arah` di `swing_analisa` (keputusan Ikhsan 3 Des
/// 2026, menggantikan bias di judul "Keputusan Claude").
///
/// `sideways` di sini adalah ARAH TREN. Jangan dicampur dengan
/// [HasilSwing.sideways], yaitu hasil sebuah analisa yang kedaluwarsa.
enum ArahSwing {
  /// Tren naik.
  naik('UP TREND', '▲'),

  /// Tren menyamping.
  sideways('SIDEWAYS', '◆'),

  /// Tren turun. Zona entry, SL, dan TP tetap diisi sebagai rencana pantul.
  turun('DOWN TREND', '▼');

  const ArahSwing(this.label, this.simbol);

  /// Label tag (huruf kapital).
  final String label;

  /// Simbol bentuk di depan label, supaya warna bukan satu-satunya penanda.
  final String simbol;

  /// Teks kecil untuk tabel riwayat: "▲ up trend", "◆ sideways",
  /// "▼ down trend".
  String get teksKecil => '$simbol ${label.toLowerCase()}';

  /// Membaca teks database (`naik`, `sideways`, `turun`). Null atau teks lain
  /// menjadi null (tidak ditebak).
  static ArahSwing? dariTeks(String? teks) => switch (teks?.trim()) {
    'naik' => ArahSwing.naik,
    'sideways' => ArahSwing.sideways,
    'turun' => ArahSwing.turun,
    _ => null,
  };
}

/// Sumber sebuah argumen (tag di "Dasar argumen").
enum SumberArgumen {
  /// Indikator harga.
  teknikal('TEKNIKAL'),

  /// Skor model ML.
  ml('ML'),

  /// Broker summary.
  broker('BROKER'),

  /// Konteks pasar lain.
  konteks('KONTEKS');

  const SumberArgumen(this.label);

  /// Label tag.
  final String label;
}

/// Satu baris "Dasar argumen".
class ArgumenSwing {
  /// Membuat argumen.
  const ArgumenSwing(this.sumber, this.teks);

  /// Sumber argumen.
  final SumberArgumen sumber;

  /// Isi argumen.
  final String teks;
}

/// Jumlah tingkat keyakinan Claude.
const int jumlahTingkatKeyakinan = 5;

/// Label tingkat keyakinan 1 sampai 5: Rendah, Rendah–sedang, Sedang,
/// Sedang–tinggi, Tinggi. Di luar 1 sampai 5 mengembalikan "-" (tidak
/// menebak).
String labelKeyakinan(int? tingkat) {
  const label = [
    'Rendah',
    'Rendah–sedang',
    'Sedang',
    'Sedang–tinggi',
    'Tinggi',
  ];
  if (tingkat == null || tingkat < 1 || tingkat > jumlahTingkatKeyakinan) {
    return '-';
  }
  return label[tingkat - 1];
}
