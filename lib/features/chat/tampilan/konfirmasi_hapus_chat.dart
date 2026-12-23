/// Konfirmasi hapus di dalam kotak chat (CH14: hapus selalu lewat konfirmasi).
library;

import 'package:flutter/material.dart';

import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';

/// Kotak konfirmasi.
class KonfirmasiHapusChat extends StatelessWidget {
  /// Membuat konfirmasi dengan pertanyaan [judul].
  const KonfirmasiHapusChat({
    required this.judul,
    required this.onHapus,
    required this.onBatal,
    super.key,
  });

  final String judul;
  final VoidCallback onHapus;
  final VoidCallback onBatal;

  @override
  Widget build(BuildContext context) => Semantics(
    scopesRoute: false,
    container: true,
    label: 'Konfirmasi hapus',
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: const BoxDecoration(
        color: ZyColors.chatHapusLatar,
        border: Border(bottom: BorderSide(color: ZyColors.chatHapusGaris)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            judul,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: ZyText.isiTabel.copyWith(fontWeight: FontWeight.w600),
          ),
          Text(
            'Riwayat di app dan sesi Claude-nya di laptop ini ikut terhapus. '
            'Tidak bisa dikembalikan.',
            style: ZyText.catatan.copyWith(
              fontSize: 11,
              height: 1.5,
              color: ZyColors.batalTeks,
            ),
          ),
          Row(
            spacing: 6,
            children: [
              ZyFocusable(
                onTap: onHapus,
                builder: (context, hover, fokus) => Container(
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: ZyColors.tagNegFg,
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      'Hapus',
                      style: ZyText.isiTabelRapat.copyWith(
                        color: ZyColors.chatHapusTombolTeks,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              ZyButton(label: 'Batal', onPressed: onBatal),
            ],
          ),
        ],
      ),
    ),
  );
}
