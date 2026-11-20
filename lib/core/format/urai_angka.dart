/// Pembaca angka yang diketik pengguna (kebalikan pemformat Indonesia).
/// Murni Dart.
library;

final RegExp _ribuan = RegExp(r'^\d{1,3}(\.\d{3})+$');
final RegExp _bulat = RegExp(r'^\d+$');
final RegExp _desimal = RegExp(r'^\d+\.\d+$');

/// Membaca angka positif dari [masukan] yang diketik pengguna. Mengembalikan
/// null bila bukan angka, nol, atau negatif (tidak menebak).
///
/// Aturan titik dan koma (format Indonesia lebih dulu):
/// - ada koma: koma adalah desimal dan titik adalah pemisah ribuan
///   ("9.450,5" jadi 9450,5);
/// - tanpa koma, titik yang membagi tiga digit ("9.450", "1.234.567")
///   dibaca pemisah ribuan;
/// - tanpa koma, satu titik lain ("945.5") dibaca desimal.
///
/// Jadi "9.450" berarti 9450, bukan 9,45. Spasi di ujung diabaikan.
double? uraiAngka(String? masukan) {
  final bersih = masukan?.trim() ?? '';
  if (bersih.isEmpty) return null;

  final String baku;
  if (bersih.contains(',')) {
    if (','.allMatches(bersih).length != 1) return null;
    final bagian = bersih.split(',');
    final bulat = bagian[0].replaceAll('.', '');
    if (bagian[0].contains('.') && !_ribuan.hasMatch(bagian[0])) return null;
    baku = '$bulat.${bagian[1]}';
  } else if (_ribuan.hasMatch(bersih)) {
    baku = bersih.replaceAll('.', '');
  } else {
    baku = bersih;
  }

  if (!_bulat.hasMatch(baku) && !_desimal.hasMatch(baku)) return null;
  final nilai = double.tryParse(baku);
  if (nilai == null || !nilai.isFinite || nilai <= 0) return null;
  return nilai;
}
