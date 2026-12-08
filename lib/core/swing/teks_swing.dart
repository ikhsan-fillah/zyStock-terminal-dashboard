/// Teks Analisa swing yang dipakai desktop dan HP, supaya keduanya menulis hal
/// yang sama. Murni Dart.
library;

import '../format/format_angka.dart';
import '../format/format_tanggal.dart';
import 'ringkasan_hasil.dart';
import 'status_sentuh.dart';

/// Teks "Belum dievaluasi" untuk analisa tanpa baris status (aturan d: bukan
/// "0" dan bukan "kosong").
const String teksBelumDievaluasi = 'Belum dievaluasi';

/// Tanggal tanpa tahun, mis. "14 Nov" (daftar saham dan riwayat).
String tanggalPendek(DateTime tanggal) =>
    '${tanggal.day} ${namaBulanSingkat(tanggal.month)}';

/// Sebab BATAL untuk tag di daftar dan riwayat (disetujui Ikhsan 4 Des 2026):
/// dua sebab yang berbeda tidak boleh tampil sama. `akhiran` ditaruh sesudah
/// teks status di tag, `ucapan` untuk pembaca layar. Null bila status bukan
/// BATAL, atau sebab atau level-nya tidak tercatat (tidak ditebak).
/// [level] = `level_batal` yang sudah berbentuk teks. Urutan pemeriksaan sama
/// dengan `kalimatRincianStatus`.
({String akhiran, String ucapan})? sebabBatalDari({
  required StatusSentuh status,
  required DateTime? slTanggal,
  required DateTime? batalTanggal,
  required String? level,
}) {
  if (status != StatusSentuh.batalSebelumEntry) return null;
  if (slTanggal != null) {
    return (akhiran: 'KENA SL', ucapan: 'SL tersentuh sebelum entry');
  }
  if (batalTanggal == null || level == null) return null;
  return (akhiran: '< $level', ucapan: 'tutup di bawah $level');
}

/// Keterangan di bawah hasil. Dari panduan P12 tugas 6; kalimat pertamanya
/// sama dengan kanvas ("Skenario, bukan saran investasi.").
const String keteranganHasil =
    'Skenario, bukan saran investasi. Fundamental dan berita tidak dipakai; '
    'keputusan tetap di kamu. Keyakinan dilaporkan Claude sendiri dan belum '
    'terkalibrasi; nilainya baru berarti setelah dicocokkan dengan hasil nyata '
    'di riwayat.';

/// Memecah syarat batal per baris dan membuang nomor di depan ("1. ").
List<String> butirSyaratBatal(String? teks) {
  if (teks == null) return const [];
  final nomor = RegExp(r'^\s*(\d+[.)]|[-•])\s*');
  return [
    for (final baris in teks.split('\n'))
      if (baris.replaceFirst(nomor, '').trim().isNotEmpty)
        baris.replaceFirst(nomor, '').trim(),
  ];
}

/// Peringatan n kecil. Ambang [ambangNKecilSwing] adalah USULAN.
String pesanNKecil(int n) =>
    'n = $n analisa selesai, di bawah $ambangNKecilSwing (ambang USULAN). '
    'Persentase belum bisa dipercaya.';

/// Teks jumlah analisa yang masih berjalan.
String pesanMasihBerjalan(int n) =>
    '${formatInt(n)} analisa masih berjalan dan belum dihitung';
