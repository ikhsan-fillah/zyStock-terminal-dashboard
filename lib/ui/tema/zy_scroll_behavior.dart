import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'zy_colors.dart';

/// Perilaku gulir zyStock desktop (CLAUDE.md aturan h, PUTUSAN Ikhsan 24 Des
/// 2026): area gulir tegak menampilkan bilah gulir bila isinya melebihi
/// tinggi; bila muat tidak ada. Gulir mendatar tanpa bilah. Area tetap bisa
/// digulir dengan mouse, wheel, drag, trackpad. Area yang berbilah
/// menyisihkan [ZyScrollBehavior.ruang] di kanan supaya isinya tidak tertimpa.
class ZyScrollBehavior extends MaterialScrollBehavior {
  /// Membuat perilaku gulir.
  const ZyScrollBehavior();

  /// Lebar ruang bilah di kanan area gulir tegak. USULAN.
  static const double ruang = 8;

  // Hanya dipakai app desktop. Dinyatakan di sini supaya tes (platform bawaan
  // android) tidak membagi satu PrimaryScrollController ke banyak daftar, yang
  // membuat bilah gagal; di Windows tiap daftar punya pengendali sendiri.
  @override
  TargetPlatform getPlatform(BuildContext context) => TargetPlatform.windows;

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
  ) => axisDirectionToAxis(details.direction) == Axis.horizontal
      ? child
      : bilah(details.controller, _RuangBilah(child: child));

  /// Bilah gulir tegak zyStock; hanya tergambar bila ada yang bisa digulir.
  static Widget bilah(ScrollController? pengendali, Widget child) =>
      RawScrollbar(
        controller: pengendali,
        thumbVisibility: true,
        interactive: true,
        thumbColor: ZyColors.dim.withValues(alpha: 0.55), // USULAN
        thickness: 6, // USULAN
        radius: const Radius.circular(3),
        crossAxisMargin: 1,
        child: child,
      );

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

/// Menandai area gulir yang ruang bilahnya selalu disisihkan, dipakai bila
/// judul kolom berada di luar daftar: judulnya diberi jarak kanan
/// [ZyScrollBehavior.ruang] supaya tetap lurus dengan isinya.
class RuangGulirTetap extends InheritedWidget {
  /// Membuat penanda.
  const RuangGulirTetap({required super.child, super.key});

  @override
  bool updateShouldNotify(RuangGulirTetap oldWidget) => false;
}

class _RuangBilah extends StatefulWidget {
  const _RuangBilah({required this.child});

  final Widget child;

  @override
  State<_RuangBilah> createState() => _RuangBilahState();
}

class _RuangBilahState extends State<_RuangBilah> {
  // Sekali disisihkan tetap begitu, supaya lebar isi tidak bolak-balik.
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
