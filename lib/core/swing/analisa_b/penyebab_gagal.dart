/// Tujuh penyebab gagal analisa swing otomatis versi B (artboard 3d "Analisa
/// otomatis Claude di laptop", keadaan Gagal). Murni Dart.
///
/// PERLU DICEK: teks artboard 3d TIDAK ada di dokumen paket (hanya nama
/// penyebabnya di prompt B2 dan batasan-logika). Judul dan rincian di bawah
/// ini teks sederhana buatan tahap B2, bukan salinan artboard; samakan dengan
/// artboard bila Ikhsan menginginkan kata-kata persisnya. Tidak ada kunci
/// atau nama variabel lingkungan di teks ini.
library;

import 'konstanta_analisa_b.dart';

/// Penyebab satu analisa gagal. Tiap nilai punya [judul] pendek (tag teks,
/// aturan f: bukan warna saja) dan [rincian] satu atau dua kalimat.
enum PenyebabGagal {
  /// `claude.exe` tidak ditemukan (pengaturan, folder bawaan, `where.exe`).
  tidakada,

  /// Sesi login belum valid (G6) atau Claude Code belum login. PERLU DICEK:
  /// artboard 3d mungkin hanya salah satunya; teks ini menyebut keduanya.
  login,

  /// Variabel kunci API terdeteksi di Windows (G7), jadi pemakaian bisa masuk
  /// tagihan API, bukan langganan.
  kunci,

  /// Batas pemakaian langganan (sesi 5 jam atau mingguan) penuh (G13).
  langganan,

  /// Proses melewati [batasWaktuAnalisaB] lalu dihentikan (G11).
  waktu,

  /// Hasil Claude atau data masukan tidak lolos pemeriksaan app (G2, G13,
  /// G14). Tidak disimpan.
  periksa,

  /// Data harga saham basi (G1); Claude tidak dipanggil.
  basi;

  /// Judul pendek (tag teks).
  String get judul => switch (this) {
    PenyebabGagal.tidakada => 'Claude Code tidak ditemukan',
    PenyebabGagal.login => 'Belum login',
    PenyebabGagal.kunci => 'Kunci API terdeteksi',
    PenyebabGagal.langganan => 'Batas langganan penuh',
    PenyebabGagal.waktu => 'Batas waktu lewat',
    PenyebabGagal.periksa => 'Tidak lolos pemeriksaan',
    PenyebabGagal.basi => 'Data harga basi',
  };

  /// Rincian untuk pengguna. Tidak pernah kosong.
  String get rincian => switch (this) {
    PenyebabGagal.tidakada =>
      'claude.exe tidak ada di laptop ini. Pasang Claude Code atau isi '
          'lokasi claude.exe di pengaturan, lalu coba lagi.',
    PenyebabGagal.login =>
      'Sesi login belum valid. Masuk lagi di app, dan pastikan Claude Code '
          'di laptop sudah login dengan akun langganan, lalu coba lagi.',
    PenyebabGagal.kunci =>
      'Ada variabel kunci API di Windows, jadi pemakaian bisa masuk tagihan '
          'API, bukan langganan. Hapus variabel itu, lalu coba lagi.',
    PenyebabGagal.langganan =>
      'Batas pemakaian langganan Claude sedang penuh (batas sesi 5 jam atau '
          'mingguan). Tunggu sampai dibuka lagi. Analisa yang gagal tidak '
          'dihitung ke batas harian.',
    PenyebabGagal.waktu =>
      'Claude tidak selesai dalam ${batasWaktuAnalisaB.inMinutes} menit, '
          'jadi prosesnya dihentikan. Coba lagi.',
    PenyebabGagal.periksa =>
      'Hasil atau data tidak lolos pemeriksaan app (mis. level harga tidak '
          'sesuai fraksi IDX, urutan SL dan target salah, atau data kurang), '
          'jadi tidak disimpan. Hasil tiap jalan bisa berbeda; coba lagi.',
    PenyebabGagal.basi =>
      'Data harga saham ini belum yang terbaru, jadi analisa ditolak sebelum '
          'Claude dipanggil. Tunggu data terbaru masuk, lalu coba lagi.',
  };
}
