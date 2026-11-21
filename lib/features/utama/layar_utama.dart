import 'package:flutter/material.dart';

import '../berita/panel_berita.dart';
import '../swing/panel_swing_ringkas.dart';
import 'panel_chart.dart';
import 'panel_watchlist.dart';
import 'tabel_pemindai.dart';
import 'ml/panel_ml.dart';
import 'teknikal/panel_teknikal.dart';

/// Ukuran tata letak Utama (PUTUSAN, Lampiran C.3), dalam piksel logis.
abstract final class UkuranUtama {
  /// Tinggi baris 1 (watchlist | chart | analisa swing).
  static const double tinggiBaris1 = 580;

  /// Tinggi baris 2 (ringkasan teknikal | ML | berita).
  static const double tinggiBaris2 = 340;

  /// Lebar kolom watchlist dan ringkasan teknikal.
  static const double kolomKiri = 290;

  /// Lebar kolom analisa swing.
  static const double lebarSwing = 370;

  /// Lebar kolom ML.
  static const double lebarMl = 560;

  /// Jarak antarpanel.
  static const double jarak = 6;
}

/// Layar Utama, dibuka pada IHSG. Semua panel mengikuti saham terpilih.
///
/// Baris 1 (580): watchlist 290 | chart fleksibel | analisa swing 370.
/// Baris 2 (340): ringkasan teknikal 290 | ML 560 | berita fleksibel.
/// Baris 3: pemindai watchlist. Layar boleh panjang dan digulir.
class LayarUtama extends StatelessWidget {
  /// Membuat layar Utama.
  const LayarUtama({super.key});

  @override
  Widget build(BuildContext context) {
    const j = UkuranUtama.jarak;
    return const SingleChildScrollView(
      padding: EdgeInsets.all(j),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: UkuranUtama.tinggiBaris1,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(width: UkuranUtama.kolomKiri, child: PanelWatchlist()),
                SizedBox(width: j),
                Expanded(child: PanelChart()),
                SizedBox(width: j),
                SizedBox(
                  width: UkuranUtama.lebarSwing,
                  child: PanelSwingRingkas(),
                ),
              ],
            ),
          ),
          SizedBox(height: j),
          SizedBox(
            height: UkuranUtama.tinggiBaris2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: UkuranUtama.kolomKiri,
                  child: PanelTeknikal(),
                ),
                SizedBox(width: j),
                SizedBox(
                  width: UkuranUtama.lebarMl,
                  child: PanelMl(),
                ),
                SizedBox(width: j),
                Expanded(child: PanelBerita()),
              ],
            ),
          ),
          SizedBox(height: j),
          TabelPemindai(),
        ],
      ),
    );
  }
}
