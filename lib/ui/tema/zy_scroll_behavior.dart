import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'zy_colors.dart';

/// Perilaku gulir zyStock: scrollbar tipis yang muncul saat digulir lalu
/// memudar saat diam (CLAUDE.md aturan h, percobaan 28 Nov 2026). Area tetap
/// bisa digulir dengan mouse, wheel, drag, trackpad. Area gulir tegak yang
/// isinya melebihi tinggi menyisihkan [ZyScrollBehavior.ruang] di kanan supaya
/// scrollbar tidak menimpa isi.
class ZyScrollBehavior extends MaterialScrollBehavior {
  /// Membuat perilaku gulir.
  const ZyScrollBehavior();

  /// Lama diam sebelum scrollbar memudar. USULAN.
  static const Duration jedaPudar = Duration(milliseconds: 900);

  /// Lama memudar. USULAN.
  static const Duration lamaPudar = Duration(milliseconds: 250);

  /// Lebar ruang scrollbar di kanan area gulir tegak. USULAN.
  static const double ruang = 8;

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => RawScrollbar(
    controller: details.controller,
    thumbColor: ZyColors.dim.withValues(alpha: 0.55),
    thickness: 5,
    radius: const Radius.circular(3),
    crossAxisMargin: 1,
    timeToFade: jedaPudar,
    fadeDuration: lamaPudar,
    // Gulir mendatar tidak diberi ruang: tingginya sering pas (bilah tab).
    child: axisDirectionToAxis(details.direction) == Axis.vertical
        ? _RuangScrollbar(child: child)
        : child,
  );

  @override
  Widget buildOverscrollIndicator(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}

/// Menandai area gulir yang ruang scrollbarnya selalu disisihkan, dipakai bila
/// judul kolom berada di luar daftar: judulnya diberi jarak kanan
/// [ZyScrollBehavior.ruang] supaya tetap lurus dengan isinya.
class RuangGulirTetap extends InheritedWidget {
  /// Membuat penanda.
  const RuangGulirTetap({required super.child, super.key});

  @override
  bool updateShouldNotify(RuangGulirTetap oldWidget) => false;
}

class _RuangScrollbar extends StatefulWidget {
  const _RuangScrollbar({required this.child});

  final Widget child;

  @override
  State<_RuangScrollbar> createState() => _RuangScrollbarState();
}

class _RuangScrollbarState extends State<_RuangScrollbar> {
  // Sekali muncul tetap disisihkan, supaya lebar isi tidak bolak-balik.
  bool _perlu = false;

  @override
  Widget build(BuildContext context) {
    final tetap =
        context.dependOnInheritedWidgetOfExactType<RuangGulirTetap>() != null;
    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) {
        if (!_perlu && n.depth == 0 && n.metrics.maxScrollExtent > 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => _perlu = true);
          });
        }
        return false;
      },
      child: Padding(
        padding: EdgeInsets.only(
          right: tetap || _perlu ? ZyScrollBehavior.ruang : 0,
        ),
        child: widget.child,
      ),
    );
  }
}
