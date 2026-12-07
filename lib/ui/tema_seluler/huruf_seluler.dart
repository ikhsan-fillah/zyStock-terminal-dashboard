/// Huruf app HP: Bricolage Grotesque (judul, angka besar) dan Plus Jakarta Sans
/// (isi), dibundel di `assets/fonts/seluler/`. Tidak ada unduhan saat jalan.
/// Tanpa label huruf kapital.
///
/// Skala: 12 / 13 / 15 / 17 / 20 / 24 / 32 / 44 / 64 / 96 / 120.
library;

import 'package:flutter/painting.dart';

/// Pembuat gaya huruf. Kedua fonta berkas variabel, jadi berat dipasang lewat
/// `fontWeight` sekaligus sumbu `wght`.
abstract final class HurufSeluler {
  /// Keluarga fonta judul.
  static const String keluargaJudul = 'BricolageGrotesque';

  /// Keluarga fonta isi.
  static const String keluargaIsi = 'PlusJakartaSans';

  static const List<FontFeature> _angkaRata = [
    FontFeature.tabularFigures(),
    FontFeature.liningFigures(),
  ];

  /// Judul dan angka besar.
  static TextStyle judul(
    double ukuran, {
    FontWeight berat = FontWeight.w800,
    Color? warna,
    double tinggi = 1.1,
  }) => TextStyle(
    fontFamily: keluargaJudul,
    fontSize: ukuran,
    fontWeight: berat,
    fontVariations: [
      FontVariation('wght', berat.value.toDouble()),
      // Padanan `font-optical-sizing: auto` di desain.
      FontVariation('opsz', ukuran.clamp(12, 96).toDouble()),
    ],
    letterSpacing: -0.02 * ukuran,
    height: tinggi,
    color: warna,
    fontFeatures: _angkaRata,
  );

  /// Teks isi. Angka memakai lebar rata (tabular).
  static TextStyle isi(
    double ukuran, {
    FontWeight berat = FontWeight.w500,
    Color? warna,
    double tinggi = 1.45,
  }) => TextStyle(
    fontFamily: keluargaIsi,
    fontSize: ukuran,
    fontWeight: berat,
    fontVariations: [FontVariation('wght', berat.value.toDouble())],
    height: tinggi,
    color: warna,
    fontFeatures: _angkaRata,
  );
}
