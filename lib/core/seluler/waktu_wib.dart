/// Teks tanggal dan jam app HP, selalu WIB (UTC+7) apa pun zona HP (R13).
library;

import '../berita/hari_bursa.dart';
import '../format/format_tanggal.dart';

const List<String> _namaHari = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

/// Jam WIB dari sebuah instan, mis. "20.14".
String jamWib(DateTime waktu) {
  final w = waktu.toUtc().add(const Duration(hours: 7));
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${dua(w.hour)}.${dua(w.minute)}';
}

/// Tanggal dan jam WIB dari sebuah instan, mis. "5 Des 20.14".
String tanggalJamWib(DateTime waktu) {
  final t = tanggalWib(waktu);
  return '${t.day} ${namaBulanSingkat(t.month)} ${jamWib(waktu)}';
}

/// Tanggal kalender bursa lengkap, mis. "Jumat, 5 Des 2026". [tanggal] sudah
/// berupa tanggal (bukan instan), jadi tidak digeser zona.
String tanggalBursaPanjang(DateTime tanggal) =>
    '${_namaHari[tanggal.weekday - 1]}, ${tanggal.day} '
    '${namaBulanSingkat(tanggal.month)} ${tanggal.year}';
