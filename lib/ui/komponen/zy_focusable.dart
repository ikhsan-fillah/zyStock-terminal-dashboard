import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tema/zy_colors.dart';

/// Pembungkus interaktif dasar: kursor klik, hover, fokus keyboard (cincin
/// aksen 2 px), Enter/Spasi, Semantics, dan target klik minimum 20 px.
///
/// Dipakai ZyButton, ZyIconButton, dan segmen ZyToggleGroup.
class ZyFocusable extends StatelessWidget {
  /// Membuat pembungkus interaktif. [onTap] null berarti nonaktif.
  const ZyFocusable({
    required this.builder,
    required this.onTap,
    this.semanticLabel,
    this.selected,
    this.radius = 4,
    super.key,
  });

  /// Membangun isi; menerima status hover dan fokus.
  final Widget Function(BuildContext context, bool hover, bool fokus) builder;

  /// Aksi saat diklik atau diaktifkan lewat keyboard. Null = nonaktif.
  final VoidCallback? onTap;

  /// Label Semantics. Wajib untuk tombol tanpa teks (ikon).
  final String? semanticLabel;

  /// Status terpilih untuk tombol toggle. Null = bukan toggle.
  final bool? selected;

  /// Radius cincin fokus.
  final double radius;

  /// Target klik minimum (keputusan desain desktop dengan mouse).
  static const double targetMinimum = 20;

  @override
  Widget build(BuildContext context) {
    final aktif = onTap != null;
    return Semantics(
      button: true,
      enabled: aktif,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: semanticLabel != null,
      onTap: onTap,
      child: _Isi(
        builder: builder,
        onTap: onTap,
        radius: radius,
      ),
    );
  }
}

class _Isi extends StatefulWidget {
  const _Isi({
    required this.builder,
    required this.onTap,
    required this.radius,
  });

  final Widget Function(BuildContext, bool, bool) builder;
  final VoidCallback? onTap;
  final double radius;

  @override
  State<_Isi> createState() => _IsiState();
}

class _IsiState extends State<_Isi> {
  bool _hover = false;
  bool _fokus = false;

  @override
  Widget build(BuildContext context) {
    final aktif = widget.onTap != null;
    return FocusableActionDetector(
      enabled: aktif,
      mouseCursor:
          aktif ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onShowHoverHighlight: (v) => setState(() => _hover = v),
      onShowFocusHighlight: (v) => setState(() => _fokus = v),
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap?.call();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: ZyFocusable.targetMinimum,
            minHeight: ZyFocusable.targetMinimum,
          ),
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(widget.radius),
              border: _fokus
                  ? Border.all(color: ZyColors.accent, width: 2)
                  : null,
            ),
            child: widget.builder(context, _hover && aktif, _fokus),
          ),
        ),
      ),
    );
  }
}
