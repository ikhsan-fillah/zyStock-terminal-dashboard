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
  static const Color naikTipis = Color(0x244BE3A0);

  /// Latar tag turun (14%).
  static const Color turunTipis = Color(0x24FF7A8A);

  /// Isian grafik hero dan latar pilihan rentang di atas lavender (10%).
  static const Color isiGrafik = Color(0x1A0E1220);

  /// Latar tag "sebagian" (16%).
  static const Color kunyitTipis = Color(0x29F5C451);

  /// Latar dock mengambang (96%).
  static const Color dock = Color(0xF520273F);

  /// Bayangan dock (45%).
  static const Color bayanganDock = Color(0x73000000);

  /// Garis tepi pil di atas lavender (35%).
  static const Color garisDiLavender = Color(0x590E1220);

  /// Arsir miring pada kartu basi (2,5%).
  static const Color arsirBasi = Color(0x06FFFFFF);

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

  /// Latar sembilan langkah skala peta panas, dari turun kuat (kiri) ke naik
  /// kuat (kanan), seperti desain PetaPanas.
  static const List<Color> skalaPetaLatar = [
    Color(0xFFFF6B7E),
    Color(0xFFD9475C),
    Color(0xFFA6384B),
    Color(0xFF6E2D3D),
    Color(0xFF343B55),
    Color(0xFF1F5747),
    Color(0xFF24855F),
    Color(0xFF2DB47D),
    Color(0xFF4BE3A0),
  ];

  /// Teks di atas tiap langkah [skalaPetaLatar], dipilih agar terbaca.
  static const List<Color> skalaPetaTeks = [
    Color(0xFF0E1220),
    Color(0xFFFFFFFF),
    Color(0xFFFFFFFF),
    Color(0xFFF3D9DE),
    Color(0xFFC9CEDF),
    Color(0xFFD8F5EA),
    Color(0xFFFFFFFF),
    Color(0xFF0E1220),
    Color(0xFF0E1220),
  ];
}
