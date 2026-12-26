/// G15 (GB1, GB4, GB5, GB6): baris yang ditarik ke kiri untuk satu aksi.
/// Dipakai daftar "Perlu keputusan" dan nanti riwayat chat.
library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:motor/motor.dart';

import '../../core/seluler/geser_baris.dart';
import '../../ui/tema_seluler/gerak_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gerak_getar.dart';

/// GB4: baris yang terakhir ditarik. Baris lain kembali ke tempatnya.
final _barisDitarik = ValueNotifier<Object?>(null);

/// Kunci panel di belakang baris yang sedang ditarik.
const Key kunciPanelGeser = Key('panel-geser');

/// Membungkus satu baris [child] yang berlatar penuh.
class GeserBaris extends ConsumerStatefulWidget {
  /// Membuat baris.
  const GeserBaris({
    required this.label,
    required this.ikon,
    required this.onJadi,
    required this.child,
    this.warnaJadi = WarnaSeluler.lavender,
    super.key,
  });

  /// Nama aksi di panel dan untuk pembaca layar (GB5).
  final String label;

  /// Ikon aksi.
  final JenisIkon ikon;

  /// Dijalankan saat tarikan jadi; barisnya kembali ke tempatnya.
  final VoidCallback onJadi;

  /// Warna panel saat sudah lewat ambang.
  final Color warnaJadi;

  /// Isi baris.
  final Widget child;

  @override
  ConsumerState<GeserBaris> createState() => _GeserState();
}

class _GeserState extends ConsumerState<GeserBaris>
    with SingleTickerProviderStateMixin {
  late final SingleMotionController _x = SingleMotionController(
    motion: PegasSeluler.kembali,
    vsync: this,
    initialValue: 0,
  );

  double _geser = 0;
  double _lebar = 0;
  bool _siap = false;
  bool _penuh = true;

  @override
  void initState() {
    super.initState();
    _barisDitarik.addListener(_lain);
  }

  @override
  void dispose() {
    _barisDitarik.removeListener(_lain);
    _x.dispose();
    super.dispose();
  }

  void _lain() {
    if (_barisDitarik.value != this && _x.value != 0) _pulang();
  }

  void _pulang([double? kecepatan]) {
    if (_penuh) {
      _x.animateTo(0, withVelocity: kecepatan);
    } else {
      _x.value = 0;
    }
    if (_siap && mounted) setState(() => _siap = false);
  }

  void _mulai(DragStartDetails d) {
    _x.stop();
    _geser = _x.value;
    _lebar = context.size?.width ?? 0;
    _barisDitarik.value = this;
  }

  void _seret(DragUpdateDetails d) {
    _geser += d.delta.dx;
    final x = posisiGeser(_geser);
    _x.value = x;
    final siap = geserJadi(x, _lebar, 0);
    if (siap == _siap) return;
    // Satu getar saat lewat ambang; mundur lagi tanpa getar.
    if (siap) ref.read(getarProvider)(JenisGetar.jadi);
    setState(() => _siap = siap);
  }

  void _lepas(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond.dx;
    final jadi = geserJadi(_x.value, _lebar, v);
    if (jadi && !_siap) ref.read(getarProvider)(JenisGetar.jadi);
    _pulang(v);
    if (jadi) widget.onJadi();
  }

  @override
  Widget build(BuildContext context) {
    _penuh = gerakPenuh(context, ref);
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: widget.label): widget.onJadi,
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // GB5: untuk pembaca layar isyaratnya diganti aksi bernama di atas,
        // bukan "gulir kiri/kanan".
        excludeFromSemantics: true,
        onHorizontalDragStart: _mulai,
        onHorizontalDragUpdate: _seret,
        onHorizontalDragEnd: _lepas,
        onHorizontalDragCancel: _pulang,
        child: ClipRect(
          child: AnimatedBuilder(
            animation: _x,
            child: widget.child,
            builder: (context, isi) {
              final x = _x.value;
              return Stack(
                children: [
                  // Panel hanya ada selama barisnya bergeser ke kiri.
                  if (x < -0.5) Positioned.fill(child: _panel(x)),
                  Transform.translate(offset: Offset(x, 0), child: isi),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _panel(double x) {
    final t = tampilanGeser(x);
    final warna = _siap ? WarnaSeluler.dasar : WarnaSeluler.teks;
    return ExcludeSemantics(
      child: ColoredBox(
        key: kunciPanelGeser,
        color: _siap ? widget.warnaJadi : WarnaSeluler.permukaan3,
        child: Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Opacity(
              opacity: t.opasitas,
              child: Transform.scale(
                scale: t.skala,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IkonSeluler(widget.ikon, ukuran: 20, warna: warna),
                    const SizedBox(width: 8),
                    Text(
                      widget.label,
                      style: HurufSeluler.isi(
                        14,
                        berat: FontWeight.w700,
                        warna: warna,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
