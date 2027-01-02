import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/orbit/orbit_model.dart';
import 'orbit_painter.dart';
import 'orbit_scene.dart';
import 'orbit_state.dart';

/// Kanvas 3D Orbit: CustomPaint, gestur, dan Ticker. Gestur diterjemahkan
/// menjadi perintah ke [OrbitNotifier]; kamera digerakkan [OrbitGerak]
/// (T5, T6). Tidak ada engine 3D: proyeksi sendiri (`orbit_math.dart`).
class OrbitView extends ConsumerStatefulWidget {
  /// Membuat kanvas untuk [data]; [redup] bila data basi.
  const OrbitView({required this.data, this.redup = false, super.key});

  /// Data yang digambar.
  final OrbitSnapshot data;

  /// Data basi: planet diredupkan.
  final bool redup;

  @override
  ConsumerState<OrbitView> createState() => _OrbitViewState();
}

/// Hanya untuk uji: true mematikan Ticker kanvas supaya `pumpAndSettle` di uji
/// lain (yang melewati tab Orbit) bisa selesai. Uji Orbit memanggil
/// `OrbitGerak.langkah` sendiri. Selalu false di aplikasi.
@visibleForTesting
bool orbitTanpaTicker = false;

class _OrbitViewState extends ConsumerState<OrbitView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _terakhir = Duration.zero;
  double _akum = 0;

  Offset? _turun;
  Offset _posisiTerakhir = Offset.zero;
  double _jarakGeser = 0;
  Size _ukuran = Size.zero;
  bool _diAtasKlik = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    if (!orbitTanpaTicker) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    final gerak = ref.read(orbitGerakProvider);
    final dt = (elapsed - _terakhir).inMicroseconds / 1e6;
    _terakhir = elapsed;
    if (dt <= 0) return;
    _akum += dt > 0.1 ? 0.1 : dt;
    // Hanya aliran dan denyut yang berjalan: 30 kali per detik sudah cukup.
    final berat =
        gerak.terbang ||
        gerak.menyeret ||
        (gerak.auto && !gerak.kurangiGerak) ||
        gerak.pisah != (gerak.pisahTarget ? 1.0 : 0.0);
    if (!berat && _akum < 1 / 30) return;
    final langkah = _akum;
    _akum = 0;
    gerak.langkah(langkah);
  }

  OrbitScene _scene() {
    final gerak = ref.read(orbitGerakProvider);
    return bangunScene(
      data: widget.data,
      state: ref.read(orbitProvider),
      kamera: gerak.kamera,
      pisah: gerak.pisah,
      ukuran: _ukuran,
    );
  }

  void _klik(Offset p) {
    final hit = cariHit(_scene(), p);
    final n = ref.read(orbitProvider.notifier);
    switch (hit) {
      case HitPlanet(:final kode):
        n.pilih(kode);
      case HitSektor(:final id):
        n.pilihSektor(id);
      case HitMatahari():
        n.pilih(kodeIhsgOrbit);
      case null:
        break;
    }
  }

  void _turunPointer(PointerDownEvent e) {
    if (e.buttons != kPrimaryButton) return;
    _turun = e.localPosition;
    _posisiTerakhir = e.localPosition;
    _jarakGeser = 0;
    ref.read(orbitGerakProvider).mulaiSeret();
  }

  void _gerakPointer(PointerMoveEvent e) {
    final awal = _turun;
    if (awal == null) return;
    final d = e.localPosition - _posisiTerakhir;
    _jarakGeser += d.dx.abs() + d.dy.abs();
    _posisiTerakhir = e.localPosition;
    ref
        .read(orbitGerakProvider)
        .seretKe(e.localPosition.dx - awal.dx, e.localPosition.dy - awal.dy);
  }

  void _naikPointer(PointerUpEvent e) {
    if (_turun == null) return;
    ref.read(orbitGerakProvider).akhiriSeret();
    // Klik setelah seret lebih dari 3 px diabaikan.
    if (_jarakGeser <= 3) _klik(e.localPosition);
    _turun = null;
  }

  void _batalPointer(PointerCancelEvent e) {
    ref.read(orbitGerakProvider).akhiriSeret();
    _turun = null;
  }

  void _sinyal(PointerSignalEvent e) {
    if (e is PointerScrollEvent) {
      ref.read(orbitGerakProvider).roda(masuk: e.scrollDelta.dy < 0);
    }
  }

  void _hover(PointerHoverEvent e) {
    if (_turun != null) return;
    final di = cariHit(_scene(), e.localPosition) != null;
    if (di != _diAtasKlik) setState(() => _diAtasKlik = di);
  }

  @override
  Widget build(BuildContext context) {
    final gerak = ref.watch(orbitGerakProvider);
    final state = ref.watch(orbitProvider);
    final kurangi = MediaQuery.disableAnimationsOf(context);
    if (gerak.kurangiGerak != kurangi) {
      // Gerak dikurangi mengikuti pengaturan sistem (T10).
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(orbitProvider.notifier).kurangiGerak(kurangi);
      });
    }
    return LayoutBuilder(
      builder: (context, c) {
        _ukuran = Size(c.maxWidth, c.maxHeight);
        return Semantics(
          container: true,
          label:
              'Kanvas Orbit 3D. IHSG di tengah, saham sebagai planet. Semua '
              'fungsi juga ada di daftar Saham dan tombol kontrol.',
          excludeSemantics: true,
          child: MouseRegion(
            cursor: _diAtasKlik
                ? SystemMouseCursors.click
                : SystemMouseCursors.grab,
            onHover: _hover,
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: _turunPointer,
              onPointerMove: _gerakPointer,
              onPointerUp: _naikPointer,
              onPointerCancel: _batalPointer,
              onPointerSignal: _sinyal,
              child: RepaintBoundary(
                child: CustomPaint(
                  size: Size.infinite,
                  painter: OrbitPainter(
                    data: widget.data,
                    state: state,
                    gerak: gerak,
                    redup: widget.redup,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
