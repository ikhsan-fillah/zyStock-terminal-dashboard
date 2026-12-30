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

  // Desain desktop 28 Des (DD11, DD12). USULAN: nama gaya.

  /// Judul panel desktop (12,5, tebal 600), ditulis seperti kalimat.
  static const TextStyle judulPanel = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    color: ZyColors.text,
    height: 1.3,
  );

  /// Judul "Pemindai saham" saja (14, tebal 600).
  static const TextStyle judulPanelBesar = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: ZyColors.text,
    height: 1.3,
  );

  /// Keterangan di samping judul dan label kecil (11,5).
  static const TextStyle keterangan = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    color: ZyColors.dim,
    height: 1.3,
  );

  /// Tab utama yang tidak dipilih (12,5).
  static const TextStyle tab = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    color: ZyColors.tabPasif,
    height: 1.3,
  );

  /// Tab utama yang dipilih (12,5, tebal 600).
  static const TextStyle tabTerpilih = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    color: ZyColors.tabAktif,
    height: 1.3,
  );

  /// Tag di bar saham (11,5, tebal 600). Warnanya menurut tag.
  static const TextStyle labelStatus = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  /// Kode saham di bar saham (22, mono tebal).
  static const TextStyle kodeBar = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: cadangan,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: ZyColors.text,
    fontFeatures: _tabular,
    height: 1.3,
  );

  /// Harga di bar saham (22, mono).
  static const TextStyle hargaBar = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: cadangan,
    fontSize: 22,
    fontWeight: FontWeight.w500,
    color: ZyColors.text,
    fontFeatures: _tabular,
    height: 1.3,
  );

  /// Ubah harian di bar saham (13, mono).
  static const TextStyle ubahBar = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: cadangan,
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: ZyColors.text,
    fontFeatures: _tabular,
    height: 1.3,
  );

  /// Angka, kode, dan kolom cari di pemilih saham (12,5, mono).
  static const TextStyle isiPemilih = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: cadangan,
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    color: ZyColors.text,
    fontFeatures: _tabular,
    height: 1.3,
  );

  /// Nama app di bar perintah (15, mono tebal).
  static const TextStyle namaApp = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: cadangan,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: ZyColors.accent,
    height: 1.3,
  );

  /// Angka dan tanggal pendamping (11, mono redup).
  static const TextStyle angkaKecil = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: cadangan,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: ZyColors.dim,
    fontFeatures: _tabular,
    height: 1.3,
  );

  /// Kode di ubin Peta panas (11, mono tebal; kanvas 05). Warna diberi ubin.
  static const TextStyle ubinKode = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: cadangan,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: ZyColors.text,
    fontFeatures: _tabular,
    height: 1.25,
  );

  /// Persen di ubin Peta panas (10,5, mono tebal; kanvas 05).
  static const TextStyle ubin = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: cadangan,
    fontSize: 10.5,
    fontWeight: FontWeight.w600,
    color: ZyColors.text,
    fontFeatures: _tabular,
    height: 1.25,
  );

  /// Label seksi di dalam panel (11, tebal 600, jarak huruf 0,07em). Judul
  /// panel memakai [judulPanel].
  static const TextStyle panelJudul = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 11 * 0.07,
    color: ZyColors.dim,
    height: 1.2,
  );

  /// Catatan dan sumber (11, sans).
  static const TextStyle catatan = TextStyle(
    fontFamily: sans,
    fontFamilyFallback: cadangan,
    fontSize: 11, // DD17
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
