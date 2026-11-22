/// Kalender libur Bursa Efek Indonesia (K12). Tanpa Flutter.
///
/// Sumber: halaman resmi IDX "Jadwal Libur Bursa"
/// (https://www.idx.co.id/id/tentang-bei/jadwal-libur-bursa), tabel "Kalender
/// Libur Bursa Tahun 2026", dibaca 22 Nov 2026. Total di halaman: 239 hari
/// bursa; angka per bulan dipakai sebagai uji (`libur_bursa_test.dart`).
///
/// Hanya tahun 2026 yang dicatat. Untuk tahun lain [liburBursa] mengembalikan
/// false (hanya Sabtu dan Minggu yang dilewati) dan [kalenderLiburTersedia]
/// false: tambahkan tahunnya dari halaman yang sama, jangan dari ingatan.
/// Kalender bisa berubah bila IDX menerbitkan pembaruan; periksa ulang.
library;

/// Tahun yang kalendernya tercatat.
const Set<int> tahunKalenderLibur = {2026};

/// Tanggal libur bursa 2026 yang jatuh pada hari kerja, apa adanya dari IDX.
/// Idul Fitri 21 dan 22 Maret, Paskah 5 April, dan Waisak 31 Mei jatuh pada
/// Sabtu atau Minggu dan memang tidak ada di daftar IDX.
final Set<DateTime> _libur2026 = {
  DateTime.utc(2026, 1, 1), // Tahun Baru 2026 Masehi
  DateTime.utc(2026, 1, 16), // Isra Mikraj Nabi Muhammad SAW
  DateTime.utc(2026, 2, 16), // Cuti Bersama Tahun Baru Imlek 2577
  DateTime.utc(2026, 2, 17), // Tahun Baru Imlek 2577 Kongzili
  DateTime.utc(2026, 3, 18), // Cuti Bersama Nyepi
  DateTime.utc(2026, 3, 19), // Hari Suci Nyepi Tahun Baru Saka 1948
  DateTime.utc(2026, 3, 20), // Cuti Bersama Idul Fitri 1447 H
  DateTime.utc(2026, 3, 23), // Cuti Bersama Idul Fitri 1447 H
  DateTime.utc(2026, 3, 24), // Cuti Bersama Idul Fitri 1447 H
  DateTime.utc(2026, 4, 3), // Wafat Yesus Kristus
  DateTime.utc(2026, 5, 1), // Hari Buruh Internasional
  DateTime.utc(2026, 5, 14), // Kenaikan Yesus Kristus
  DateTime.utc(2026, 5, 15), // Cuti Bersama Kenaikan Yesus Kristus
  DateTime.utc(2026, 5, 27), // Idul Adha 1447 H
  DateTime.utc(2026, 5, 28), // Cuti Bersama Idul Adha 1447 H
  DateTime.utc(2026, 6, 1), // Hari Lahir Pancasila
  DateTime.utc(2026, 6, 16), // 1 Muharam Tahun Baru Islam 1448 H
  DateTime.utc(2026, 8, 17), // Proklamasi Kemerdekaan
  DateTime.utc(2026, 8, 25), // Maulid Nabi Muhammad SAW
  DateTime.utc(2026, 12, 24), // Cuti Bersama Kelahiran Yesus Kristus
  DateTime.utc(2026, 12, 25), // Kelahiran Yesus Kristus
  DateTime.utc(2026, 12, 31), // Libur Bursa
};

/// Daftar libur bursa 2026 (salinan baca-saja), untuk uji.
Set<DateTime> get daftarLibur2026 => Set.unmodifiable(_libur2026);

/// Apakah [tanggal] ada di kalender libur bursa yang tercatat.
bool liburBursa(DateTime tanggal) =>
    _libur2026.contains(DateTime.utc(tanggal.year, tanggal.month, tanggal.day));

/// Apakah kalender libur untuk tahun [tanggal] tercatat. False berarti libur
/// bursa pada tahun itu TIDAK diperhitungkan (hanya akhir pekan).
bool kalenderLiburTersedia(DateTime tanggal) =>
    tahunKalenderLibur.contains(tanggal.year);
