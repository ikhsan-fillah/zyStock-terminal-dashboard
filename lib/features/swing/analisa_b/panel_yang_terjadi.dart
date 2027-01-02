/// DD81. Panel "Yang terjadi saat tombol ditekan" (artboard 07c sampai 07g),
/// kolom kanan selama keadaan analisa di laptop.
library;

import 'package:flutter/material.dart';

import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';

/// Lima langkah analisa otomatis di laptop.
const List<String> langkahAnalisaLaptop = [
  'App membaca harga, skor ML, dan broker dari Supabase.',
  'App menjalankan Claude Code di laptop ini memakai login langganan, bukan '
      'kunci API.',
  'Claude mengembalikan hasil dalam format tetap; app memeriksanya.',
  'Hasil yang lolos disimpan sebagai analisa baru. Hasil yang gagal tidak '
      'disimpan.',
  'Satu analisa berjalan dalam satu waktu.',
];

/// Panel daftar langkah.
class PanelYangTerjadi extends StatelessWidget {
  /// Membuat panel.
  const PanelYangTerjadi({super.key});

  @override
  Widget build(BuildContext context) {
    final gaya = ZyText.isiTabel.copyWith(
      fontSize: 12,
      height: 1.4,
      color: ZyColors.textBright,
    );
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Yang terjadi saat tombol ditekan',
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < langkahAnalisaLaptop.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 26,
                    child: Text(
                      '${i + 1}',
                      style: ZyText.isiTabelAngka.copyWith(
                        color: ZyColors.accent,
                      ),
                    ),
                  ),
                  Expanded(child: Text(langkahAnalisaLaptop[i], style: gaya)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
