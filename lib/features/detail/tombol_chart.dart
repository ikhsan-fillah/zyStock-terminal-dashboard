/// DD63. Tombol di kedua ujung toolbar chart Detail.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/komponen/zy_focusable.dart';
import '../../ui/tema/zy_colors.dart';
import '../utama/chart/baris_detail.dart';
import '../watchlist/data_universe.dart';
import 'tab_detail.dart';

/// Buka atau tutup panel saham di kiri chart (DD66).
class TombolPanelSaham extends ConsumerWidget {
  /// Membuat tombol.
  const TombolPanelSaham({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terbuka = ref.watch(watchlistTerbukaProvider);
    final label = terbuka ? 'Sembunyikan watchlist' : 'Tampilkan watchlist';
    return ZyFocusable(
      key: const ValueKey('dd-tombol-panel-saham'),
      radius: 2,
      selected: terbuka,
      semanticLabel: label,
      onTap: () => ref.read(watchlistTerbukaProvider.notifier).balik(),
      builder: (context, hover, fokus) => Tooltip(
        message: label,
        waitDuration: const Duration(milliseconds: 600),
        child: Container(
          width: 28,
          height: 23,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: terbuka || hover ? ZyColors.rowSel : null,
            border: Border.all(
              color: terbuka ? ZyColors.accent : ZyColors.lineControl,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
          child: const CustomPaint(
            size: Size(14, 12),
            painter: _IkonPanel(),
          ),
        ),
      ),
    );
  }
}

/// Kotak dengan garis tegak di kiri: panel samping.
class _IkonPanel extends CustomPainter {
  const _IkonPanel();

  @override
  void paint(Canvas canvas, Size size) {
    final garis = Paint()
      ..color = ZyColors.text
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    final kotak = (Offset.zero & size).deflate(0.7);
    canvas.drawRect(kotak, garis);
    canvas.drawLine(Offset(5, kotak.top), Offset(5, kotak.bottom), garis);
  }

  @override
  bool shouldRepaint(_IkonPanel oldDelegate) => false;
}

/// DD61. Perbesar atau kecilkan chart.
class TombolPerbesar extends ConsumerWidget {
  /// Membuat tombol.
  const TombolPerbesar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final besar = ref.watch(chartBesarProvider);
    final label = besar ? 'Kecilkan' : 'Perbesar';
    return ChipChart(
      key: const ValueKey('dd-perbesar'),
      label: label,
      nyala: false,
      warnaTeks: ZyColors.text,
      ucap: '$label chart',
      onTap: () => ref.read(chartBesarProvider.notifier).balik(),
    );
  }
}
