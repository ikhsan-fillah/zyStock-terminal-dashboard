import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'zy_colors.dart';

/// Perilaku gulir zyStock: scrollbar tipis yang muncul saat digulir lalu
/// memudar saat diam (CLAUDE.md aturan h, percobaan 28 Nov 2026). Area tetap
/// bisa digulir dengan mouse, wheel, drag, trackpad.
class ZyScrollBehavior extends MaterialScrollBehavior {
  /// Membuat perilaku gulir.
  const ZyScrollBehavior();

  /// Lama diam sebelum scrollbar memudar. USULAN.
  static const Duration jedaPudar = Duration(milliseconds: 900);

  /// Lama memudar. USULAN.
  static const Duration lamaPudar = Duration(milliseconds: 250);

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
    thickness: 6,
    radius: const Radius.circular(3),
    crossAxisMargin: 1,
    timeToFade: jedaPudar,
    fadeDuration: lamaPudar,
    child: child,
  );

  @override
  Widget buildOverscrollIndicator(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}
