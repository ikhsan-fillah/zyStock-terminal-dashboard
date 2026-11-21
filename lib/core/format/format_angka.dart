/// Pemformat angka Indonesia: titik untuk ribuan, koma untuk desimal, dan
/// minus sebenarnya "−" (U+2212). Data kosong ditulis "-" (CLAUDE.md aturan d).
///
/// Semua pemformat menerima nilai nullable dan mengembalikan [teksKosong]
/// untuk null, NaN, dan tak hingga ([adaNilai] false). Angka 0 sungguhan
/// tetap ditulis "0" (atau "0,00" sesuai jumlah digit).
///
/// Pembulatan memakai `toStringAsFixed` Dart (setengah menjauhi nol pada
/// representasi biner double). Hasil yang membulat menjadi nol tidak pernah
/// diberi tanda minus: −0,001 dengan 2 digit ditulis "0,00".
library;

/// Teks untuk data kosong.
const String teksKosong = '-';

/// Minus sebenarnya (U+2212).
const String tandaMinus = '−';

/// Apakah [x] adalah angka yang bisa ditampilkan: bukan null, bukan NaN,
/// bukan tak hingga. Angka 0 mengembalikan true.
bool adaNilai(num? x) => x != null && x.isFinite;

/// Menyisipkan titik ribuan ke deretan digit [digit] (tanpa tanda).
String _kelompokkan(String digit) {
  final hasil = StringBuffer();
  for (var i = 0; i < digit.length; i++) {
    if (i > 0 && (digit.length - i) % 3 == 0) hasil.write('.');
    hasil.write(digit[i]);
  }
  return hasil.toString();
}

/// Pecahan hasil format: bagian bulat berkelompok, bagian desimal, dan
/// apakah angkanya membulat menjadi nol.
({String bulat, String desimal, bool nol}) _pecah(double x, int digit) {
  assert(digit >= 0, 'jumlah digit tidak boleh negatif');
  final teks = x.abs().toStringAsFixed(digit);
  final titik = teks.indexOf('.');
  final bulat = titik < 0 ? teks : teks.substring(0, titik);
  final desimal = titik < 0 ? '' : teks.substring(titik + 1);
  final nol = !teks.contains(RegExp('[1-9]'));
  return (bulat: _kelompokkan(bulat), desimal: desimal, nol: nol);
}

String _rakit(double x, int digit, {required bool plus}) {
  final p = _pecah(x, digit);
  final angka = p.desimal.isEmpty ? p.bulat : '${p.bulat},${p.desimal}';
  if (p.nol) return angka;
  if (x < 0) return '$tandaMinus$angka';
  return plus ? '+$angka' : angka;
}

/// Bilangan bulat berkelompok, mis. 1234567 menjadi "1.234.567".
/// Nilai pecahan dibulatkan. Minus memakai "−".
String formatInt(num? x) =>
    adaNilai(x) ? _rakit(x!.toDouble(), 0, plus: false) : teksKosong;

/// Desimal dengan [digit] angka di belakang koma, mis. (1234.5, 2) menjadi
/// "1.234,50".
String formatDesimal(num? x, int digit) =>
    adaNilai(x) ? _rakit(x!.toDouble(), digit, plus: false) : teksKosong;

/// Desimal bertanda: "+" untuk positif, "−" untuk negatif, tanpa tanda untuk
/// nol (termasuk yang membulat ke nol). Mis. (1.5, 2) menjadi "+1,50".
String formatTanda(num? x, int digit) =>
    adaNilai(x) ? _rakit(x!.toDouble(), digit, plus: true) : teksKosong;

/// Persen bertanda. [x] sudah dalam satuan persen (1.25 berarti 1,25%),
/// bukan pecahan (0.0125). Mis. (1.25, 2) menjadi "+1,25%".
String formatPersen(num? x, int digit) =>
    adaNilai(x) ? '${_rakit(x!.toDouble(), digit, plus: true)}%' : teksKosong;

/// Harga saham sebagai bilangan bulat, mis. 9875 menjadi "9.875".
/// Untuk indeks (IHSG, 2 desimal) pakai [formatHargaKode].
String formatHarga(num? harga) => formatInt(harga);

/// Harga menurut jenis kode: indeks (berawalan "^") 2 desimal (USULAN),
/// saham bilangan bulat.
String formatHargaKode(String kode, num? harga) =>
    kode.startsWith('^') ? formatDesimal(harga, 2) : formatHarga(harga);

/// Volume dari LEMBAR menjadi lot (1 lot = 100 lembar), dibulatkan ke bawah.
/// `price_history.volume` di database dalam LEMBAR, bukan lot.
/// Mis. 1234599 lembar menjadi "12.345".
String formatLot(num? lembar) {
  if (!adaNilai(lembar)) return teksKosong;
  return formatInt((lembar!.toDouble() / 100).floor());
}
