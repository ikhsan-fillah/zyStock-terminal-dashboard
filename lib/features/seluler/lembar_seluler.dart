/// Satu pintu semua lembar bawah app HP (LB1 sampai LB5): kaca, gagang, pegas
/// `lembar`, ditarik turun untuk menutup, dan satu getar saat tertutup.
library;

import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/seluler/gerak.dart';
import '../../ui/tema_seluler/gerak_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gerak_getar.dart';

/// Kunci badan lembar (bagian berkaca yang bergerak).
const Key kunciBadanLembar = Key('badan-lembar');

/// Kunci daerah gagang.
const Key kunciGagangLembar = Key('gagang-lembar');

// LB2 dan LB3.
const double _jarakTepi = 8, _sudut = 36, _bagianTinggiMaks = 0.88;
const double _bagianTutup = 0.35, _kecepatanTutup = 700, _karetAtas = 36;

/// Membuka lembar di atas dock. Mengembalikan nilai `Navigator.pop`.
Future<T?> bukaLembarSeluler<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool sampaiTertutup = false,
}) {
  final wadah = ProviderScope.containerOf(context);
  final penuh =
      wadah.read(sakelarGerakPenuhProvider) &&
      !MediaQuery.disableAnimationsOf(context); // GD6
  final rute = _RuteLembar<T>(
    isi: builder,
    penuh: penuh,
    getar: () => wadah.read(getarProvider)(JenisGetar.jadi),
    label: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    namaRute: MaterialLocalizations.of(context).dialogLabel, // LB5
  );
  final hasil = Navigator.of(context, rootNavigator: true).push(rute);
  // [sampaiTertutup]: selesai sesudah lembarnya benar-benar hilang (TG1).
  return sampaiTertutup ? rute.completed : hasil;
}

/// Tombol tutup bulat 44 px di kepala lembar (LB2).
class TombolTutupLembar extends StatelessWidget {
  /// Membuat tombol.
  const TombolTutupLembar({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: 'Tutup',
    excludeSemantics: true,
    onTap: () => Navigator.of(context).pop(),
    child: Material(
      color: WarnaSeluler.permukaan2,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(),
        child: const SizedBox.square(
          dimension: 44,
          child: Center(child: IkonSeluler(JenisIkon.silang, ukuran: 20)),
        ),
      ),
    ),
  );
}

/// Simulasi yang langsung sampai: versi diam (GD6).
class SimulasiLangsung extends Simulation {
  /// Membuat simulasi ke [akhir].
  SimulasiLangsung(this.akhir);

  /// Nilai tujuan.
  final double akhir;

  @override
  double x(double time) => akhir;

  @override
  double dx(double time) => 0;

  @override
  bool isDone(double time) => true;
}

/// Nilai animasinya: 1 terbuka penuh, 0 tertutup; boleh lebih dari 1 (karet).
class _RuteLembar<T> extends PopupRoute<T> {
  _RuteLembar({
    required this.isi,
    required this.penuh,
    required this.getar,
    required this.label,
    required this.namaRute,
  });

  final WidgetBuilder isi;
  final bool penuh;
  final VoidCallback getar;
  final String label;

  /// Yang dibacakan pembaca layar saat lembar terbuka.
  final String namaRute;

  /// Kecepatan jari saat dilepas, dalam bagian lembar per detik.
  double kecepatanTutup = 0;

  /// Kendali animasi rute, untuk lembar yang ditarik.
  AnimationController get kendali => controller!;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => label;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);

  @override
  AnimationController createAnimationController() =>
      AnimationController.unbounded(vsync: navigator!, debugLabel: debugLabel);

  @override
  Simulation createSimulation({required bool forward}) {
    final akhir = forward ? 1.0 : 0.0;
    if (!penuh) return SimulasiLangsung(akhir);
    return PegasSeluler.lembar.createSimulation(
      start: controller!.value,
      end: akhir,
      velocity: forward ? 0 : kecepatanTutup,
    );
  }

  // LB5: lewat jalan apa pun menutupnya, satu getar.
  @override
  bool didPop(T? result) {
    getar();
    return super.didPop(result);
  }

  // LB3: tirai 0,62 x (1 - y / tinggi).
  @override
  Widget buildModalBarrier() => AnimatedBuilder(
    animation: animation!,
    builder: (context, _) => ModalBarrier(
      color: WarnaSeluler.tirai.withValues(
        alpha: 0.62 * jepit(animation!.value, 0, 1),
      ),
      semanticsLabel: barrierLabel,
    ),
  );

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => _Lembar(rute: this);
}

class _Lembar extends StatefulWidget {
  const _Lembar({required this.rute});

  final _RuteLembar<Object?> rute;

  @override
  State<_Lembar> createState() => _LembarState();
}

class _LembarState extends State<_Lembar> {
  final _badan = GlobalKey();
  late final _PengendaliGulir _gulir = _PengendaliGulir(this);

  /// Simpangan jari dari posisi terbuka (px, turun positif), sebelum karet.
  double _tarik = 0;

  AnimationController get _anim => widget.rute.kendali;

  double get _tinggi => _badan.currentContext?.size?.height ?? 1;

  bool get tergeser => _tarik != 0;

  @override
  void dispose() {
    _gulir.dispose();
    super.dispose();
  }

  // GD2: sentuhan baru mengambil alih dari posisi saat itu.
  void _ambil() {
    final y = (1 - _anim.value) * _tinggi;
    _tarik = y < 0 ? 0 : y;
  }

  void geser(double dy) {
    if (!widget.rute.isCurrent) return;
    if (!tergeser) _ambil();
    _tarik += dy;
    final y = _tarik < 0 ? karet(_tarik, _karetAtas) : _tarik;
    _anim.value = 1 - y / _tinggi;
  }

  /// [kecepatan] jari dalam px per detik, turun positif.
  void lepas(double kecepatan) {
    if (!widget.rute.isCurrent) return;
    final y = _tarik;
    _tarik = 0;
    final tutup = lewatAmbang(
      jarak: y,
      ambangJarak: _bagianTutup * _tinggi,
      kecepatan: kecepatan,
      ambangKecepatan: _kecepatanTutup,
    );
    if (tutup) {
      widget.rute.kecepatanTutup = -kecepatan / _tinggi;
      Navigator.of(context).pop();
    } else if (widget.rute.penuh) {
      _anim.animateWith(
        PegasSeluler.lembar.createSimulation(
          start: _anim.value,
          velocity: -kecepatan / _tinggi,
        ),
      );
    } else {
      _anim.value = 1;
    }
  }

  Widget _penarik({required Widget child, double? slop}) => RawGestureDetector(
    behavior: HitTestBehavior.translucent,
    gestures: {
      VerticalDragGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<VerticalDragGestureRecognizer>(
            VerticalDragGestureRecognizer.new,
            (r) {
              r
                ..gestureSettings = slop == null
                    ? MediaQuery.maybeGestureSettingsOf(context)
                    : DeviceGestureSettings(touchSlop: slop)
                ..onStart = ((_) => _ambil())
                ..onUpdate = ((d) => geser(d.primaryDelta!))
                ..onEnd = ((d) => lepas(d.primaryVelocity ?? 0))
                ..onCancel = (() => tergeser ? lepas(0) : null);
            },
          ),
    },
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // LB4: papan ketik mendorong lembar ke atas.
    final bawah = math.max(media.viewInsets.bottom, media.viewPadding.bottom);
    final tinggiMaks = math.min(
      media.size.height * _bagianTinggiMaks,
      media.size.height - media.viewPadding.top - bawah - 2 * _jarakTepi,
    );
    const bentuk = BorderRadius.all(Radius.circular(_sudut));
    final badan = DecoratedBox(
      key: _badan,
      decoration: const BoxDecoration(
        borderRadius: bentuk,
        boxShadow: [
          BoxShadow(
            color: WarnaSeluler.bayanganKaca,
            blurRadius: 30,
            offset: Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        key: kunciBadanLembar,
        borderRadius: bentuk,
        // TT3: kaca hanya di dock dan lembar.
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: Material(
            color: WarnaSeluler.kaca,
            shape: const RoundedRectangleBorder(
              borderRadius: bentuk,
              side: BorderSide(color: WarnaSeluler.tepiKaca),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _penarik(
                  slop: 6, // GD3
                  child: SizedBox(
                    key: kunciGagangLembar,
                    height: 24,
                    child: Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: WarnaSeluler.teks3,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ),
                Flexible(
                  child: MediaQuery(
                    // Ruang bawah sudah diurus bingkainya.
                    data: media.copyWith(
                      padding: EdgeInsets.zero,
                      viewPadding: EdgeInsets.zero,
                    ),
                    child: PrimaryScrollController(
                      controller: _gulir,
                      automaticallyInheritForPlatforms: TargetPlatform.values
                          .toSet(),
                      child: Builder(builder: widget.rute.isi),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: widget.rute.namaRute,
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            _jarakTepi + media.viewPadding.left,
            0,
            _jarakTepi + media.viewPadding.right,
            _jarakTepi + bawah,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: tinggiMaks, maxWidth: 640),
            child: AnimatedBuilder(
              animation: _anim,
              builder: (context, child) {
                final v = _anim.value;
                return Transform.translate(
                  offset: Offset(0, math.max(0, 1 - v) * (_jarakTepi + bawah)),
                  child: FractionalTranslation(
                    translation: Offset(0, 1 - v),
                    child: child,
                  ),
                );
              },
              child: RepaintBoundary(child: _penarik(child: badan)), // GD9
            ),
          ),
        ),
      ),
    );
  }
}

/// Pengendali gulir isi lembar: tarikan turun di puncak menggerakkan lembar.
class _PengendaliGulir extends ScrollController {
  _PengendaliGulir(this.lembar);

  final _LembarState lembar;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _PosisiGulir(
    lembar,
    physics: physics,
    context: context,
    oldPosition: oldPosition,
  );
}

class _PosisiGulir extends ScrollPositionWithSingleContext {
  _PosisiGulir(
    this.lembar, {
    required super.physics,
    required super.context,
    super.oldPosition,
  });

  final _LembarState lembar;

  /// Isi yang tidak bisa digulir: seluruh lembar menjadi daerah tarik.
  bool get _takBergulir => maxScrollExtent <= minScrollExtent;

  @override
  void applyUserOffset(double delta) {
    // LB4: isi bergulir dulu; lembar baru ikut saat isi sudah di puncak.
    if (lembar.tergeser ||
        _takBergulir ||
        (delta > 0 && pixels <= minScrollExtent)) {
      lembar.geser(delta);
    } else {
      super.applyUserOffset(delta);
    }
  }

  @override
  void goBallistic(double velocity) {
    if (lembar.tergeser) {
      lembar.lepas(-velocity);
      super.goBallistic(0);
    } else {
      super.goBallistic(velocity);
    }
  }
}
