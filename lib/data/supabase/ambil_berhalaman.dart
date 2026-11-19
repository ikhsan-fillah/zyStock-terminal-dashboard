/// Pengambil data berhalaman untuk tabel besar.
library;

/// Mengambil semua baris dengan memanggil [ambil] berulang untuk rentang
/// `[dari, sampai]` (inklusif, seperti `range()` Supabase) lalu menggabungkan
/// halamannya.
///
/// Supabase API membatasi jumlah baris per permintaan (biasanya 1.000; PERLU
/// DICEK di setelan project). Karena batas server bisa lebih kecil dari
/// [ukuranHalaman], fungsi ini TIDAK menganggap halaman yang lebih pendek dari
/// [ukuranHalaman] sebagai halaman terakhir. Ia maju sebanyak baris yang benar-
/// benar diterima dan berhenti hanya pada halaman KOSONG (satu permintaan
/// tambahan, tetapi tidak akan melewatkan data).
///
/// Urutan di sisi server HARUS deterministik dan unik (mis. `order` pada
/// kunci), kalau tidak halaman bisa tumpang tindih atau melewatkan baris.
///
/// [batasHalaman] mencegah perulangan tak berujung bila server mengabaikan
/// `range` dan terus mengembalikan baris; melampauinya melempar [StateError].
Future<List<T>> ambilBerhalaman<T>(
  Future<List<T>> Function(int dari, int sampai) ambil, {
  int ukuranHalaman = 1000,
  int batasHalaman = 100,
}) async {
  if (ukuranHalaman < 1) {
    throw ArgumentError.value(ukuranHalaman, 'ukuranHalaman', 'harus >= 1');
  }
  final hasil = <T>[];
  for (var halaman = 0; halaman < batasHalaman; halaman++) {
    final dari = hasil.length;
    final baris = await ambil(dari, dari + ukuranHalaman - 1);
    if (baris.isEmpty) return hasil;
    hasil.addAll(baris);
  }
  throw StateError(
    'ambilBerhalaman melewati batas $batasHalaman halaman; '
    'periksa apakah server mengabaikan range().',
  );
}
