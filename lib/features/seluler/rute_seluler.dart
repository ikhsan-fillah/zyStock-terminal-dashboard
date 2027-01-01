/// Rute app HP dan aturan pengalihannya. Terpisah dari router desktop.
library;

import '../../bersama/auth_provider.dart';

/// Layar masuk.
const String rutMasukSeluler = '/login';

/// Tab IHSG, halaman awal.
const String rutIhsgSeluler = '/ihsg';

/// Tab Detail saham terpilih.
const String rutDetailSeluler = '/detail';

/// Tab Analisa. `?kode=BBCA` memilih saham itu (R2).
const String rutAnalisaSeluler = '/analisa';

/// Ringkasan malam: anak tab IHSG supaya dock tetap ada dan tombol kembali
/// menuju IHSG.
const String rutRingkasanSeluler = '/ihsg/ringkasan';

/// Saring saham layar lengkap, anak tab IHSG seperti Ringkasan malam.
const String rutSaringSeluler = '/ihsg/saring';

/// Peta panas layar lengkap (UX2d), anak tab IHSG seperti Saring saham.
const String rutPetaPanasSeluler = '/ihsg/peta';

/// Rute BUY SELL (MH1).
const String rutBuySellSeluler = '/ihsg/buysell';

/// Cara membaca tanda (MJ1).
const String rutPenjelasanSeluler = '/ihsg/buysell/baca';

/// Kartu potensi (M9).
const String rutKartuSeluler = '/ihsg/buysell/kartu';

/// Alamat kartu potensi satu titik; kartunya mencari datanya sendiri.
String alamatKartu(
  String kode,
  String sisi,
  DateTime tanggal, {
  bool terkuat = false,
}) => Uri(
  path: rutKartuSeluler,
  queryParameters: {
    'kode': kode,
    'sisi': sisi,
    'tanggal': tanggal.toIso8601String().substring(0, 10),
    if (terkuat) 'terkuat': '1',
  },
).toString();

/// Rute Saham bergerak (MG2).
const String rutBergerakSeluler = '/ihsg/bergerak';

/// MX1. Pengaturan notifikasi jam bursa.
const String rutNotifikasiSeluler = '/pengaturan/notifikasi';

/// Rute Daftar saham (MD3).
const String rutDaftarSahamSeluler = '/ihsg/saham';

/// Chart layar penuh (di luar kerangka tab, jadi tanpa dock).
const String rutChartSeluler = '/chart';

/// Chat dengan Claude lewat laptop, di luar kerangka tab (tanpa dock).
const String rutChatSeluler = '/chat';

/// Riwayat chat, dibuka dari layar chat.
const String rutRiwayatChatSeluler = '/riwayat-chat';

/// Semua berita saham terpilih (artboard 19), di dalam tab Detail.
const String rutBeritaSeluler = '/detail/berita';

/// Pengaturan, tanpa dock.
const String rutPengaturanSeluler = '/pengaturan';

/// Atur kartu tab IHSG (UX5), anak Pengaturan.
const String rutAturIhsgSeluler = '/pengaturan/kartu-ihsg';

/// Menentukan pengalihan: belum masuk ke [rutMasukSeluler]; sudah masuk tetapi
/// masih di layar masuk ke [rutIhsgSeluler]. Null bila tidak perlu dialihkan.
String? pengalihanSeluler(StatusAuth status, String lokasi) => switch (status) {
  AuthKeluar() => lokasi == rutMasukSeluler ? null : rutMasukSeluler,
  AuthMasuk() => lokasi == rutMasukSeluler ? rutIhsgSeluler : null,
};
