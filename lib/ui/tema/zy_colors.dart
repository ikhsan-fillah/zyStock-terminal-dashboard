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

  // Kotak "Batal bila".
  /// Latar kotak "Batal bila" (merah gelap).
  static const Color batalBg = Color(0xFF160D0F);

  /// Garis kotak "Batal bila".
  static const Color batalGaris = Color(0xFF4A2024);

  /// Teks isi kotak "Batal bila".
  static const Color batalTeks = Color(0xFFE3C4C6);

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

  // Panel statistik Berita (kanvas Berita).
  /// Segmen netral pada bar sentimen per saham.
  static const Color beritaNetral = Color(0xFF6E7F95);

  /// Batang berita per hari (selain hari terbaru).
  static const Color beritaBatang = Color(0xFF3B4B5E);

  // Broker flow (USULAN, docs/fase2 implementasi-tab-broker 5.5).
  /// Garis kelompok Big.
  static const Color flowBig = accent;

  /// Garis kelompok Ritel.
  static const Color flowRitel = warn;

  /// Palet garis broker, urut. Dipakai indeks bebas terkecil.
  static const List<Color> flowPalet = [
    Color(0xFF4FD1C5),
    Color(0xFFB49CFF),
    Color(0xFFFF7AB6),
    Color(0xFFA3E635),
    Color(0xFFE5E7EB),
    Color(0xFFC08457),
    Color(0xFF9CA3AF),
    Color(0xFFD946EF),
  ];

  // Fundamental (kanvas Detail 25 Nov, USULAN).
  /// Batang pendapatan.
  static const Color fundPendapatan = beritaNetral;

  /// Batang laba bersih.
  static const Color fundLaba = accent;

  /// Batang rugi (angkanya juga bertanda minus).
  static const Color fundRugi = down;

  /// Warna irisan pemegang saham, berputar.
  static const List<Color> donatPemegang = [accent, supportSr, ml, warn];

  /// Irisan "Publik lainnya".
  static const Color donatSisa = beritaBatang;

  // Tab Orbit (kanvas 3D, 1c).
  /// Latar kanvas Orbit.
  static const Color orbitLatar = Color(0xFF05080C);

  /// Pusat gradien radial latar Orbit.
  static const Color orbitLatarTengah = Color(0xFF0E1722);

  /// Panel kaca gelap yang melayang di atas kanvas Orbit (rgba 12,18,26,.82).
  static const Color orbitKaca = Color(0xD10C121A);

  /// Warna cincin sektor (11 sektor IDX-IC, urut A sampai K). Bukan warna naik
  /// atau turun: cincin tipis hanya penanda gugus, nama sektor selalu ada.
  static const List<Color> sektorOrbit = [
    Color(0xFFF2994A),
    Color(0xFFD4B483),
    Color(0xFF8FA3BF),
    Color(0xFF9BD36B),
    Color(0xFFE58BC2),
    Color(0xFF56CCF2),
    Color(0xFF5AAEFF),
    Color(0xFFB49CFF),
    Color(0xFF4FD1C5),
    Color(0xFFF2C94C),
    Color(0xFFC77DFF),
    Color(0xFF93A1B3),
  ];

  // Logo (konsep K13 "Z yang naik", PUTUSAN Ikhsan 6 Des 2026).
  /// Latar logo zyStock (lavender).
  static const Color logoLatar = Color(0xFFB8B2FF);

  /// Goresan huruf Z dan panah pada logo zyStock.
  static const Color logoGaris = Color(0xFF0E1220);
}
