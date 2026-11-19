/// Pengambil data berhalaman untuk tabel besar.
library;

/// Mengambil baris dengan memanggil [ambil] berulang untuk rentang
/// `[dari, sampai]` (inklusif, seperti `range()` Supabase) lalu menggabungkan
/// halamannya.
///
/// Supabase API membatasi jumlah baris per permintaan (biasanya 1.000; PERLU
/// DICEK di setelan project). Karena batas server bisa lebih kecil dari
/// [ukuranHalaman], fungsi ini TIDAK menganggap halaman yang lebih pendek dari
/// [ukuranHalaman] sebagai halaman terakhir. Ia maju sebanyak baris yang benar-
/// benar diterima dan berhenti pada halaman KOSONG (satu permintaan tambahan,
/// tetapi tidak akan melewatkan data), atau begitu [maksBaris] tercapai.
///
/// [maksBaris] (opsional) membatasi jumlah baris yang dikembalikan, mis. 1.300
/// bar terbaru. Permintaan terakhir diperkecil agar tidak mengambil lebih dari
/// perlu, dan tidak ada permintaan tambahan setelah batas tercapai.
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
  int? maksBaris,
}) async {
  if (ukuranHalaman < 1) {
    throw ArgumentError.value(ukuranHalaman, 'ukuranHalaman', 'harus >= 1');
  }
  if (maksBaris != null && maksBaris < 1) {
    throw ArgumentError.value(maksBaris, 'maksBaris', 'harus >= 1');
  }
  final hasil = <T>[];
  for (var halaman = 0; halaman < batasHalaman; halaman++) {
    final dari = hasil.length;
    var sampai = dari + ukuranHalaman - 1;
    if (maksBaris != null) {
      final sisa = maksBaris - dari;
      if (sisa < ukuranHalaman) sampai = dari + sisa - 1;
    }
    final baris = await ambil(dari, sampai);
    if (baris.isEmpty) return hasil;
    hasil.addAll(baris);
    if (maksBaris != null && hasil.length >= maksBaris) {
      return hasil.length == maksBaris ? hasil : hasil.sublist(0, maksBaris);
    }
  }
  throw StateError(
    'ambilBerhalaman melewati batas $batasHalaman halaman; '
    'periksa apakah server mengabaikan range().',
  );
}
