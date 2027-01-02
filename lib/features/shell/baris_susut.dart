import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Baris satu garis: anak biasa selalu selebar isinya, sedangkan anak yang
/// dibungkus [Susut] memakai sisa ruang. Bila sisa tidak cukup, lebih dulu
/// anak `Susut(hilang: true)` disembunyikan seluruhnya dari yang paling kanan,
/// lalu anak [Susut] lain dipendekkan (tidak di bawah [lebarMinimumSusut]),
/// juga dari kanan. Dipakai bar status (DD29) supaya keterangan mengalah
/// sebelum nama, dan status tidak pernah terpotong (`Row` dengan `Flexible` membagi rata
/// dan memotong terlalu dini).
class BarisSusut extends MultiChildRenderObjectWidget {
  /// Membuat baris.
  const BarisSusut({required super.children, super.key});

  /// Lebar terkecil anak [Susut], supaya "…" tetap terlihat.
  static const double lebarMinimumSusut = 16;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderBarisSusut();
}

/// Menandai anak [BarisSusut] yang boleh mengalah. Tanpa [hilang], isinya
/// harus mengurus sendiri lebar yang kurang (mis. `Text` dengan elipsis).
class Susut extends ParentDataWidget<_DataSusut> {
  /// Membuat penanda.
  const Susut({required super.child, this.hilang = false, super.key});

  /// Disembunyikan seluruhnya, bukan dipendekkan, saat ruang kurang.
  final bool hilang;

  @override
  void applyParentData(RenderObject renderObject) {
    final data = renderObject.parentData! as _DataSusut;
    if (data.susut == !hilang && data.hilang == hilang) return;
    data
      ..susut = !hilang
      ..hilang = hilang;
    renderObject.parent?.markNeedsLayout();
  }

  @override
  Type get debugTypicalAncestorWidgetClass => BarisSusut;
}

class _DataSusut extends ContainerBoxParentData<RenderBox> {
  bool susut = false;
  bool hilang = false;
  bool tersembunyi = false;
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
    final hilang = <RenderBox, double>{};
    for (var a = firstChild; a != null; a = childAfter(a)) {
      final data = a.parentData! as _DataSusut;
      data.tersembunyi = false;
      if (data.susut) {
        susut[a] = a.getMaxIntrinsicWidth(constraints.maxHeight);
      } else if (data.hilang) {
        hilang[a] = a.getMaxIntrinsicWidth(constraints.maxHeight);
      } else {
        a.layout(bebas, parentUsesSize: true);
        tetap += a.size.width;
      }
    }
    double jumlah(Map<RenderBox, double> m) =>
        m.values.fold(0.0, (j, l) => j + l);
    var lebih = tetap + jumlah(susut) + jumlah(hilang) - constraints.maxWidth;
    for (final MapEntry(key: a, value: lebar)
        in hilang.entries.toList().reversed) {
      if (lebih > 0) {
        (a.parentData! as _DataSusut).tersembunyi = true;
        lebih -= lebar;
        a.layout(BoxConstraints.tight(Size.zero), parentUsesSize: true);
      } else {
        a.layout(bebas, parentUsesSize: true);
      }
    }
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

  // Anak yang disembunyikan tidak digambar, tidak menerima penunjuk, dan
  // tidak dibaca pembaca layar (isinya ada di tooltip).
  @override
  void paint(PaintingContext context, Offset offset) {
    for (var a = firstChild; a != null; a = childAfter(a)) {
      final data = a.parentData! as _DataSusut;
      if (!data.tersembunyi) context.paintChild(a, data.offset + offset);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (var a = lastChild; a != null; a = childBefore(a)) {
      final data = a.parentData! as _DataSusut;
      if (data.tersembunyi) continue;
      final anak = a;
      final kena = result.addWithPaintOffset(
        offset: data.offset,
        position: position,
        hitTest: (hasil, titik) => anak.hitTest(hasil, position: titik),
      );
      if (kena) return true;
    }
    return false;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    for (var a = firstChild; a != null; a = childAfter(a)) {
      if (!(a.parentData! as _DataSusut).tersembunyi) visitor(a);
    }
  }
}
