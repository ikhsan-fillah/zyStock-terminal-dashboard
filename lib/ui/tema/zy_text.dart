/// Gaya teks zyStock (Lampiran C.2). Sans untuk teks dan label; Mono dengan
/// angka tabular untuk semua angka dan kode.
library;

import 'package:flutter/painting.dart';

import 'zy_colors.dart';

/// Skala tipografi zyStock.
abstract final class ZyText {
  /// Keluarga fonta Sans (dibundel di assets/fonts).
  static const String sans = 'IBMPlexSans';

  /// Keluarga fonta Mono (dibundel di assets/fonts).
  static const String mono = 'IBMPlexMono';

  /// Glif bentuk (▲ ▼ ◆ ● ◐ ○ ✓ ✗) yang tidak ada di Plex jatuh ke fonta
  /// sistem Windows. Perlu ditinjau ulang saat macOS dikerjakan.
  static const List<String> cadangan = ['Segoe UI Symbol', 'Segoe UI'];

  /// Angka tabular supaya kolom angka rata.
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  /// Judul besar (26, sans).
  static const TextStyle judulBesar = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    color: ZyColors.text,
    height: 1.15,
  );

  /// Kode saham besar (26, mono).
  static const TextStyle kodeBesar = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: cadangan,
    fontSize: 26,
    fontWeight: FontWeight.w600,
    color: ZyColors.text,
    fontFeatures: _tabular,
    height: 1.15,
  );

  /// Harga utama (26, mono).
  static const TextStyle hargaBesar = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: cadangan,
    fontSize: 26,
    fontWeight: FontWeight.w500,
    color: ZyColors.text,
    fontFeatures: _tabular,
    height: 1.15,
  );

  /// Judul isi (13, sans tebal).
  static const TextStyle judulIsi = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: ZyColors.text,
    height: 1.3,
  );

  /// Angka kunci (13, mono).
  static const TextStyle angkaKunci = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: cadangan,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: ZyColors.text,
    fontFeatures: _tabular,
    height: 1.3,
  );

  /// Isi tabel (12, sans).
  static const TextStyle isiTabel = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: ZyColors.text,
    height: 1.3,
  );

  /// Angka dan kode di isi tabel (12, mono).
  static const TextStyle isiTabelAngka = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: cadangan,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: ZyColors.text,
    fontFeatures: _tabular,
    height: 1.3,
  );

  /// Isi tabel rapat (11,5, sans).
  static const TextStyle isiTabelRapat = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    color: ZyColors.text,
    height: 1.3,
  );

  /// Judul panel (11, tebal 600, jarak huruf 0,07em). Teksnya dikapitalkan
  /// oleh pemanggil (lihat ZyPanel).
  static const TextStyle panelJudul = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 11 * 0.07,
    color: ZyColors.dim,
    height: 1.2,
  );

  /// Catatan dan sumber (10,5, sans).
  static const TextStyle catatan = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 10.5,
    fontWeight: FontWeight.w400,
    color: ZyColors.mute,
    height: 1.3,
  );

  /// Teks tag (10, sans tebal).
  static const TextStyle tag = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.4,
    color: ZyColors.dim,
    height: 1.2,
  );
}
