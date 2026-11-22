/// Semua warna zyStock. SATU-SATUNYA tempat nilai hex boleh ada
/// (docs/fase1/prompt-fase1-build.md Lampiran C.1).
library;

import 'package:flutter/painting.dart';

/// Palet zyStock. Semua anggota statis dan konstan.
abstract final class ZyColors {
  // Latar dan garis.
  /// Latar jendela dan kolom input.
  static const Color bg0 = Color(0xFF0A0E13);

  /// Bar atas, tab, bar status.
  static const Color bg1 = Color(0xFF0D1319);

  /// Latar panel.
  static const Color panel = Color(0xFF10161D);

  /// Baris terpilih dan tombol aktif.
  static const Color rowSel = Color(0xFF17212C);

  /// Garis panel.
  static const Color line = Color(0xFF222C38);

  /// Garis kontrol (tombol, input).
  static const Color lineControl = Color(0xFF2C3846);

  /// Garis grid chart.
  static const Color gridLine = Color(0xFF1A232E);

  /// Garis pemisah antarbaris tabel.
  static const Color rowLine = Color(0xFF18212B);

  // Teks.
  /// Teks utama.
  static const Color text = Color(0xFFDCE4EE);

  /// Teks terang sekunder.
  static const Color textBright = Color(0xFFB9C5D3);

  /// Teks redup.
  static const Color dim = Color(0xFF93A1B3);

  /// Teks paling redup (catatan, sumber).
  static const Color mute = Color(0xFF7D8B9E);

  // Semantik.
  /// Naik.
  static const Color up = Color(0xFF3DD68C);

  /// Turun.
  static const Color down = Color(0xFFFF6B6B);

  /// Peringatan, sebagian, MA20.
  static const Color warn = Color(0xFFF2B544);

  /// Aksen, MA50, fokus keyboard.
  static const Color accent = Color(0xFF5AAEFF);

  /// ML dan RSI.
  static const Color ml = Color(0xFFB49CFF);

  /// TP2 (hijau muda) di donat swing.
  static const Color tp2 = Color(0xFFA8F0CF);

  /// Garis support (S/R pivot) di chart Detail.
  static const Color supportSr = Color(0xFF4FD1C5);

  /// Garis resistance (S/R pivot) di chart Detail.
  static const Color resistSr = Color(0xFFFF9F7A);

  /// Level Fibonacci kunci (38,2% dan 61,8%).
  static const Color fiboKunci = Color(0xFFE6C15A);

  /// Level Fibonacci lain.
  static const Color fiboBiasa = Color(0xFFB59B4A);

  // Tag: pasangan latar dan teks.
  /// Tag segar: latar.
  static const Color tagSegarBg = Color(0xFF10281D);

  /// Tag segar: teks.
  static const Color tagSegarFg = Color(0xFF3DD68C);

  /// Tag sebagian: latar.
  static const Color tagSebagianBg = Color(0xFF3A2B0E);

  /// Tag sebagian: teks.
  static const Color tagSebagianFg = Color(0xFFF2B544);

  /// Tag basi/negatif: latar.
  static const Color tagNegBg = Color(0xFF3A1717);

  /// Tag basi/negatif: teks.
  static const Color tagNegFg = Color(0xFFFF8A8A);

  /// Tag kosong/info: latar.
  static const Color tagInfoBg = Color(0xFF1B2430);

  /// Tag kosong/info: teks.
  static const Color tagInfoFg = Color(0xFF93A1B3);

  /// Tag ML: latar.
  static const Color tagMlBg = Color(0xFF1E1A33);

  /// Tag ML: teks.
  static const Color tagMlFg = Color(0xFFB49CFF);

  /// Tag teknikal: latar.
  static const Color tagTeknikalBg = Color(0xFF16283D);

  /// Tag teknikal: teks.
  static const Color tagTeknikalFg = Color(0xFF5AAEFF);

  // Peringatan jujur.
  /// Kotak peringatan jujur: latar.
  static const Color warnBoxBg = Color(0xFF2A2410);

  /// Kotak peringatan jujur: garis.
  static const Color warnBoxLine = Color(0xFF4A3D14);

  /// Kotak peringatan jujur: teks.
  static const Color warnBoxText = Color(0xFFE6D3A0);

  // Batang volume/histogram redup.
  /// Batang naik redup.
  static const Color volUp = Color(0xFF2A7A56);

  /// Batang turun redup.
  static const Color volDown = Color(0xFF8F4343);
}
