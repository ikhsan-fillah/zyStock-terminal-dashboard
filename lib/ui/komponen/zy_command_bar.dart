import 'package:flutter/material.dart';

import '../tema/zy_colors.dart';
import '../tema/zy_text.dart';

/// Kolom input perintah: awalan ">" dan petunjuk tombol "/".
///
/// Komponen ini hanya tampilan dan input. Pintasan "/" untuk memfokuskan
/// kolom dan tata bahasa perintah dikerjakan di shell (tahap berikutnya).
class ZyCommandBar extends StatefulWidget {
  /// Membuat bar perintah.
  const ZyCommandBar({
    this.controller,
    this.focusNode,
    this.placeholder = '',
    this.onSubmitted,
    this.onChanged,
    super.key,
  });

  /// Pengendali teks; bila null dibuat sendiri.
  final TextEditingController? controller;

  /// Simpul fokus; bila null dibuat sendiri.
  final FocusNode? focusNode;

  /// Teks petunjuk saat kosong.
  final String placeholder;

  /// Dipanggil saat pengguna menekan Enter.
  final ValueChanged<String>? onSubmitted;

  /// Dipanggil saat teks berubah.
  final ValueChanged<String>? onChanged;

  @override
  State<ZyCommandBar> createState() => _ZyCommandBarState();
}

class _ZyCommandBarState extends State<ZyCommandBar> {
  FocusNode? _fokusSendiri;
  bool _fokus = false;

  FocusNode get _node =>
      widget.focusNode ?? (_fokusSendiri ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _node.addListener(_perbarui);
  }

  @override
  void didUpdateWidget(ZyCommandBar lama) {
    super.didUpdateWidget(lama);
    if (lama.focusNode != widget.focusNode) {
      (lama.focusNode ?? _fokusSendiri)?.removeListener(_perbarui);
      _node.addListener(_perbarui);
    }
  }

  void _perbarui() {
    if (_fokus != _node.hasFocus) setState(() => _fokus = _node.hasFocus);
  }

  @override
  void dispose() {
    _node.removeListener(_perbarui);
    _fokusSendiri?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: ZyColors.bg0,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: _fokus ? ZyColors.accent : ZyColors.lineControl,
          width: _fokus ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Text(
            '>',
            style: ZyText.isiTabelAngka.copyWith(
              color: ZyColors.accent,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Semantics(
              textField: true,
              label: 'Bar perintah',
              child: TextField(
                controller: widget.controller,
                focusNode: _node,
                onSubmitted: widget.onSubmitted,
                onChanged: widget.onChanged,
                style: ZyText.isiTabelAngka,
                cursorColor: ZyColors.accent,
                cursorWidth: 1.5,
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  hintText: widget.placeholder,
                  hintStyle: ZyText.isiTabel.copyWith(color: ZyColors.mute),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            label: 'Tekan garis miring untuk memfokuskan',
            excludeSemantics: true,
            child: Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: ZyColors.lineControl),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Text(
                '/',
                style: ZyText.isiTabelAngka.copyWith(color: ZyColors.dim),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
