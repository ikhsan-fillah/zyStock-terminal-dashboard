/// Kepala kotak chat: judul, saham, riwayat, chat baru, ukuran, tutup.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chat/teks_tampilan_chat.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../chat_notifier.dart';
import 'keadaan_tampilan_chat.dart';

/// Tombol ikon di dalam kotak chat.
class TombolIkonChat extends StatelessWidget {
  /// Membuat tombol. [label] dipakai tooltip dan pembaca layar.
  const TombolIkonChat({
    required this.ikon,
    required this.label,
    required this.onTap,
    this.ukuran = 28,
    this.terpilih,
    super.key,
  });

  final IconData ikon;
  final String label;
  final VoidCallback? onTap;
  final double ukuran;
  final bool? terpilih;

  @override
  Widget build(BuildContext context) => ZyFocusable(
    onTap: onTap,
    semanticLabel: label,
    selected: terpilih,
    builder: (context, hover, fokus) => Tooltip(
      message: label,
      waitDuration: const Duration(milliseconds: 600),
      child: Container(
        width: ukuran,
        height: ukuran,
        decoration: BoxDecoration(
          color: hover ? ZyColors.chatSorotTombol : Colors.transparent,
          borderRadius: BorderRadius.circular(3),
        ),
        child: Icon(
          ikon,
          size: ukuran > 24 ? 16 : 13,
          color: hover ? ZyColors.text : ZyColors.chatTeksRedup,
        ),
      ),
    ),
  );
}

/// Kepala 44 px.
class KepalaChat extends ConsumerWidget {
  /// Membuat kepala untuk saham [kode].
  const KepalaChat({required this.kode, super.key});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final riwayat = ref.watch(tampilanChatProvider.select((t) => t.riwayat));
    final besar = ref.watch(letakChatProvider.select((l) => l.besar));
    final tampilan = ref.read(tampilanChatProvider.notifier);
    return Container(
      height: 44,
      padding: const EdgeInsets.only(left: 12, right: 8),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: ZyColors.chatKepala),
        border: Border(bottom: BorderSide(color: ZyColors.chatKepalaGaris)),
      ),
      child: Row(
        children: [
          const Icon(Icons.chat_outlined, size: 16, color: ZyColors.ml),
          const SizedBox(width: 8),
          // Satu Expanded, supaya judul tidak berbagi ruang kosong lalu
          // terpotong selagi masih muat.
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    riwayat ? 'Riwayat chat' : 'Tanya Claude',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.judulIsi,
                  ),
                ),
                if (kode != kodeChatUmum) ...[
                  const SizedBox(width: 8),
                  _ChipSaham(
                    label: labelKodeChat(kode),
                    onLepas: () => tampilan.bahas(kodeChatUmum),
                  ),
                ],
              ],
            ),
          ),
          TombolIkonChat(
            ikon: Icons.history,
            label: 'Riwayat chat',
            terpilih: riwayat,
            onTap: tampilan.alihRiwayat,
          ),
          TombolIkonChat(
            ikon: Icons.add,
            label: 'Chat baru',
            onTap: () {
              // Jawaban yang berjalan tidak berhenti.
              ref.read(chatProvider.notifier).chatBaru(kode);
              tampilan.lihatPercakapan();
            },
          ),
          TombolIkonChat(
            ikon: besar ? Icons.close_fullscreen : Icons.open_in_full,
            label: besar ? 'Kecilkan' : 'Perbesar',
            terpilih: besar,
            onTap: ref.read(letakChatProvider.notifier).alihBesar,
          ),
          TombolIkonChat(
            ikon: Icons.close,
            label: 'Tutup (Esc)',
            onTap: tampilan.tutup,
          ),
        ],
      ),
    );
  }
}

/// Saham yang sedang dibahas; diketuk untuk kembali ke chat umum (CH8).
class _ChipSaham extends StatelessWidget {
  const _ChipSaham({required this.label, required this.onLepas});

  final String label;
  final VoidCallback onLepas;

  static const String _petunjuk = 'Kembali ke chat umum';

  @override
  Widget build(BuildContext context) => ZyFocusable(
    semanticLabel: _petunjuk,
    onTap: onLepas,
    builder: (context, hover, fokus) => Tooltip(
      message: _petunjuk,
      waitDuration: const Duration(milliseconds: 600),
      child: Container(
        height: 22,
        padding: const EdgeInsets.only(left: 7, right: 4),
        decoration: BoxDecoration(
          color: hover ? ZyColors.chatSorotBaris : ZyColors.chatSaranLatar,
          border: Border.all(color: ZyColors.chatSaranGaris),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Text(
              label,
              style: ZyText.isiTabelAngka.copyWith(
                color: ZyColors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Icon(Icons.close, size: 12, color: ZyColors.chatTeksRedup),
          ],
        ),
      ),
    ),
  );
}
