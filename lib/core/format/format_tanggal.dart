/// Pemformat tanggal dan waktu Indonesia. Tanggal bursa adalah tanggal
/// kalender (kolom DATE), bukan instan waktu: bagian hari/bulan/tahun dibaca
/// apa adanya tanpa konversi zona. Hanya [formatWib] mengonversi zona.
library;

import 'format_angka.dart';

const List<String> _bulan = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
  'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
];

/// Indeks 0 = Senin, sesuai `DateTime.weekday - 1`.
const List<String> _hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

/// Singkatan bulan (1 sampai 12), mis. 11 menjadi "Nov".
String namaBulanSingkat(int bulan) => _bulan[bulan - 1];

/// Singkatan hari untuk [tanggal], mis. "Sel".
String namaHariSingkat(DateTime tanggal) => _hari[tanggal.weekday - 1];

/// "17 Nov 2026". Null menghasilkan "-".
String formatTanggal(DateTime? tanggal) {
  if (tanggal == null) return teksKosong;
  return '${tanggal.day} ${_bulan[tanggal.month - 1]} ${tanggal.year}';
}

/// "Sel 17 Nov 2026". Null menghasilkan "-".
String formatTanggalHari(DateTime? tanggal) {
  if (tanggal == null) return teksKosong;
  return '${namaHariSingkat(tanggal)} ${formatTanggal(tanggal)}';
}

/// "Penutupan Sel 17 Nov 2026". Null menghasilkan "-" saja (tanpa awalan,
/// supaya tidak terbaca seolah ada penutupan).
String formatPenutupan(DateTime? tanggal) {
  if (tanggal == null) return teksKosong;
  return 'Penutupan ${formatTanggalHari(tanggal)}';
}

/// Jam menurut WIB (UTC+7), mis. "20:00 WIB". Instan [waktu] dikonversi lebih
/// dulu, jadi hasilnya sama di komputer berzona waktu apa pun. Null menjadi "-".
String formatWib(DateTime? waktu) {
  if (waktu == null) return teksKosong;
  final w = waktu.toUtc().add(const Duration(hours: 7));
  final jam = w.hour.toString().padLeft(2, '0');
  final menit = w.minute.toString().padLeft(2, '0');
  return '$jam:$menit WIB';
}

/// Mengurai tanggal ISO "2026-11-17" (atau awalan tanggal dari timestamp ISO)
/// menjadi tanggal kalender. Mengembalikan null bila kosong atau tidak valid.
/// Hasilnya `DateTime.utc` agar hari-dalam-pekan tidak bergeser oleh zona.
DateTime? tanggalDariIso(String? teks) {
  if (teks == null) return null;
  final cocok = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(teks.trim());
  if (cocok == null) return null;
  final t = int.parse(cocok.group(1)!);
  final b = int.parse(cocok.group(2)!);
  final h = int.parse(cocok.group(3)!);
  final hasil = DateTime.utc(t, b, h);
  // Tolak tanggal yang meluap (mis. 2026-02-31 menjadi 3 Mar).
  if (hasil.year != t || hasil.month != b || hasil.day != h) return null;
  return hasil;
}
