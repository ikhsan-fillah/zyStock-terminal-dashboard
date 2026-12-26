import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/analisa_b/pengaturan_claude.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../chat_hp/pekerja_chat_hp.dart';
import '../swing/analisa_b/dialog_path_claude.dart';
import '../swing/analisa_b/status_claude_code.dart';

/// Item "Claude Code" di bar status (B5): nama, tag status (bentuk dan kata,
/// aturan f), dan keterangan pendek. Rincian lewat tooltip; klik membuka
/// dialog lokasi `claude.exe` (USULAN).
class ItemClaudeCode extends ConsumerWidget {
  /// Membuat item. [ringkas] (bar sempit) memindahkan keterangan ke tooltip
  /// supaya sumber data di kiri tidak ikut terpotong.
  const ItemClaudeCode({this.ringkas = false, this.catatan, super.key});

  /// Hanya nama dan tag.
  final bool ringkas;

  /// Baris tambahan di akhir tooltip (versi app yang tidak muat di bar).
  final String? catatan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(statusClaudeCodeProvider);
    // Penanda permintaan HP (PUTUSAN Ikhsan 18 Des 2026): "HP AKTIF" selagi
    // saklar menyala, "DARI HP" selama Claude berjalan atas permintaan HP.
    // Bentuk dan kata, bukan warna saja (aturan f).
    final terimaHp = ref.watch(terimaDariHpProvider);
    // Analisa maupun chat dari HP sama-sama menyalakan penanda.
    final chatHp = ref.watch(chatHpBerjalanProvider);
    final aktifDariHp =
        ref.watch(permintaanHpAktifProvider) != null || chatHp;
    final Widget isi = status.when(
      loading: () => const ZyTag(ZyTagVarian.info, label: '… MEMUAT'),
      error: (_, _) => const ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
      data: (s) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ZyStatusTag(s.status, label: s.label),
          if (!ringkas) ...[
            const SizedBox(width: 5),
            Text(s.keterangan, style: ZyText.catatan),
          ],
        ],
      ),
    );
    final data = status.value;
    return Tooltip(
      message: [
        if (data == null) 'Claude Code' else ...[data.keterangan, data.rincian],
        if (aktifDariHp)
          'Claude sedang berjalan atas permintaan dari HP.'
        else if (terimaHp)
          'Menerima permintaan analisa dari HP (bisa dimatikan di sini).',
        ?catatan,
      ].join('\n'),
      child: ZyFocusable(
        onTap: () => bukaDialogPathClaude(context),
        semanticLabel: [
          if (data == null)
            'Claude Code'
          else
            'Claude Code: ${data.label}, ${data.keterangan}',
          if (aktifDariHp)
            'Sedang berjalan atas permintaan dari HP'
          else if (terimaHp)
            'Menerima permintaan dari HP',
          'Atur lokasi claude.exe dan penerimaan permintaan HP',
        ].join('. '),
        builder: (context, hover, fokus) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Claude Code',
              style: ZyText.isiTabelRapat.copyWith(
                color: hover ? ZyColors.textBright : ZyColors.dim,
              ),
            ),
            const SizedBox(width: 5),
            isi,
            if (aktifDariHp) ...[
              const SizedBox(width: 5),
              ZyTag(
                ZyTagVarian.info,
                ikon: '▶',
                label: ringkas ? 'HP' : 'DARI HP',
              ),
            ] else if (terimaHp) ...[
              const SizedBox(width: 5),
              ZyTag(
                ZyTagVarian.info,
                ikon: '●',
                label: ringkas ? 'HP' : 'HP AKTIF',
              ),
            ],
          ],
        ),
      ),
    );
  }
}
