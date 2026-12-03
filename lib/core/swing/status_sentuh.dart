/// Status sentuhan sebuah analisa swing terhadap harga akhir hari: kolom
/// `status` di tabel `swing_status` (USULAN, `docs/swing/`). Dihitung di
/// database; aplikasi hanya menampilkannya.
library;

import 'package:flutter/foundation.dart' show debugPrint;

/// Status sentuhan.
///
/// PERLU KEPUTUSAN (aturan e): ini enum KEDUA selain
/// `FreshnessStatus` (`segar`, `sebagian`, `basi`, `kosong`, `dimatikan`).
/// Ikhsan belum memutuskan apakah digabung; sampai itu dibuat terpisah karena
/// artinya status sentuhan, bukan status data.
enum StatusSentuh {
  /// Harga belum masuk zona entry.
  menungguEntry('menunggu_entry', 'MENUNGGU', 'Menunggu entry', false),

  /// Zona entry tersentuh.
  entryTersentuh('entry_tersentuh', 'ENTRY', 'Entry tersentuh', false),

  /// TP1 tersentuh.
  tp1Tersentuh('tp1_tersentuh', 'TP1', 'TP1 tersentuh', true),

  /// TP2 tersentuh.
  tp2Tersentuh('tp2_tersentuh', 'TP2', 'TP2 tersentuh', true),

  /// SL tersentuh.
  slTersentuh('sl_tersentuh', 'SL', 'SL tersentuh', true),

  /// TP tersentuh sebelum zona entry (keputusan Ikhsan 3 Des 2026: setup yang
  /// terlewat, bukan TP tercapai).
  terlewat('terlewat', 'TERLEWAT', 'Terlewat', true),

  /// SL tersentuh atau penutupan di bawah `level_batal` sebelum masuk zona
  /// entry.
  batalSebelumEntry(
    'batal_sebelum_entry',
    'BATAL',
    'Batal sebelum entry',
    true,
  ),

  /// SL dan target tersentuh di hari yang sama; urutan tidak diketahui.
  ambigu('ambigu', 'AMBIGU', 'Ambigu', true),

  /// Zona entry tidak tersentuh dalam 10 bar bursa.
  kedaluwarsa('kedaluwarsa', 'KEDALUWARSA', 'Kedaluwarsa', true),

  /// Teks database null atau tidak dikenal. Tampil "-", tidak pernah sebagai
  /// status lain.
  tidakDikenal(null, '-', 'Status tidak dikenal', false);

  const StatusSentuh(
    this.teksDb,
    this.tag,
    this.nama,
    this.menuntutKeputusan,
  );

  /// Teks di database; null untuk [tidakDikenal].
  final String? teksDb;

  /// Teks tag yang terlihat (aturan f: bukan hanya warna).
  final String tag;

  /// Nama lengkap untuk pembaca layar dan keterangan ("TP1 tersentuh").
  final String nama;

  /// Apakah status ini menuntut keputusan Ikhsan (banner kuning dan masuk
  /// antrean). Benar untuk semua kecuali [menungguEntry] dan [entryTersentuh].
  /// [tidakDikenal] tidak menuntut apa pun karena artinya tidak diketahui.
  final bool menuntutKeputusan;

  /// Memetakan teks database. Null atau teks tak dikenal menjadi
  /// [tidakDikenal] dan dicatat di log; tidak melempar dan tidak menebak.
  static StatusSentuh dariTeks(String? teks) {
    final bersih = teks?.trim();
    for (final s in StatusSentuh.values) {
      if (s.teksDb != null && s.teksDb == bersih) return s;
    }
    debugPrint(
      'swing_status: status ${teks == null ? 'null' : '"$teks"'} tidak '
      'dikenal, ditampilkan sebagai "-"',
    );
    return StatusSentuh.tidakDikenal;
  }
}
