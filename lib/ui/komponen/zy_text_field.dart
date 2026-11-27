import 'package:flutter/material.dart';

import '../tema/zy_colors.dart';
import '../tema/zy_text.dart';

/// Kolom input berlabel dengan cincin fokus aksen 2 px. Untuk email dan kata
/// sandi di layar login; [obscureText] menyembunyikan isian.
///
/// Komponen ini tidak mencatat isinya ke mana pun.
class ZyTextField extends StatefulWidget {
  /// Membuat kolom input.
  const ZyTextField({
    required this.label,
    this.controller,
    this.focusNode,
    this.obscureText = false,
    this.enabled = true,
    this.autofocus = false,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.warnaTeks,
    this.labelTampak = true,
    this.hint,
    this.tinggi = 30,
    this.jarakSamping = 8,
    super.key,
  });

  /// Label di atas kolom (juga label Semantics).
  final String label;

  /// Pengendali teks.
  final TextEditingController? controller;

  /// Simpul fokus; bila null dibuat sendiri.
  final FocusNode? focusNode;

  /// Menyembunyikan isian (kata sandi).
  final bool obscureText;

  /// Apakah kolom bisa diisi.
  final bool enabled;

  /// Fokus otomatis saat tampil.
  final bool autofocus;

  /// Aksi tombol Enter pada keyboard.
  final TextInputAction? textInputAction;

  /// Dipanggil saat Enter ditekan.
  final ValueChanged<String>? onSubmitted;

  /// Dipanggil saat teks berubah.
  final ValueChanged<String>? onChanged;

  /// Warna isian; null memakai warna angka bawaan.
  final Color? warnaTeks;

  /// Apakah [label] digambar di atas kolom. Bila false, label tetap dipakai
  /// Semantics (untuk dua kolom yang berbagi satu judul).
  final bool labelTampak;

  /// Teks petunjuk di dalam kolom saat kosong; null = tanpa petunjuk.
  final String? hint;

  /// Tinggi kolom (bawaan 30).
  final double tinggi;

  /// Jarak isi dari tepi kiri dan kanan (bawaan 8).
  final double jarakSamping;

  @override
  State<ZyTextField> createState() => _ZyTextFieldState();
}

class _ZyTextFieldState extends State<ZyTextField> {
  FocusNode? _fokusSendiri;
  bool _fokus = false;

  FocusNode get _node => widget.focusNode ?? (_fokusSendiri ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _node.addListener(_perbarui);
  }

  @override
  void didUpdateWidget(ZyTextField lama) {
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.labelTampak) ...[
          Text(widget.label, style: ZyText.catatan),
          const SizedBox(height: 4),
        ],
        Container(
          height: widget.tinggi,
          padding: EdgeInsets.symmetric(horizontal: widget.jarakSamping),
          decoration: BoxDecoration(
            color: ZyColors.bg0,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: _fokus ? ZyColors.accent : ZyColors.lineControl,
              width: _fokus ? 2 : 1,
            ),
          ),
          alignment: Alignment.centerLeft,
          child: Semantics(
            textField: true,
            label: widget.label,
            child: TextField(
              controller: widget.controller,
              focusNode: _node,
              obscureText: widget.obscureText,
              enabled: widget.enabled,
              autofocus: widget.autofocus,
              textInputAction: widget.textInputAction,
              onSubmitted: widget.onSubmitted,
              onChanged: widget.onChanged,
              enableSuggestions: false,
              autocorrect: false,
              style: widget.warnaTeks == null
                  ? ZyText.isiTabelAngka
                  : ZyText.isiTabelAngka.copyWith(color: widget.warnaTeks),
              cursorColor: ZyColors.accent,
              cursorWidth: 1.5,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
                hintText: widget.hint,
                hintStyle: ZyText.isiTabel.copyWith(color: ZyColors.mute),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
