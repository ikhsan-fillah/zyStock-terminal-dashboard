/// Kalimat ML yang wajib sama di desktop dan HP. Murni Dart.
library;

import '../format/format_angka.dart';
import 'rekam_jejak.dart';

/// Peringatan wajib di panel ML (kontrak: sinyal selalu disertai base rate
/// dan label ini).
const String teksBukanSaran = 'Bukan saran investasi.';

/// Kalimat rekam jejak di bawah skor. Jumlah dihitung dari data,
/// tidak pernah ditulis tetap. N = 0: "-".
String teksRekamJejak(RekamJejak r) {
  if (r.kosong) {
    return 'Rekam jejak live: $teksKosong. Belum ada prediksi yang selesai '
        '(hasil nyata baru terisi setelah hari ke-10).';
  }
  final i = r.interval!;
  final a = formatDesimal(i.bawah * 100, 0);
  final b = formatDesimal(i.atas * 100, 0);
  final dasar =
      'Rekam jejak live: ${formatInt(r.menang)} dari '
      '${formatInt(r.selesai)} (${formatDesimal(r.persen, 1)}%). '
      'Interval 95% sekitar $a–$b%';
  final sedikit = r.terlaluSedikit
      ? ' Jumlahnya terlalu sedikit (kurang dari $ambangSampelKecil).'
      : '';
  if (r.intervalMencakup(0.5)) {
    return '$dasar, jadi belum bisa disimpulkan model ini lebih baik dari '
        'tebakan.$sedikit';
  }
  return '$dasar, tidak mencakup 50%. Itu belum cukup untuk menyimpulkan: '
      'sampel kecil, antarprediksi tidak saling bebas, dan biaya ikut '
      'menentukan.$sedikit';
}
