import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// Baris panel yang tingginya mengikuti panel tertinggi (permintaan Ikhsan
/// 3 Des 2026: tiap sub tab Detail setinggi isinya, tidak dibatasi 420 px).
///
/// Pengganti `IntrinsicHeight` + `Row`, yang tidak bisa dipakai karena panel
/// memuat `LayoutBuilder`. Tahap 1: tiap anak diukur selebar jatahnya dan
/// setinggi isinya. Tahap 2: semua anak diberi tinggi anak tertinggi, jadi
/// batas panel sejajar.
///
/// [tinggiMinimum]: panel yang dirancang mengisi tinggi yang diberikan (memakai
/// `Expanded`, mis. tab Fundamental) mengukur sangat pendek bila dibiarkan
/// bebas, jadi tinggi baris tidak pernah di bawah angka ini.
///
/// [lebar] sejajar dengan [children]: angka berarti lebar tetap, `null` berarti
/// mengisi sisa lebar (dibagi rata bila ada lebih dari satu).
class BarisSamaTinggi extends MultiChildRenderObjectWidget {
  /// Membuat baris. [lebar] harus sepanjang [children].
  const BarisSamaTinggi({
    required this.lebar,
    required super.children,
    this.jarak = 0,
    this.tinggiMinimum = 0,
    super.key,
  });

  /// Lebar tiap anak; `null` mengisi sisa.
  final List<double?> lebar;

  /// Jarak antaranak.
  final double jarak;

  /// Tinggi baris terkecil.
  final double tinggiMinimum;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderBarisSamaTinggi(
        lebar: lebar,
        jarak: jarak,
        tinggiMinimum: tinggiMinimum,
      );

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    (renderObject as _RenderBarisSamaTinggi)
      ..lebar = lebar
      ..jarak = jarak
      ..tinggiMinimum = tinggiMinimum;
  }
}

/// Data posisi anak.
class _DataAnak extends ContainerBoxParentData<RenderBox> {}

class _RenderBarisSamaTinggi extends RenderBox
    with
        ContainerRenderObjectMixin<
          RenderBox,
          ContainerBoxParentData<RenderBox>
        >,
        RenderBoxContainerDefaultsMixin<
          RenderBox,
          ContainerBoxParentData<RenderBox>
        > {
  _RenderBarisSamaTinggi({
    required this._lebar,
    required this._jarak,
    required this._tinggiMinimum,
  });

  List<double?> _lebar;
  set lebar(List<double?> v) {
    if (listEquals(v, _lebar)) return;
    _lebar = v;
    markNeedsLayout();
  }

  double _tinggiMinimum;
  set tinggiMinimum(double v) {
    if (v == _tinggiMinimum) return;
    _tinggiMinimum = v;
    markNeedsLayout();
  }

  double _jarak;
  set jarak(double v) {
    if (v == _jarak) return;
    _jarak = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _DataAnak) child.parentData = _DataAnak();
  }

  /// Lebar tiap anak untuk lebar total [total].
  List<double> _hitungLebar(double total) {
    final n = _lebar.length;
    final tetap = _lebar.nonNulls.fold<double>(0, (a, b) => a + b);
    final banyakFleksibel = _lebar.where((w) => w == null).length;
    final sisa = math.max(0.0, total - tetap - _jarak * (n - 1));
    final bagian = banyakFleksibel == 0 ? 0.0 : sisa / banyakFleksibel;
    return [for (final w in _lebar) w ?? bagian];
  }

  @override
  void performLayout() {
    final total = constraints.maxWidth;
    final lebar = _hitungLebar(total);
    final anak = <RenderBox>[];
    var c = firstChild;
    while (c != null) {
      anak.add(c);
      c = childAfter(c);
    }
    assert(anak.length == lebar.length, 'lebar dan anak harus sama banyak');

    // Tahap 1: tinggi bebas.
    var tertinggi = 0.0;
    for (var i = 0; i < anak.length; i++) {
      anak[i].layout(
        BoxConstraints(minWidth: lebar[i], maxWidth: lebar[i]),
        parentUsesSize: true,
      );
      tertinggi = math.max(tertinggi, anak[i].size.height);
    }
    tertinggi = math.max(tertinggi, _tinggiMinimum);
    // Tahap 2: semua setinggi yang tertinggi.
    var x = 0.0;
    for (var i = 0; i < anak.length; i++) {
      anak[i].layout(
        BoxConstraints.tightFor(width: lebar[i], height: tertinggi),
        parentUsesSize: true,
      );
      (anak[i].parentData! as _DataAnak).offset = Offset(x, 0);
      x += lebar[i] + _jarak;
    }
    size = constraints.constrain(Size(total, tertinggi));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
