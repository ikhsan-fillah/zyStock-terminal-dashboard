/// Aturan permintaan analisa swing: pesan penolakan dan kapan sebuah
/// permintaan dianggap masih menunggu. Murni Dart.
library;

/// Pesan bila [kode] valid tetapi belum punya data harga di zyStock (P12).
String pesanBelumBisaDianalisa(String kode) =>
    '$kode belum ada datanya di zyStock, jadi belum bisa dianalisa. '
    'Tambahkan dulu ke watchlist di tab Detail saham; data Yahoo akan diambil.';

/// Pesan bila yang dipilih adalah indeks (IHSG): analisa swing hanya untuk
/// saham.
const String pesanIndeksBukanSaham =
    'Analisa swing hanya untuk saham. Pilih satu saham dari daftar.';

DateTime _hari(DateTime t) => DateTime.utc(t.year, t.month, t.day);

/// Apakah permintaan yang dibuat untuk penutupan [tanggalAcuan] masih
/// menunggu hasil. Permintaan selesai (disetel ulang) begitu terbaca analisa
/// bertanggal sama atau lebih baru ([tanggalAnalisaTerbaru]); analisa lebih
/// lama tidak menjawab permintaan ini. Hanya tanggal kalender yang dibanding.
bool permintaanMasihMenunggu({
  required DateTime tanggalAcuan,
  DateTime? tanggalAnalisaTerbaru,
}) =>
    tanggalAnalisaTerbaru == null ||
    _hari(tanggalAnalisaTerbaru).isBefore(_hari(tanggalAcuan));
