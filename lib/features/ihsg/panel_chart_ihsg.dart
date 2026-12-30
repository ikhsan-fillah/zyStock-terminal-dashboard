import 'package:flutter/material.dart';

import '../../core/chart/zoom_chart.dart' show zoomIhsg;
import '../../core/idx/kode_saham.dart';
import '../../ui/komponen/zy_panel.dart';
import '../utama/chart/chart_harga.dart';

/// DD52. Chart IHSG tanpa judul panel: baris pertamanya toolbar (1B 3B 6B 1T,
/// MA20, MA50, Stoch RSI, Vol). Rentang dan zoom memakai [zoomIhsg].
class PanelChartIhsg extends StatelessWidget {
  /// Membuat panel.
  const PanelChartIhsg({super.key});

  /// Tinggi area gambar di kanvas 05.
  static const double tinggiGambar = 264;

  @override
  Widget build(BuildContext context) => const ZyPanel(
    judul: 'Chart · IHSG',
    tanpaKepala: true,
    tinggiJudul: ZyPanel.tinggiJudulIhsg,
    padding: EdgeInsets.fromLTRB(12, 6, 12, 0),
    child: ChartHarga(
      kode: kodeIhsgYahoo,
      tinggi: tinggiGambar,
      ringkas: true,
      denganZoom: true,
      // LS2. Candle hari ini bila IHSG punya harga siang.
      denganSiang: true,
      pengaturanZoom: zoomIhsg,
      denganSrFibo: false,
      denganMacd: false,
    ),
  );
}
