import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Baris satu garis: anak biasa selalu selebar isinya, sedangkan anak yang
/// dibungkus [Susut] memakai sisa ruang. Bila sisa tidak cukup, anak [Susut]
/// paling kanan dipendekkan lebih dulu (tidak di bawah [lebarMinimumSusut]),
/// lalu yang di kirinya. Dipakai bar status supaya nama dan tag status tidak
/// terpotong oleh keterangan yang panjang (`Row` dengan `Flexible` membagi rata
/// dan memotong terlalu dini).
class BarisSusut extends MultiChildRenderObjectWidget {
  /// Membuat baris.
  const BarisSusut({required super.children, super.key});

  /// Lebar terkecil anak [Susut], supaya "…" tetap terlihat.
  static const double lebarMinimumSusut = 16;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBarisSusut();
}

/// Menandai anak [BarisSusut] yang boleh dipendekkan. Isinya harus mengurus
/// sendiri lebar yang kurang (mis. `Text` dengan elipsis).
class Susut extends ParentDataWidget<_DataSusut> {
  /// Membuat penanda.
  const Susut({required super.child, super.key});

  @override
  void applyParentData(RenderObject renderObject) {
    final data = renderObject.parentData! as _DataSusut;
    if (data.susut) return;
    data.susut = true;
    renderObject.parent?.markNeedsLayout();
  }

  @override
  Type get debugTypicalAncestorWidgetClass => BarisSusut;
}

class _DataSusut extends ContainerBoxParentData<RenderBox> {
  bool susut = false;
}

class _RenderBarisSusut extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _DataSusut>,
        RenderBoxContainerDefaultsMixin<RenderBox, _DataSusut> {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _DataSusut) child.parentData = _DataSusut();
  }

  @override
  void performLayout() {
    final bebas = BoxConstraints(maxHeight: constraints.maxHeight);
    var tetap = 0.0;
    final susut = <RenderBox, double>{};
    for (var a = firstChild; a != null; a = childAfter(a)) {
      if ((a.parentData! as _DataSusut).susut) {
        susut[a] = a.getMaxIntrinsicWidth(constraints.maxHeight);
      } else {
        a.layout(bebas, parentUsesSize: true);
        tetap += a.size.width;
      }
    }
    var lebih =
        tetap + susut.values.fold(0.0, (j, l) => j + l) - constraints.maxWidth;
    for (final MapEntry(key: a, value: lebar)
        in susut.entries.toList().reversed) {
      final paling = math.min(lebar, BarisSusut.lebarMinimumSusut);
      final kurang = math.max(0.0, math.min(lebih, lebar - paling));
      lebih -= kurang;
      a.layout(bebas.copyWith(maxWidth: lebar - kurang), parentUsesSize: true);
    }

    var total = 0.0;
    var tinggi = 0.0;
    for (var a = firstChild; a != null; a = childAfter(a)) {
      total += a.size.width;
      tinggi = math.max(tinggi, a.size.height);
    }
    size = constraints.constrain(Size(total, tinggi));
    var x = 0.0;
    for (var a = firstChild; a != null; a = childAfter(a)) {
      (a.parentData! as _DataSusut).offset = Offset(
        x,
        (size.height - a.size.height) / 2,
      );
      x += a.size.width;
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
