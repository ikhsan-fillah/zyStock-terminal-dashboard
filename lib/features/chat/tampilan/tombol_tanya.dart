/// Tombol "Tanya" di kepala panel (artboard 8): membuka chat dengan chip nama
/// panel.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bersama/saham_terpilih.dart';
import '../../../core/chat/panel_chat.dart';
import '../../../core/chat/teks_tampilan_chat.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'keadaan_tampilan_chat.dart';

/// Tombol "Tanya" untuk [panel], di sebelah [aksi] yang sudah ada.
class AksiDenganTanya extends ConsumerWidget {
  /// Membuat aksi kepala panel.
  const AksiDenganTanya(this.panel, {this.aksi, super.key});

  /// Panel asal.
  final PanelChat panel;

  /// Aksi panel yang tetap ditampilkan.
  final Widget? aksi;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      ?aksi,
      _TombolTanya(
        key: Key('tanya-${panel.name}'),
        label: 'Tanya Claude tentang panel ${panel.nama}',
        onTap: () => ref
            .read(tampilanChatProvider.notifier)
            .bukaPanel(kodeIhsgYahoo, panel),
      ),
    ],
  );
}

/// Tombol "Tanya" untuk saham terpilih, di kepala panel Chart Detail.
/// USULAN: membuka chat terakhir saham itu, bukan memulai yang baru.
class TombolTanyaSaham extends ConsumerWidget {
  /// Membuat tombol.
  const TombolTanyaSaham({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    return _TombolTanya(
      key: const Key('tanya-saham'),
      label: 'Tanya Claude tentang ${labelKodeChat(kode)}',
      onTap: () => ref.read(tampilanChatProvider.notifier).bukaSaham(kode),
    );
  }
}

class _TombolTanya extends StatelessWidget {
  const _TombolTanya({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ZyFocusable(
    semanticLabel: label,
    onTap: onTap,
    builder: (context, hover, fokus) => Tooltip(
      message: label,
      waitDuration: const Duration(milliseconds: 600),
      child: Container(
        height: 20,
        padding: const EdgeInsets.symmetric(horizontal: 7),
        decoration: BoxDecoration(
          color: hover ? ZyColors.chatUnguLatar : ZyColors.chatTanyaLatar,
          border: Border.all(color: ZyColors.chatTanyaGaris),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 5,
          children: [
            const Icon(
              Icons.chat_bubble_outline,
              size: 11,
              color: ZyColors.chatUngu,
            ),
            Text(
              'Tanya',
              style: ZyText.catatan.copyWith(
                fontWeight: FontWeight.w500,
                color: ZyColors.chatUngu,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
