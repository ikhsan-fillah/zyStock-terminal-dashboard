/// Tab utama BUY SELL (CM5): sub tab "Calon hari ini" dan "Catatan maju".
/// Halaman ini tidak memakai bar saham.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/komponen/zy_focusable.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'calon_hari_ini.dart';
import 'catatan_maju_tab.dart';
import 'data_calon.dart';

class LayarBuySell extends ConsumerWidget {
  const LayarBuySell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sub = ref.watch(subTabBuySellProvider);
    Widget tab(SubTabBuySell t, String label) => ZyFocusable(
      key: Key('cm-sub-${t.name}'),
      selected: sub == t,
      radius: 0,
      onTap: () => ref.read(subTabBuySellProvider.notifier).pilih(t),
      builder: (context, hover, fokus) => Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: sub == t ? ZyColors.accent : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(label, style: sub == t ? ZyText.tabTerpilih : ZyText.tab),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        padding: const EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 38,
              padding: const EdgeInsets.only(left: 10, right: 12),
              decoration: BoxDecoration(
                color: ZyColors.panel,
                border: Border.all(color: ZyColors.line),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Row(
                children: [
                  tab(SubTabBuySell.calon, 'Calon hari ini'),
                  tab(SubTabBuySell.catatan, 'Catatan maju'),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: sub == SubTabBuySell.calon
                          ? const KepalaCalon()
                          : const KepalaCatatan(),
                    ),
                  ),
                ],
              ),
            ),
            if (sub == SubTabBuySell.calon)
              // Baris calon bergulir di kotaknya sendiri; setinggi ini kotak
              // berakhir di tepi bawah saat halaman masih di atas.
              CalonHariIni(tinggiBaris: math.max(240.0, c.maxHeight - 170))
            else
              const CatatanMajuTab(),
          ],
        ),
      ),
    );
  }
}
