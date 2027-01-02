/// Teks panel kalibrasi skor ML. Tanpa kata penilaian dan tanpa kalimat yang
/// terdengar seperti prediksi. Format angka Indonesia; data tidak ada ditulis
/// "-" dan nol sungguhan ditulis "0".
library;

import '../../core/format/format_angka.dart';
import '../../core/ml/kalibrasi.dart';
import '../../core/ml/rekam_jejak.dart';
import '../../core/swing/wilson.dart';

/// Penutup wajib panel.
const String teksEvaluasiHistoris =
    'Evaluasi historis atas prediksi yang sudah selesai, bukan prediksi.';

/// Rentang skor satu bin: "0,25–0,30", atau "0,50 ke atas" untuk bin terbuka.
String teksRentangBin(BinKalibrasi b) => b.terbuka
    ? '${formatDesimal(b.bawah, 2)} ke atas'
    : '${formatDesimal(b.bawah, 2)}–${formatDesimal(b.atas, 2)}';

/// Proporsi pecahan sebagai persen satu desimal, atau "-" bila tidak ada.
String teksProporsiBin(double? pecahan) =>
    pecahan == null ? teksKosong : '${formatDesimal(pecahan * 100, 1)}%';

/// Selang Wilson 95% sebagai "12–77%", atau "-" bila tidak ada.
String teksSelangBin(IntervalWilson? i) => i == null
    ? teksKosong
    : '${formatDesimal(i.bawah * 100, 0)}–${formatDesimal(i.atas * 100, 0)}%';

/// Baris keterangan model dan cakupan. Selalu menyebut "semua saham" supaya
/// panel tidak terbaca mengikuti saham terpilih.
String teksCakupan(String? versiModel) => versiModel == null
    ? 'Semua saham · model $teksKosong'
    : 'Semua saham · model $versiModel';

/// Penjelasan arti angka. Pembandingnya base rate, bukan 0,5.
String teksPenjelasanKalibrasi(HasilKalibrasi h) {
  final base = h.baseRateRata == null
      ? teksKosong
      : formatDesimal(h.baseRateRata, 3);
  return 'Pada tiap kelompok skor: berapa persen prediksi yang batas '
      'atasnya benar-benar tersentuh lebih dulu daripada batas bawah. '
      'Pembandingnya base rate (rata-rata $base), bukan 0,5.';
}

/// Isi banner SAMPEL KECIL.
String teksSampelKecil(HasilKalibrasi h) =>
    'Hanya ${formatInt(h.dipakai)} prediksi selesai yang dipakai (di bawah '
    '$ambangSampelKecil). Selang 95% lebar, dan prediksi pada hari yang '
    'berdekatan saling tumpang tindih, jadi angka per kelompok belum bisa '
    'dibaca sebagai pola.';

/// Keterangan baris yang dibuang.
String teksTidakDipakai(HasilKalibrasi h) =>
    'Tidak dipakai: ${formatInt(h.tidakDipakai)} (skor atau hasil nyata kosong)';

/// Ringkasan garis acuan.
String teksAcuan(HasilKalibrasi h) {
  final base = h.baseRateRata == null
      ? teksKosong
      : formatDesimal(h.baseRateRata, 3);
  return 'Garis putus: base rate rata-rata $base · '
      'garis titik: proporsi keseluruhan '
      '${teksProporsiBin(h.proporsiKeseluruhan)}';
}

/// Kalimat Semantics untuk grafik: membacakan nilai, bukan warna.
String teksSemantikKalibrasi(HasilKalibrasi h) {
  if (h.kosong) return 'Grafik kalibrasi skor ML: tidak ada data';
  final b = StringBuffer('Grafik kalibrasi skor ML. ')
    ..write('Base rate rata-rata ')
    ..write(h.baseRateRata == null ? teksKosong : formatDesimal(h.baseRateRata, 3))
    ..write('. Proporsi keseluruhan ')
    ..write(teksProporsiBin(h.proporsiKeseluruhan))
    ..write(' dari ${formatInt(h.dipakai)} prediksi. ');
  for (final k in h.bin) {
    b.write('Skor ${teksRentangBin(k)}: ');
    if (k.kosong) {
      b.write('tidak ada data. ');
    } else {
      b.write('${formatInt(k.n)} prediksi, '
          '${teksProporsiBin(k.proporsi)} tersentuh, '
          'selang 95% ${teksSelangBin(k.interval)}. ');
    }
  }
  return b.toString().trimRight();
}
