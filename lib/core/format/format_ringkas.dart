/// Angka ringkas ala terminal. Murni Dart.
library;

import 'format_angka.dart';

/// Angka ringkas ala tabel terminal Stockbit untuk nilai rupiah dan lot:
/// "246,5M", "6,4B", "164,4K", "5K" (satu desimal, ",0" dibuang); di bawah
/// seribu ditulis penuh ("360"). null menjadi "-" (bukan 0), 0 sungguhan "0".
///
/// Huruf satuan sama dengan terminal (K ribu, M juta, B miliar, T triliun),
/// tetapi desimalnya memakai koma Indonesia (aturan g). Nilai yang membulat ke
/// 1.000 satuan naik ke satuan berikutnya (999,96M menjadi "1B").
String teksRingkas(double? nilai) {
  if (!adaNilai(nilai)) return teksKosong;
  final tanda = nilai! < 0 ? tandaMinus : '';
  final mutlak = nilai.abs();
  if (mutlak < 1000) return '$tanda${formatInt(mutlak)}';
  const satuan = [(1e3, 'K'), (1e6, 'M'), (1e9, 'B'), (1e12, 'T')];
  var i = 0;
  while (i < satuan.length - 1 && mutlak >= satuan[i + 1].$1) {
    i++;
  }
  // Pembulatan satu desimal yang mencapai 1.000 pindah ke satuan berikutnya.
  if (i < satuan.length - 1 &&
      double.parse((mutlak / satuan[i].$1).toStringAsFixed(1)) >= 1000) {
    i++;
  }
  final angka = formatDesimal(mutlak / satuan[i].$1, 1);
  final ringkas = angka.endsWith(',0')
      ? angka.substring(0, angka.length - 2)
      : angka;
  return '$tanda$ringkas${satuan[i].$2}';
}
