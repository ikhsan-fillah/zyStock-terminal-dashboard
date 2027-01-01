/// Token warna app HP (PUTUSAN kanvas 6 Des 2026). Terpisah dari `ZyColors`
/// desktop. Satu-satunya berkas HP yang boleh memuat literal warna
/// (`test/kebijakan/warna_hanya_di_tema_test.dart`).
///
/// Lavender mirip warna ML di desktop. Karena itu tanda ML di HP tidak boleh
/// hanya mengandalkan warna: harus ada teks atau ikon.
library;

import 'package:flutter/painting.dart';

/// Warna app HP. Gelap saja (K6).
abstract final class WarnaSeluler {
  /// Latar dasar.
  static const Color dasar = Color(0xFF0E1220);

  /// Permukaan kartu.
  static const Color permukaan = Color(0xFF171D31);

  /// Permukaan bertingkat dua (tag redup, kartu basi).
  static const Color permukaan2 = Color(0xFF20273F);

  /// Permukaan bertingkat tiga (garis putus kartu kosong).
  static const Color permukaan3 = Color(0xFF2A3250);

  /// Garis pemisah.
  static const Color garis = Color(0xFF262D47);

  /// Teks utama.
  static const Color teks = Color(0xFFEEF0F8);

  /// Teks kedua.
  static const Color teks2 = Color(0xFFA9B0C8);

  /// Teks ketiga (catatan), dinaikkan agar kontras cukup.
  static const Color teks3 = Color(0xFF98A0BA);

  /// Blok hero dan pilihan aktif.
  static const Color lavender = Color(0xFFB8B2FF);

  /// Perlu perhatian (offline, basi).
  static const Color kunyit = Color(0xFFF5C451);

  /// Arah naik. Selalu bersama ikon tren dan tanda +.
  static const Color naik = Color(0xFF4BE3A0);

  /// Arah turun dan galat. Selalu bersama ikon atau teks.
  static const Color turun = Color(0xFFFF7A8A);

  /// Latar tag naik (14%).
  // MC5. Warna indikator, disalin dari `ZyColors` (WI) dengan nama sama.
  /// WI1. Garis %K.
  static const Color stochK = Color(0xFF2E9B57);

  /// WI1. Garis %D.
  static const Color stochD = Color(0xFFDB3030);

  /// WI2. Garis MACD.
  static const Color macdGaris = Color(0xFF2F6FED);

  /// WI2. Garis sinyal.
  static const Color macdSinyal = Color(0xFFDB3030);

  /// WI3. Batang di atas nol, membesar.
  static const Color histNaikKuat = Color(0xFF206559);

  /// WI3. Batang di atas nol, mengecil.
  static const Color histNaikPudar = Color(0xFF65827D);

  /// WI3. Batang di bawah nol, membesar.
  static const Color histTurunKuat = Color(0xFF8F3838);

  /// WI3. Batang di bawah nol, mengecil.
  static const Color histTurunPudar = Color(0xFF8D7576);

  /// WI6. Garis batas 80 dan 20.
  static const Color garisBatasStoch = Color(0xFF787B86);

  /// WI6. Pita 20 sampai 80.
  static const Color pitaStoch = Color(0xFF151D28);

  /// Level Fibonacci kunci (38,2% dan 61,8%), dari `ZyColors`.
  static const Color fiboKunci = Color(0xFFE6C15A);

  /// Level Fibonacci lain.
  static const Color fiboBiasa = Color(0xFFB59B4A);

  /// Level resist S/R, dari `ZyColors`.
  static const Color resistSr = Color(0xFFFF9F7A);

  /// Level support S/R (gambar 06).
  static const Color supportSr = Color(0xFF4FD1C5);

  /// MT4. Neon di belakang candle bertanda BUY.
  static const Color neonBuy = Color(0xFF14FFA0);

  /// MT4. Neon di belakang candle bertanda SELL.
  static const Color neonSell = Color(0xFFFF2E57);

  static const Color naikTipis = Color(0x244BE3A0);

  /// Latar tag turun (14%).
  static const Color turunTipis = Color(0x24FF7A8A);

  /// Isian grafik hero dan latar pilihan rentang di atas lavender (10%).
  static const Color isiGrafik = Color(0x1A0E1220);

  /// Latar tag "sebagian" (16%).
  static const Color kunyitTipis = Color(0x29F5C451);

  /// HU1. Jenuh bawah "Berbalik" dan latar tipisnya.
  static const Color berbalik = Color(0xFF7CC0FF);

  /// Latar tipis "Berbalik" (16%).
  static const Color berbalikTipis = Color(0x297CC0FF);

  /// HU1. Jenuh bawah "Batal" dan latar tipisnya.
  static const Color batal = Color(0xFFC3C9DB);

  /// Latar tipis "Batal" (16%).
  static const Color batalTipis = Color(0x29C3C9DB);

  /// Bayangan dock (45%).
  static const Color bayanganDock = Color(0x73000000);

  /// Garis tepi pil di atas lavender (35%).
  static const Color garisDiLavender = Color(0x590E1220);

  /// Arsir miring pada kartu basi (2,5%).
  static const Color arsirBasi = Color(0x06FFFFFF);

  /// Tirai gelap di belakang kartu Intip (UX4a).
  static const Color tirai = Color(0x8C060810);

  // Skala Peta panas, 9 tingkat (PUTUSAN D11-3, 11 Des 2026). Pasangan latar
  // dan teks dipakai lewat warna_peta_panas.dart.
  /// Peta panas turunSangat: latar.
  static const Color petaLatarTurunSangat = Color(0xFFFF6B7E);

  /// Peta panas turunSangat: teks.
  static const Color petaTeksTurunSangat = Color(0xFF0E1220);

  /// Peta panas turunBesar: latar.
  static const Color petaLatarTurunBesar = Color(0xFFD9475C);

  /// Peta panas turunBesar: teks.
  static const Color petaTeksTurunBesar = Color(0xFFFFFFFF);

  /// Peta panas turunSedang: latar.
  static const Color petaLatarTurunSedang = Color(0xFFA6384B);

  /// Peta panas turunSedang: teks.
  static const Color petaTeksTurunSedang = Color(0xFFFFFFFF);

  /// Peta panas turunKecil: latar.
  static const Color petaLatarTurunKecil = Color(0xFF6E2D3D);

  /// Peta panas turunKecil: teks.
  static const Color petaTeksTurunKecil = Color(0xFFF3D9DE);

  /// Peta panas datar: latar.
  static const Color petaLatarDatar = Color(0xFF343B55);

  /// Peta panas datar: teks.
  static const Color petaTeksDatar = Color(0xFFC9CEDF);

  /// Peta panas naikKecil: latar.
  static const Color petaLatarNaikKecil = Color(0xFF1F5747);

  /// Peta panas naikKecil: teks.
  static const Color petaTeksNaikKecil = Color(0xFFD8F5EA);

  /// Peta panas naikSedang: latar.
  static const Color petaLatarNaikSedang = Color(0xFF24855F);

  /// Peta panas naikSedang: teks.
  static const Color petaTeksNaikSedang = Color(0xFFFFFFFF);

  /// Peta panas naikBesar: latar.
  static const Color petaLatarNaikBesar = Color(0xFF2DB47D);

  /// Peta panas naikBesar: teks.
  static const Color petaTeksNaikBesar = Color(0xFF0E1220);

  /// Peta panas naikSangat: latar.
  static const Color petaLatarNaikSangat = Color(0xFF4BE3A0);

  /// Peta panas naikSangat: teks.
  static const Color petaTeksNaikSangat = Color(0xFF0E1220);

  // TT2: warna baru paket gerak dan chat. Biru Berbalik sudah ada di atas.

  /// Ungu, hanya tombol Tanya dan chat.
  static const Color ungu = Color(0xFFC27BFF);

  /// Gelembung pertanyaan chat.
  static const Color unguGelap = Color(0xFF46287A);

  /// Isi ungu di chat.
  static const Color unguIsi = Color(0xFF2E2458);

  /// Teks di atas isi ungu.
  static const Color unguTeks = Color(0xFFDCCBFF);

  /// Gradien tepi kotak tulis chat.
  static const Color unguTerang = Color(0xFFF0A6FF);

  /// Gradien tepi kotak tulis chat.
  static const Color unguSedang = Color(0xFFC26BFF);

  /// Gradien tepi kotak tulis chat.
  static const Color unguTua = Color(0xFF9A7BFF);

  /// Isi kaca dock dan lembar bawah (TT3).
  static const Color kaca = Color(0xB820273F);

  /// Tepi kaca.
  static const Color tepiKaca = Color(0x17FFFFFF);

  /// Bayangan kaca.
  static const Color bayanganKaca = Color(0x5204060D);

  /// Latar kotak peringatan.
  static const Color latarPeringatan = Color(0xFF2B2618);

  /// Garis broker di Broker flow (indeks palet 0 sampai 7). Tiga pertama dari
  /// kanvas; sisanya tambahan. Big memakai [lavender], Ritel [kunyit].
  static const List<Color> garisBroker = [
    naik,
    Color(0xFF7FD6FF),
    turun,
    Color(0xFFFFA45C),
    Color(0xFFE88BF0),
    Color(0xFFB7E36B),
    Color(0xFF6F9CFF),
    teks,
  ];
}
