/// DD83. Panel "Yang perlu diingat saat membaca angka ini" (artboard 07b).
library;

import 'package:flutter/material.dart';

import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';

/// Empat catatan tetap: judul dan penjelasan.
const List<(String, String)> catatanJurnal = [
  (
    'Status terakhir',
    'Win rate dan R mengikuti status terakhir. TP 1 masih bisa berubah ke '
        'TP 2 atau SL.',
  ),
  (
    'Data akhir hari',
    'Sentuhan dibaca dari high dan low harian. SL dan target di hari yang '
        'sama berstatus AMBIGU.',
  ),
  ('Bias seleksi', 'Hanya saham yang kamu minta, bukan sampel acak IDX.'),
  (
    'Tanpa biaya nyata',
    'R memakai tengah zona, tanpa fee, pajak, slippage, atau SL yang gagal '
        'saat harga melompat.',
  ),
];

/// Panel catatan empat kolom.
class PanelCatatanJurnal extends StatelessWidget {
  /// Membuat panel.
  const PanelCatatanJurnal({super.key});

  @override
  Widget build(BuildContext context) {
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Yang perlu diingat saat membaca angka ini',
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < catatanJurnal.length; i++)
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    border: i > 0
                        ? const Border(
                            left: BorderSide(color: ZyColors.rowLine),
                          )
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(catatanJurnal[i].$1, style: ZyText.judulPanel),
                      const SizedBox(height: 4),
                      Text(
                        catatanJurnal[i].$2,
                        style: ZyText.isiTabel.copyWith(
                          fontSize: 12,
                          height: 1.5,
                          color: ZyColors.textBright,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
