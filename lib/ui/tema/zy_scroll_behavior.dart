import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Perilaku gulir zyStock: scrollbar disembunyikan di semua halaman (CLAUDE.md
/// aturan h), area tetap bisa digulir dengan mouse, wheel, drag, trackpad.
class ZyScrollBehavior extends MaterialScrollBehavior {
  /// Membuat perilaku gulir tanpa scrollbar.
  const ZyScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.stylus,
        PointerDeviceKind.trackpad,
      };

  @override
  Widget buildScrollbar(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;

  @override
  Widget buildOverscrollIndicator(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}
