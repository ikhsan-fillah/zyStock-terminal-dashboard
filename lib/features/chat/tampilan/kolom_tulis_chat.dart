/// Kolom tulis: Enter mengirim, Shift+Enter baris baru, tombol hentikan.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../pilihan_model.dart';
import '../../../core/chat/konstanta_chat.dart';
import '../../../core/chat/teks_tampilan_chat.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../chat_notifier.dart';
import 'keadaan_tampilan_chat.dart';
import 'lampiran_chat.dart';

/// Kolom tulis untuk saham [kode].
class KolomTulisChat extends ConsumerStatefulWidget {
  /// Membuat kolom tulis.
  const KolomTulisChat({
    required this.kode,
    required this.claudeMati,
    super.key,
  });

  final String kode;
  final bool claudeMati;

  @override
  ConsumerState<KolomTulisChat> createState() => _KolomTulisChatState();
}

class _KolomTulisChatState extends ConsumerState<KolomTulisChat> {
  late final TextEditingController _isian;
  late final FocusNode _fokus;

  TampilanChatNotifier get _tampilan => ref.read(tampilanChatProvider.notifier);

  @override
  void initState() {
    super.initState();
    _isian = TextEditingController(text: _tampilan.draf(widget.kode));
    _fokus = FocusNode(debugLabel: 'isian chat', onKeyEvent: _tombolPapan);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.claudeMati) _fokus.requestFocus();
    });
  }

  @override
  void didUpdateWidget(KolomTulisChat lama) {
    super.didUpdateWidget(lama);
    // Draf tiap saham terpisah, supaya tidak terkirim ke saham yang salah.
    if (lama.kode != widget.kode) _isian.text = _tampilan.draf(widget.kode);
  }

  @override
  void dispose() {
    _isian.dispose();
    _fokus.dispose();
    super.dispose();
  }

  // CH17: Enter mengirim, Shift+Enter baris baru.
  KeyEventResult _tombolPapan(FocusNode node, KeyEvent e) {
    final enter =
        e.logicalKey == LogicalKeyboardKey.enter ||
        e.logicalKey == LogicalKeyboardKey.numpadEnter;
    if (!enter || HardwareKeyboard.instance.isShiftPressed) {
      return KeyEventResult.ignored;
    }
    if (e is KeyDownEvent) _kirim();
    return KeyEventResult.handled;
  }

  void _kirim() {
    final teks = _isian.text;
    final tampilan = ref.read(tampilanChatProvider);
    final gambar = tampilan.gambar[widget.kode];
    // CH4: satu jawaban dalam satu waktu; tulisannya tidak dibuang.
    if (widget.claudeMati ||
        (teks.trim().isEmpty && gambar == null) ||
        ref.read(chatProvider).kodeMenjawab != null) {
      return;
    }
    _isian.clear();
    _tampilan.simpanDraf(widget.kode, '');
    _tampilan.lihatPercakapan();
    final panel = tampilan.panel[widget.kode];
    _tampilan.terpakai(widget.kode);
    unawaited(
      ref
          .read(chatProvider.notifier)
          .kirim(widget.kode, teks, gambar: gambar, panel: panel),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keadaan = ref.watch(chatProvider);
    final dijawab = keadaan.kodeMenjawab;
    final sibuk =
        dijawab == widget.kode &&
        (keadaan.idMenjawab == null ||
            keadaan.chatUntuk(widget.kode)?.id == keadaan.idMenjawab);
    final mati = widget.claudeMati;
    final adaGambar = ref.watch(
      tampilanChatProvider.select((t) => t.gambar.containsKey(widget.kode)),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: ZyColors.chatJalur,
        border: Border(top: BorderSide(color: ZyColors.chatGaris)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          if (dijawab != null && !sibuk)
            Text(
              'Masih menjawab chat ${labelKodeChat(dijawab)}',
              style: ZyText.catatan.copyWith(color: ZyColors.chatUngu),
            ),
          LampiranChat(kode: widget.kode),
          ValueListenableBuilder(
            valueListenable: _isian,
            builder: (context, nilai, isian) {
              final bisa =
                  !mati &&
                  dijawab == null &&
                  (adaGambar || nilai.text.trim().isNotEmpty);
              return Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: ZyColors.bg0,
                  border: Border.all(
                    color: bisa ? ZyColors.chatTombol : ZyColors.chatKolomGaris,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  spacing: 6,
                  children: [
                    TombolLampirkan(kode: widget.kode, mati: mati),
                    Expanded(child: isian!),
                    if (sibuk)
                      _TombolKirim.henti(
                        onTap: ref.read(chatProvider.notifier).berhenti,
                      )
                    else
                      _TombolKirim(onTap: bisa ? _kirim : null),
                  ],
                ),
              );
            },
            child: TempelGambar(
              kode: widget.kode,
              child: TextField(
                key: const Key('isian-chat'),
                controller: _isian,
                focusNode: _fokus,
                enabled: !mati,
                minLines: 2,
                maxLines: 2,
                style: ZyText.isiTabel.copyWith(height: 1.5),
                cursorColor: ZyColors.text,
                inputFormatters: [
                  // CH8b (USULAN): batas panjang pertanyaan.
                  LengthLimitingTextInputFormatter(batasHurufPertanyaan),
                ],
                onChanged: (t) => _tampilan.simpanDraf(widget.kode, t),
                decoration: InputDecoration.collapsed(
                  hintText: mati
                      ? 'Chat dimatikan sampai Claude Code ditemukan'
                      : widget.kode == kodeChatUmum
                      ? 'Tanya apa saja soal saham'
                      : 'Tanya tentang ${labelKodeChat(widget.kode)}',
                  hintStyle: ZyText.isiTabel.copyWith(
                    color: ZyColors.chatTeksPudar,
                  ),
                ),
              ),
            ),
          ),
          Row(
            spacing: 6,
            children: [
              for (final m in ModelClaudeChat.values) _PilihanModel(m),
              Expanded(
                child: Text(
                  '· effort medium',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ZyText.catatan.copyWith(color: ZyColors.chatTeksPudar),
                ),
              ),
              Text(
                'Bukan saran investasi',
                style: ZyText.catatan.copyWith(color: ZyColors.chatTeksPudar),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Tombol kirim, atau hentikan selagi menjawab.
class _TombolKirim extends StatelessWidget {
  const _TombolKirim({required this.onTap}) : henti = false;

  const _TombolKirim.henti({required this.onTap}) : henti = true;

  final VoidCallback? onTap;
  final bool henti;

  @override
  Widget build(BuildContext context) {
    final label = henti ? 'Hentikan jawaban' : 'Kirim (Enter)';
    final aktif = onTap != null;
    return ZyFocusable(
      onTap: onTap,
      semanticLabel: label,
      builder: (context, hover, fokus) => Tooltip(
        message: label,
        waitDuration: const Duration(milliseconds: 600),
        child: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: henti
                ? ZyColors.rowSel
                : (aktif ? ZyColors.chatKirim : ZyColors.chatSorotBaris),
            border: henti ? Border.all(color: ZyColors.chatHentiGaris) : null,
            borderRadius: BorderRadius.circular(3),
          ),
          child: Icon(
            henti ? Icons.stop : Icons.arrow_upward,
            size: 16,
            color: henti
                ? ZyColors.tagNegFg
                : (aktif ? ZyColors.chatKirimIkon : ZyColors.chatTeksPudar),
          ),
        ),
      ),
    );
  }
}

/// Tombol pilih model. Yang dipakai bertanda centang, bukan hanya warna
/// (aturan f).
class _PilihanModel extends ConsumerWidget {
  const _PilihanModel(this.model);

  final ModelClaudeChat model;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dipakai = ref.watch(modelChatProvider) == model;
    final petunjuk = dipakai
        ? 'Model ${model.label}, sedang dipakai'
        : 'Pakai model ${model.label}';
    return ZyFocusable(
      semanticLabel: petunjuk,
      onTap: () => ref.read(modelChatProvider.notifier).pilih(model),
      builder: (context, hover, fokus) => Tooltip(
        message: petunjuk,
        waitDuration: const Duration(milliseconds: 600),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: hover
                ? ZyColors.chatSorotBaris
                : (dipakai ? ZyColors.chatSaranLatar : null),
            border: Border.all(color: ZyColors.chatSaranGaris),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 3,
            children: [
              if (dipakai)
                const Icon(Icons.check, size: 11, color: ZyColors.accent),
              Text(
                model.label,
                style: ZyText.catatan.copyWith(
                  color: dipakai ? ZyColors.accent : ZyColors.chatTeksPudar,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
