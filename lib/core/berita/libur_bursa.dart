/// Kalender libur Bursa Efek Indonesia (K12). Tanpa Flutter.
///
/// Sumber: halaman resmi IDX "Jadwal Libur Bursa"
/// (https://www.idx.co.id/id/tentang-bei/jadwal-libur-bursa), tabel "Kalender
/// Libur Bursa Tahun 2026", dibaca 22 Nov 2026. Total di halaman: 239 hari
/// bursa; angka per bulan dipakai sebagai uji (`libur_bursa_test.dart`).
///
/// Tahun 2027: BELUM dari halaman IDX. Dibaca 23 Nov 2026 dari tiga halaman
/// media yang daftarnya sama (IDX Channel, EmitenNews, RCTI+ yang menayangkan
/// ulang IDX Channel), dan cocok dengan transkripsi gambar "Kalender Libur
/// Bursa Tahun 2027" dari Ikhsan (diduga dokumen BEI, `kalender-libur-bursa-
/// 2027.md`): 20 tanggal yang sama dan hari bursa per bulan yang sama (total
/// 241). Berdasar SKB 3 Menteri tentang hari libur nasional dan cuti bersama
/// 2027. TERBUKA: Ikhsan mencocokkan sekali lagi dengan halaman IDX "Jadwal
/// Libur Bursa" sebelum dianggap final; libur bursa tambahan bisa ditetapkan
/// kemudian (kegiatan kliring Bank Indonesia ditiadakan atau pengumuman
/// Pemerintah), jadi daftar ini bisa bertambah.
///
/// Tahun lain: [liburBursa] mengembalikan false (hanya Sabtu dan Minggu yang
/// dilewati) dan [kalenderLiburTersedia] false: tambahkan tahunnya dari sumber
/// yang dicatat, jangan dari ingatan. Kalender bisa berubah; periksa ulang.
library;

/// Tahun yang kalendernya tercatat.
const Set<int> tahunKalenderLibur = {2026, 2027};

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

/// Libur bursa 2027 pada hari kerja (sumber media, lihat catatan di atas).
/// Libur yang jatuh Sabtu atau Minggu (Imlek 6 Feb, Paskah 28 Mar, Buruh 1 Mei,
/// 1 Muharam 6 Jun, Maulid 15 Agu, Natal 25 Des, Isra Mikraj 26 Des) tidak
/// ada di daftar bursa.
final Set<DateTime> _libur2027 = {
  DateTime.utc(2027, 1, 1), // Tahun Baru 2027 Masehi
  DateTime.utc(2027, 1, 5), // Isra Mikraj Nabi Muhammad SAW 1448 H
  DateTime.utc(2027, 2, 5), // Cuti Bersama Tahun Baru Imlek 2578
  DateTime.utc(2027, 3, 8), // Hari Suci Nyepi Tahun Baru Saka 1949
  DateTime.utc(2027, 3, 9), // Cuti Bersama Idul Fitri 1448 H
  DateTime.utc(2027, 3, 10), // Idul Fitri 1448 H
  DateTime.utc(2027, 3, 11), // Idul Fitri 1448 H
  DateTime.utc(2027, 3, 12), // Cuti Bersama Idul Fitri 1448 H
  DateTime.utc(2027, 3, 15), // Cuti Bersama Idul Fitri 1448 H
  DateTime.utc(2027, 3, 25), // Cuti Bersama Wafat Yesus Kristus
  DateTime.utc(2027, 3, 26), // Wafat Yesus Kristus
  DateTime.utc(2027, 5, 6), // Kenaikan Yesus Kristus
  DateTime.utc(2027, 5, 17), // Idul Adha 1448 H
  DateTime.utc(2027, 5, 18), // Cuti Bersama Idul Adha 1448 H
  DateTime.utc(2027, 5, 19), // Cuti Bersama Waisak 2571 BE
  DateTime.utc(2027, 5, 20), // Hari Raya Waisak 2571 BE
  DateTime.utc(2027, 6, 1), // Hari Lahir Pancasila
  DateTime.utc(2027, 8, 17), // Proklamasi Kemerdekaan
  DateTime.utc(2027, 12, 24), // Cuti Bersama Kelahiran Yesus Kristus
  DateTime.utc(2027, 12, 31), // Libur Bursa
};

/// Daftar libur bursa 2027 (salinan baca-saja), untuk uji.
Set<DateTime> get daftarLibur2027 => Set.unmodifiable(_libur2027);

/// Daftar libur bursa 2026 (salinan baca-saja), untuk uji.
Set<DateTime> get daftarLibur2026 => Set.unmodifiable(_libur2026);

/// Apakah [tanggal] ada di kalender libur bursa yang tercatat.
bool liburBursa(DateTime tanggal) {
  final t = DateTime.utc(tanggal.year, tanggal.month, tanggal.day);
  return _libur2026.contains(t) || _libur2027.contains(t);
}

/// Apakah kalender libur untuk tahun [tanggal] tercatat. False berarti libur
/// bursa pada tahun itu TIDAK diperhitungkan (hanya akhir pekan).
bool kalenderLiburTersedia(DateTime tanggal) =>
    tahunKalenderLibur.contains(tanggal.year);
