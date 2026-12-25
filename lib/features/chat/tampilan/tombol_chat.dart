/// Tombol bulat chat dan lencananya (CH17).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/chat/letak_chat.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';

/// Tombol 56 px. Klik dan geser dibedakan oleh pemanggil lewat penunjuk;
/// keyboard (Enter, spasi) selalu membuka.
class TombolChat extends StatefulWidget {
  /// Membuat tombol.
  const TombolChat({
    required this.fokus,
    required this.mati,
    required this.onBuka,
    required this.onTekan,
    required this.onGerak,
    required this.onLepas,
    required this.onBatal,
    super.key,
  });

  /// Fokus, supaya bisa dikembalikan sesudah kotak ditutup.
  final FocusNode fokus;

  /// Claude Code tidak ada; tetap bisa diklik untuk melihat sebabnya.
  final bool mati;

  /// Aktivasi lewat keyboard atau pembaca layar.
  final VoidCallback onBuka;

  final ValueChanged<PointerDownEvent> onTekan;
  final ValueChanged<PointerMoveEvent> onGerak;
  final ValueChanged<PointerUpEvent> onLepas;
  final VoidCallback onBatal;

  @override
  State<TombolChat> createState() => _TombolChatState();
}

class _TombolChatState extends State<TombolChat> {
  bool _fokus = false;

  KeyEventResult _tombolPapan(FocusNode node, KeyEvent e) {
    final aktifkan =
        e.logicalKey == LogicalKeyboardKey.enter ||
        e.logicalKey == LogicalKeyboardKey.numpadEnter ||
        e.logicalKey == LogicalKeyboardKey.space;
    if (!aktifkan) return KeyEventResult.ignored;
    if (e is KeyDownEvent) widget.onBuka();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.mati
        ? 'Chat Claude dimatikan, buka untuk melihat sebabnya'
        : 'Tanya Claude';
    return Focus(
      focusNode: widget.fokus,
      onKeyEvent: _tombolPapan,
      onFocusChange: (v) => setState(() => _fokus = v),
      child: Semantics(
        button: true,
        label: label,
        onTap: widget.onBuka,
        excludeSemantics: true,
        child: Tooltip(
          message: label,
          waitDuration: const Duration(milliseconds: 600),
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Listener(
              key: const Key('tombol-chat'),
              behavior: HitTestBehavior.opaque,
              onPointerDown: widget.onTekan,
              onPointerMove: widget.onGerak,
              onPointerUp: widget.onLepas,
              onPointerCancel: (_) => widget.onBatal(),
              child: Container(
                width: ukuranTombolChat,
                height: ukuranTombolChat,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: _fokus
                      ? Border.all(color: ZyColors.accent, width: 2)
                      : null,
                ),
                child: Icon(
                  Icons.chat_outlined,
                  size: 24,
                  color: widget.mati
                      ? ZyColors.textBright
                      : ZyColors.chatTombolIkon,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Lencana "menjawab…" atau "1 jawaban" di atas tombol.
class LencanaChat extends StatelessWidget {
  /// Membuat lencana.
  const LencanaChat({required this.menjawab, super.key});

  /// Claude masih menulis.
  final bool menjawab;

  @override
  Widget build(BuildContext context) => Container(
    height: 18,
    padding: const EdgeInsets.symmetric(horizontal: 7),
    decoration: BoxDecoration(
      color: menjawab ? ZyColors.chatUnguLatar : ZyColors.accent,
      borderRadius: BorderRadius.circular(9),
      border: Border.all(color: ZyColors.bg0, width: 2),
    ),
    child: Center(
      widthFactor: 1,
      child: Text(
        menjawab ? 'menjawab…' : '1 jawaban',
        style: ZyText.tag.copyWith(
          color: menjawab ? ZyColors.chatUngu : ZyColors.chatLencanaTeks,
        ),
      ),
    ),
  );
}
