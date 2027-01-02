/// Pemformat angka fundamental (D5). Murni Dart. Data tidak ada ditulis "-".
library;

import '../format/format_angka.dart';

/// Rasio dua desimal, mis. "12,05" (PER, PBV, DER).
String teksRasio(double? x) => formatDesimal(x, 2);

/// Pecahan 0-1 sebagai persen dua desimal, mis. 0.0622 menjadi "6,22%". Nol
/// sungguhan "0,00%" (PUTUSAN 25 Nov 2026), tidak ada data "-".
String teksPersenPecahan(double? pecahan) =>
    adaNilai(pecahan) ? '${formatDesimal(pecahan! * 100, 2)}%' : teksKosong;

/// Kapitalisasi dalam rupiah: triliun ("Rp 715,0 T") atau miliar
/// ("Rp 850,0 B") bila di bawah satu triliun. Huruf satuan sama dengan angka
/// ringkas di panel broker (B miliar, T triliun). USULAN.
String teksKapitalisasi(double? rupiah) {
  if (!adaNilai(rupiah)) return teksKosong;
  final x = rupiah!;
  // 999,95 miliar ke atas membulat menjadi 1,0 triliun.
  if (x >= 999.95e9) return 'Rp ${formatDesimal(x / 1e12, 1)} T';
  if (x >= 1e9) return 'Rp ${formatDesimal(x / 1e9, 1)} B';
  return 'Rp ${formatInt(x)}';
}
