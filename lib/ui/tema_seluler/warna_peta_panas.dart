/// Skala warna Peta panas, 9 tingkat (PUTUSAN D11-3, 11 Des 2026). Sama untuk
/// HP dan desktop. Persen selalu ikut ditulis di kotak: warna bukan satu-satunya
/// penanda (aturan f).
library;

import 'dart:ui' show Color;

import 'warna_seluler.dart';

/// Latar dan teks satu kotak.
typedef WarnaPetaPanas = ({Color latar, Color teks});

/// Satu tingkat skala.
enum TingkatPetaPanas {
  /// Turun lebih dari 5,5%.
  turunSangat(
    WarnaSeluler.petaLatarTurunSangat,
    WarnaSeluler.petaTeksTurunSangat,
    'turun lebih dari 5,5%',
  ),

  /// Turun 3,5% sampai 5,5%.
  turunBesar(
    WarnaSeluler.petaLatarTurunBesar,
    WarnaSeluler.petaTeksTurunBesar,
    'turun 3,5% sampai 5,5%',
  ),

  /// Turun 1,5% sampai 3,5%.
  turunSedang(
    WarnaSeluler.petaLatarTurunSedang,
    WarnaSeluler.petaTeksTurunSedang,
    'turun 1,5% sampai 3,5%',
  ),

  /// Turun sampai 1,5%.
  turunKecil(
    WarnaSeluler.petaLatarTurunKecil,
    WarnaSeluler.petaTeksTurunKecil,
    'turun sampai 1,5%',
  ),

  /// Tepat 0,00%.
  datar(WarnaSeluler.petaLatarDatar, WarnaSeluler.petaTeksDatar, 'datar'),

  /// Naik sampai 1,5%.
  naikKecil(
    WarnaSeluler.petaLatarNaikKecil,
    WarnaSeluler.petaTeksNaikKecil,
    'naik sampai 1,5%',
  ),

  /// Naik 1,5% sampai 3,5%.
  naikSedang(
    WarnaSeluler.petaLatarNaikSedang,
    WarnaSeluler.petaTeksNaikSedang,
    'naik 1,5% sampai 3,5%',
  ),

  /// Naik 3,5% sampai 5,5%.
  naikBesar(
    WarnaSeluler.petaLatarNaikBesar,
    WarnaSeluler.petaTeksNaikBesar,
    'naik 3,5% sampai 5,5%',
  ),

  /// Naik lebih dari 5,5%.
  naikSangat(
    WarnaSeluler.petaLatarNaikSangat,
    WarnaSeluler.petaTeksNaikSangat,
    'naik lebih dari 5,5%',
  );

  const TingkatPetaPanas(this.latar, this.teks, this.keterangan);

  /// Warna latar kotak.
  final Color latar;

  /// Warna teks di atas [latar].
  final Color teks;

  /// Kata untuk pembaca layar dan legenda.
  final String keterangan;

  /// Pasangan warna.
  WarnaPetaPanas get warna => (latar: latar, teks: teks);
}

/// Tingkat untuk [persen], atau null bila datanya tidak ada (kotak garis
/// putus-putus "-", aturan d).
///
/// Nilai dibulatkan ke 2 desimal, sama dengan yang ditulis di kotak, supaya
/// warna tidak berbeda dari angka yang terbaca. Nilai TEPAT di batas masuk
/// tingkat yang lebih dekat ke nol: +1,50 ke "naik sampai 1,5%", −5,50 ke
/// "turun 3,5% sampai 5,5%". Tingkat paling luar berarti melewati 5,5%.
TingkatPetaPanas? tingkatPetaPanas(double? persen) {
  if (persen == null || persen.isNaN) return null;
  final r = (persen * 100).round() / 100;
  if (r == 0) return TingkatPetaPanas.datar;
  if (r < 0) {
    if (r < -5.5) return TingkatPetaPanas.turunSangat;
    if (r < -3.5) return TingkatPetaPanas.turunBesar;
    if (r < -1.5) return TingkatPetaPanas.turunSedang;
    return TingkatPetaPanas.turunKecil;
  }
  if (r <= 1.5) return TingkatPetaPanas.naikKecil;
  if (r <= 3.5) return TingkatPetaPanas.naikSedang;
  if (r <= 5.5) return TingkatPetaPanas.naikBesar;
  return TingkatPetaPanas.naikSangat;
}

/// Latar dan teks untuk [persen]; null bila tidak ada data.
WarnaPetaPanas? warnaPetaPanas(double? persen) =>
    tingkatPetaPanas(persen)?.warna;
