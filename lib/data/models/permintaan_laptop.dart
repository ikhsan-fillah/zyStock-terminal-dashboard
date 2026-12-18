/// Satu baris `permintaan_laptop` (antrean "ke laptop", rancangan
/// `sql/020_permintaan_laptop.sql` di repo ML; PUTUSAN Ikhsan 18 Des 2026,
/// berlaku setelah SQL itu diterapkan). HP mengantrekan, app desktop
/// mengerjakan dengan `claude.exe` di laptop. Kolom yang dibaca app saja.
library;

/// Jenis permintaan: `b` = analisa versi B satu saham, `naik` = analisa saham
/// naik tinggi (saham disaring dan dipilih di laptop).
enum JenisLaptop { b, naik }

/// Status permintaan; sama dengan `check` di tabel.
enum StatusLaptop {
  antre,
  berjalan,
  menungguPilihan,
  selesai,
  gagal,
  batal,
  kedaluwarsa,
}

/// Tahap kerja di laptop saat berjalan.
enum TahapLaptop { ambilData, analisa, periksa, simpan }

const Map<String, StatusLaptop> _status = {
  'antre': StatusLaptop.antre,
  'berjalan': StatusLaptop.berjalan,
  'menunggu_pilihan': StatusLaptop.menungguPilihan,
  'selesai': StatusLaptop.selesai,
  'gagal': StatusLaptop.gagal,
  'batal': StatusLaptop.batal,
  'kedaluwarsa': StatusLaptop.kedaluwarsa,
};

const Map<String, TahapLaptop> _tahap = {
  'ambil_data': TahapLaptop.ambilData,
  'analisa': TahapLaptop.analisa,
  'periksa': TahapLaptop.periksa,
  'simpan': TahapLaptop.simpan,
};

/// Nilai kolom `status` untuk [s].
String kolomStatusLaptop(StatusLaptop s) => switch (s) {
  StatusLaptop.menungguPilihan => 'menunggu_pilihan',
  _ => s.name,
};

/// Nilai kolom `tahap` untuk [t].
String kolomTahapLaptop(TahapLaptop t) => switch (t) {
  TahapLaptop.ambilData => 'ambil_data',
  _ => t.name,
};

/// Satu permintaan ke laptop.
class PermintaanLaptop {
  /// Membuat permintaan.
  const PermintaanLaptop({
    required this.id,
    required this.jenis,
    required this.status,
    required this.dibuat,
    this.ticker,
    this.mulai,
    this.selesai,
    this.tahap,
    this.kemajuan,
    this.alasan,
    this.jumlahLolos,
    this.jumlahTersimpan,
  });

  /// Baris dari server, atau null bila bentuknya tidak dikenal.
  static PermintaanLaptop? dariJson(Map<String, dynamic> j) {
    final jenis = JenisLaptop.values.asNameMap()[j['jenis']];
    final status = _status[j['status']];
    final dibuat = DateTime.tryParse('${j['dibuat']}');
    final id = j['id'];
    if (jenis == null || status == null || dibuat == null || id is! String) {
      return null;
    }
    final ticker = j['ticker'];
    // 'b' wajib bersaham empat huruf besar (constraint tabel); baris yang
    // melanggarnya dibuang, karena kode itu masuk ke prompt Claude.
    if (jenis == JenisLaptop.b &&
        (ticker is! String || !RegExp(r'^[A-Z]{4}$').hasMatch(ticker))) {
      return null;
    }
    return PermintaanLaptop(
      id: id,
      jenis: jenis,
      status: status,
      dibuat: dibuat,
      ticker: ticker is String ? ticker : null,
      mulai: DateTime.tryParse('${j['mulai']}'),
      selesai: DateTime.tryParse('${j['selesai']}'),
      tahap: _tahap[j['tahap']],
      kemajuan: j['kemajuan'] as String?,
      alasan: j['alasan'] as String?,
      jumlahLolos: (j['jumlah_lolos'] as num?)?.toInt(),
      jumlahTersimpan: (j['jumlah_tersimpan'] as num?)?.toInt(),
    );
  }

  /// Id baris.
  final String id;

  /// Jenis.
  final JenisLaptop jenis;

  /// Status.
  final StatusLaptop status;

  /// Waktu dikirim (instan).
  final DateTime dibuat;

  /// Kode saham; null untuk jenis `naik`.
  final String? ticker;

  /// Waktu laptop mulai mengerjakan; null bila belum.
  final DateTime? mulai;

  /// Waktu berakhir; null bila belum.
  final DateTime? selesai;

  /// Tahap saat berjalan; null bila belum ada.
  final TahapLaptop? tahap;

  /// Teks kemajuan singkat dari laptop; null bila belum ada.
  final String? kemajuan;

  /// Alasan gagal, batal, atau kedaluwarsa.
  final String? alasan;

  /// Jenis `naik`: banyak hasil lolos pemeriksaan; null bila belum ada.
  final int? jumlahLolos;

  /// Jenis `naik`: banyak hasil yang disimpan; null bila belum ada.
  final int? jumlahTersimpan;

  /// Belum berakhir: antre, berjalan, atau menunggu pilihan di laptop.
  bool get aktif =>
      status == StatusLaptop.antre ||
      status == StatusLaptop.berjalan ||
      status == StatusLaptop.menungguPilihan;
}
