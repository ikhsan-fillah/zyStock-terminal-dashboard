/// Kalimat permintaan analisa swing yang disalin pengguna ke Claude Code.
/// Aplikasi hanya menyalin kalimat; analisa dijalankan manual (PUTUSAN).
library;

import '../format/format_tanggal.dart';

/// Tempat hasil analisa disimpan, disebut di kalimat terakhir.
///
/// Tabel terstruktur `swing_analisa` (skema B1, dibuat 23 Nov 2026). Dulu
/// `analysis_result` (teks bebas), yang membuat level, keyakinan, argumen, dan
/// syarat batal tidak terbaca aplikasi. Sengaja satu konstanta agar mudah
/// diganti.
const String targetSimpanSwing = 'swing_analisa';

/// Rincian kolom yang harus diisi saat menyimpan ke [targetSimpanSwing].
/// Mengikuti kolom dan batasan `swing_analisa` (bias dan hasil dibatasi nilai
/// tertentu, keyakinan 1 sampai 5).
const String rincianSimpanSwing =
    'Simpan SATU baris, bukan teks bebas: ticker; tanggal = tanggal penutupan '
    'di atas; rule_version = swing-claude-v1; bias = naik atau '
    'menunggu_konfirmasi (hanya dua nilai ini); zona_bawah, zona_atas, sl, '
    'tp1, tp2 = angka rupiah sesuai tick IDX; keyakinan = bilangan bulat 1 '
    'sampai 5; argumen = daftar JSON berisi {"sumber": teknikal, ml, broker, '
    'atau konteks, "teks": "..."}; syarat_batal = teks; hasil = berjalan; '
    'user_id = id akun zyStock-mu. Kolom yang tidak bisa ditentukan '
    'dikosongkan, jangan dikarang.';

/// Membangun kalimat permintaan (templat Lampiran C.7, kalimat simpan
/// diperbarui untuk B1/B2).
///
/// [tanggalPenutupan] adalah tanggal hari bursa terakhir DI DATA (bukan jam
/// komputer). [kode] dinormalkan ke huruf besar; pemanggil sebaiknya sudah
/// memvalidasinya dengan `validasiKode`.
String bangunKalimatPermintaan(
  String kode,
  DateTime tanggalPenutupan, {
  String targetSimpan = targetSimpanSwing,
}) {
  final k = kode.trim().toUpperCase();
  final tanggal = formatTanggal(tanggalPenutupan);
  return 'Analisa swing saham $k (IDX) dari data zyStock per penutupan '
      '$tanggal: harga Yahoo, skor ML model aktif, dan broker summary bila '
      'ada. Beri bias, zona entry, stop loss, TP1, TP2, tingkat keyakinan, '
      'dasar argumen per sumber, dan syarat batal. '
      'Simpan hasilnya ke $targetSimpan. $rincianSimpanSwing';
}
