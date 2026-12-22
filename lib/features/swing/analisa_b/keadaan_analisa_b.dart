/// Keadaan (sealed) alur analisa swing otomatis versi B di desktop.
///
/// Dipakai tampilan dan cangkang lewat `analisaBProvider`. Enam keadaan:
/// siap, konfirmasi, berjalan, selesai, gagal, dan ditolak. "Ditolak" adalah
/// tambahan di luar lima keadaan prompt B5 (USULAN, PERLU DICEK): analisa yang
/// SUDAH ADA (G3, atau galat 23505 saat simpan) dan kuota harian penuh (G5)
/// bukan kegagalan dan tidak punya tempat di tujuh penyebab artboard 3d.
library;

import '../../../core/swing/analisa_b/penyebab_gagal.dart';
import '../../../core/swing/analisa_b/tanggal_acuan.dart';
import '../../../data/models/swing_analisa.dart';
import '../../../data/repositories/analisa_b_repository.dart';

/// Empat tahap yang tampil saat berjalan (prompt B5 butir 1).
enum TahapAnalisaB {
  /// Menyegarkan sesi, membaca harga, ML, dan broker, serta penjaga G1-G5.
  ambilData('Ambil data'),

  /// Claude berjalan (prompt dikirim, hasil dibaca; G13).
  analisa('Analisa'),

  /// Validasi isi hasil (G14).
  periksa('Periksa'),

  /// Menyimpan ke Supabase dan membaca ulang daftar (G15, G16).
  simpan('Simpan');

  const TahapAnalisaB(this.label);

  /// Nama tahap untuk tampilan.
  final String label;

  /// Nomor tahap, 1 sampai 4.
  int get nomor => index + 1;
}

/// Keadaan alur analisa B.
sealed class KeadaanAnalisaB {
  const KeadaanAnalisaB();
}

/// Tidak ada analisa yang berjalan; tombol boleh ditekan.
final class AnalisaBSiap extends KeadaanAnalisaB {
  /// Membuat keadaan siap.
  const AnalisaBSiap();
}

/// Menunggu konfirmasi pengguna (dialog) untuk [ticker].
final class AnalisaBKonfirmasi extends KeadaanAnalisaB {
  /// Membuat keadaan konfirmasi.
  const AnalisaBKonfirmasi(this.ticker, {this.terpakaiHariIni});

  /// Kode saham yang diminta.
  final String ticker;

  /// Analisa B yang sudah dibuat hari ini (WIB), bila sudah terbaca; null =
  /// belum terbaca atau gagal dibaca (ditulis "-", bukan 0).
  final int? terpakaiHariIni;
}

/// Alur sedang berjalan. Selama ini kunci global G4 terpasang.
final class AnalisaBBerjalan extends KeadaanAnalisaB {
  /// Membuat keadaan berjalan.
  const AnalisaBBerjalan({
    required this.ticker,
    required this.tahap,
    required this.detik,
    this.membatalkan = false,
  });

  /// Kode saham.
  final String ticker;

  /// Tahap sekarang.
  final TahapAnalisaB tahap;

  /// Detik sejak alur dimulai.
  final int detik;

  /// Benar setelah pengguna menekan batal dan alur sedang berhenti. Kunci G4
  /// baru lepas setelah alur benar-benar selesai.
  final bool membatalkan;

  /// Salinan dengan sebagian nilai diganti.
  AnalisaBBerjalan salin({
    TahapAnalisaB? tahap,
    int? detik,
    bool? membatalkan,
  }) => AnalisaBBerjalan(
    ticker: ticker,
    tahap: tahap ?? this.tahap,
    detik: detik ?? this.detik,
    membatalkan: membatalkan ?? this.membatalkan,
  );
}

/// Analisa tersimpan dan sudah dibaca ulang dari Supabase (G16).
final class AnalisaBSelesai extends KeadaanAnalisaB {
  /// Membuat keadaan selesai.
  const AnalisaBSelesai({
    required this.ticker,
    required this.baru,
    this.lama,
    this.durasi = Duration.zero,
  });

  /// Kode saham.
  final String ticker;

  /// Baris baru, dibaca dari Supabase (bukan objek lokal).
  final SwingAnalisa baru;

  /// Analisa yang digantikan (`menggantikan_id`), bila ada dan terbaca.
  final SwingAnalisa? lama;

  /// Lama alur dari awal sampai tersimpan dan terbaca ulang.
  final Duration durasi;
}

/// Kegagalan tanpa hasil Claude. Teks bawaan [PenyebabGagal.periksa] ("hasil
/// tidak lolos ... coba lagi") tidak cocok untuk keadaan ini. Teks buatan
/// sendiri (tidak ada di artboard 3d). PERLU DICEK.
enum GagalTanpaHasilB {
  /// Bar harga tidak ada atau kurang (G2): mencoba lagi tidak menolong.
  dataKurang(
    'DATA KURANG',
    'Data harga belum cukup',
    'Claude tidak dipanggil. Analisa butuh paling sedikit '
        '$minimumBarAnalisaB bar harga; mencoba lagi baru berguna setelah '
        'data saham ini bertambah.',
  ),

  /// Baca data, aset, atau proses gagal di app.
  aplikasi(
    'GAGAL',
    'Analisa tidak bisa dijalankan',
    'App gagal menyiapkan data atau menjalankan Claude (bukan karena isi '
        'hasilnya), jadi tidak ada yang disimpan. Coba lagi; bila berulang, '
        'lihat rincian.',
  );

  const GagalTanpaHasilB(this.tag, this.judul, this.penjelasan);

  /// Teks tag status.
  final String tag;

  /// Judul pendek.
  final String judul;

  /// Penjelasan untuk pengguna.
  final String penjelasan;
}

/// Alur gagal. Tidak ada yang disimpan, kecuali [AnalisaBGagal.sudahDikirim].
final class AnalisaBGagal extends KeadaanAnalisaB {
  /// Membuat keadaan gagal.
  const AnalisaBGagal({
    required this.ticker,
    required this.penyebab,
    required this.rincian,
    this.galatSimpan,
    this.sudahDikirim = false,
    this.tanpaHasil,
  });

  /// Kode saham.
  final String ticker;

  /// Salah satu dari tujuh penyebab artboard 3d.
  final PenyebabGagal penyebab;

  /// Rincian teknis singkat (untuk tampilan "lihat rincian" dan log). Tidak
  /// memuat isi prompt, token, atau kunci.
  final String rincian;

  /// Galat penyimpanan asli bila gagal saat insert (mis. izin belum
  /// terpasang, kode 42501). Bila terisi, tampilan sebaiknya memakai
  /// `galatSimpan.pesan` sebagai teks utama, bukan teks umum [penyebab].
  /// Pemetaan ke [PenyebabGagal.periksa] adalah USULAN: tujuh penyebab
  /// artboard tidak punya "gagal simpan". PERLU DICEK.
  final GalatSimpanAnalisaB? galatSimpan;

  /// Benar bila insert sudah berhasil tetapi baris barunya belum terbaca
  /// ulang (G16). Tampilan tidak boleh menyebut "tidak ada yang tersimpan".
  final bool sudahDikirim;

  /// Terisi bila kegagalan terjadi tanpa hasil Claude; tampilan memakai
  /// teksnya, bukan teks [penyebab].
  final GagalTanpaHasilB? tanpaHasil;

  /// Benar bila baris mungkin tersimpan: insert sudah berhasil, atau galat
  /// simpan umum (mis. jaringan). Insert yang ditolak database (42501) pasti
  /// tidak tersimpan.
  bool get mungkinTersimpan => sudahDikirim || galatSimpan is GalatUmumAnalisaB;
}

/// Alasan alur ditolak tanpa memanggil Claude atau tanpa menyimpan.
enum AlasanDitolakAnalisaB {
  /// Analisa B untuk saham dan tanggal acuan ini sudah ada (G3, atau 23505).
  sudahAda,

  /// Batas harian penuh (G5).
  kuotaPenuh,
}

/// Alur ditolak. Bukan galat: tampilkan [analisaAda] (sudah ada) atau pesan
/// kuota.
final class AnalisaBDitolak extends KeadaanAnalisaB {
  /// Membuat keadaan ditolak.
  const AnalisaBDitolak({
    required this.ticker,
    required this.alasan,
    this.tanggalAcuan,
    this.analisaAda,
    this.terpakaiHariIni,
    this.batas,
  });

  /// Kode saham.
  final String ticker;

  /// Alasan penolakan.
  final AlasanDitolakAnalisaB alasan;

  /// Tanggal acuan data, bila sudah ditentukan.
  final DateTime? tanggalAcuan;

  /// Untuk [AlasanDitolakAnalisaB.sudahAda]: analisa yang sudah ada, dibaca
  /// dari Supabase. Null bila tidak ditemukan di daftar.
  final SwingAnalisa? analisaAda;

  /// Untuk [AlasanDitolakAnalisaB.kuotaPenuh]: jumlah terpakai hari ini.
  final int? terpakaiHariIni;

  /// Untuk [AlasanDitolakAnalisaB.kuotaPenuh]: batas harian.
  final int? batas;
}
