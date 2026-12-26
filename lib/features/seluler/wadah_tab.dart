/// Wadah cabang tab app HP (KM2). Menggantikan bawaan `indexedStack` go_router
/// supaya kartu yang mekar bisa digambar di antara dua cabang.
library;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show TickerCanceled;
import 'package:flutter/services.dart' show PredictiveBackEvent;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:motor/motor.dart';

import '../../core/seluler/mekar.dart';
import '../../ui/tema_seluler/gerak_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gerak_getar.dart';
import 'gulir_tab.dart';
import 'mekar_seluler.dart';
import 'rute_seluler.dart';

/// Hanya cabang aktif yang digambar dan beranimasi; cabang lain tetap hidup,
/// jadi posisi gulirnya tidak hilang. Selama mekar atau mundur, cabang asal
/// ikut digambar di belakang Detail.
class WadahTab extends ConsumerStatefulWidget {
  /// Membuat wadah.
  const WadahTab({required this.shell, required this.anak, super.key});

  /// Cangkang cabang dari go_router.
  final StatefulNavigationShell shell;

  /// Navigator tiap cabang, urut seperti tombol dock.
  final List<Widget> anak;

  @override
  ConsumerState<WadahTab> createState() => _WadahTabState();
}

/// Lebar zona seret di tepi kiri (KM6, navigasi tiga tombol).
const double _lebarTepi = 26;

/// Kunci zona seret tepi.
const Key kunciTepiMundur = Key('tepi-mundur');

class _WadahTabState extends ConsumerState<WadahTab>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final SingleMotionController _q = SingleMotionController(
    motion: PegasSeluler.halaman,
    vsync: this,
    initialValue: 1,
  );
  late final SingleMotionController _dx = SingleMotionController(
    motion: PegasSeluler.kembali,
    vsync: this,
    initialValue: 0,
  );

  late final MekarNotifier _mekar = ref.read(mekarProvider.notifier);
  SesiMekar? _sesi;
  int _tabAsal = 0;

  /// Kotak kartu asal dalam koordinat wadah.
  Rect _asal = Rect.zero;
  bool _sedangMundur = false;

  /// Titik awal seret di tepi; null = tidak sedang diseret.
  double? _awalSeret;

  @override
  void initState() {
    super.initState();
    _mekar.penjalanMundur = _mundur;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _mekar.penjalanMundur = null;
    _q.dispose();
    _dx.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(WadahTab lama) {
    super.didUpdateWidget(lama);
    final dulu = lama.shell.currentIndex;
    final kini = widget.shell.currentIndex;
    if (dulu == kini) return;
    final sesi = ref.read(mekarProvider);
    if (kini == tabDetail && sesi != null && !sesi.dimulai) {
      _mulai(sesi, dulu);
    } else if (_sesi != null) {
      // KM4: keluar lewat dock, notifikasi, atau pintasan.
      _lepas();
    }
  }

  Rect? _keWadah(Rect global) {
    final kotak = context.findRenderObject();
    if (kotak is! RenderBox || !kotak.hasSize) return null;
    return kotak.globalToLocal(global.topLeft) & global.size;
  }

  void _mulai(SesiMekar sesi, int tabAsal) {
    sesi.dimulai = true;
    _sesi = sesi;
    _tabAsal = tabAsal;
    _sedangMundur = false;
    _asal = _keWadah(sesi.asal) ?? sesi.asal;
    _dx.value = 0;
    final penuh = gerakPenuh(context, ref);
    _q.value = penuh ? 0 : 1;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _sesi != sesi) return;
      ref.read(getarProvider)(JenisGetar.jadi);
      if (penuh) _jalankan(_q, 1);
    });
  }

  /// Menunggu [c] sampai di [tujuan]; false bila dipotong.
  Future<bool> _jalankan(
    SingleMotionController c,
    double tujuan, {
    double? kecepatan,
  }) async {
    try {
      await c.animateTo(tujuan, withVelocity: kecepatan).orCancel;
    } on TickerCanceled {
      return false;
    }
    if (mounted) c.value = tujuan;
    return mounted;
  }

  /// Membuang sesi di layar; kartu asal tampil lagi sesudah frame ini.
  void _lepas() {
    final sesi = _sesi;
    _sesi = null;
    _sedangMundur = false;
    _q.value = 1;
    _dx.value = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(mekarProvider) == sesi) _mekar.akhiri();
    });
  }

  Future<void> _mundur({double kecepatan = 0}) async {
    final sesi = _sesi;
    if (sesi == null || _sedangMundur) return;
    // KM4: kartu asal sudah tidak ada atau di luar layar.
    final kini = sesi.sumber.mounted ? sesi.sumber.kotak() : null;
    final lokal = kini == null ? null : _keWadah(kini);
    final ukuran = context.size!;
    if (lokal != null && lokal.overlaps(Offset.zero & ukuran)) {
      _asal = lokal;
    } else {
      final c = kotakCadangan(ukuran.width, ukuran.height);
      _asal = Rect.fromLTWH(c.x, c.y, c.w, c.h);
    }
    if (gerakPenuh(context, ref)) {
      setState(() => _sedangMundur = true);
      _jalankan(_dx, 0, kecepatan: kecepatan);
      if (!await _jalankan(_q, 0) || _sesi != sesi) return;
    }
    widget.shell.goBranch(_tabAsal);
  }

  /// Mundur boleh diisyaratkan: Detail hasil mekar sedang paling atas, tanpa
  /// sub-halaman, lembar, atau dialog di atasnya.
  bool get _bisaDitarik {
    if (_sesi == null || _sedangMundur) return false;
    if (widget.shell.currentIndex != tabDetail) return false;
    if (ModalRoute.of(context)?.isCurrent == false) return false;
    final cabang = widget.shell.route.branches[tabDetail];
    return widget.shell.shellRouteContext.routerState.uri.path ==
            rutDetailSeluler &&
        cabang.navigatorKey.currentState?.canPop() != true;
  }

  /// Detail mengikuti jari; versi diam tidak bergeser (GD6).
  void _tarik(double dx) {
    if (!gerakPenuh(context, ref)) return;
    _dx.value = dx > 0 ? dx : 0;
  }

  void _batalTarik() {
    if (_dx.value > 0) _jalankan(_dx, 0);
  }

  // KM6, navigasi isyarat: sapuan tepi diambil sistem, jadi geraknya mengikuti
  // kemajuan yang dilaporkan Android. Keputusan jadi atau batal milik sistem.
  @override
  bool handleStartBackGesture(PredictiveBackEvent backEvent) =>
      !backEvent.isButtonEvent && _bisaDitarik;

  @override
  void handleUpdateBackGestureProgress(PredictiveBackEvent backEvent) {
    if (_sesi == null) return;
    _tarik(backEvent.progress * 0.33 * context.size!.width);
  }

  @override
  void handleCommitBackGesture() {
    ref.read(getarProvider)(JenisGetar.jadi);
    _mundur();
  }

  @override
  void handleCancelBackGesture() => _batalTarik();

  // KM5, navigasi tiga tombol: seret sendiri dari tepi kiri.
  void _lepasTepi(double kecepatan) {
    if (_awalSeret == null) return;
    _awalSeret = null;
    final lebar = context.size!.width;
    if (mundurJadi(jarak: _jarakSeret, kecepatan: kecepatan, lebar: lebar)) {
      ref.read(getarProvider)(JenisGetar.jadi);
      _mundur(kecepatan: kecepatan);
    } else {
      _batalTarik();
    }
  }

  double _jarakSeret = 0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, batas) => AnimatedBuilder(
      animation: Listenable.merge([_q, _dx]),
      builder: (context, _) => _gambar(batas.biggest),
    ),
  );

  Widget _gambar(Size ukuran) {
    final sesi = _sesi;
    final aktif = widget.shell.currentIndex;
    final q = _q.value;
    final bergerak = sesi != null && (_sedangMundur || q < 1 || _dx.value > 0);
    final g = bergerak
        ? gambarMekar(
            q: q,
            dx: _dx.value,
            asal: (
              x: _asal.left,
              y: _asal.top,
              w: _asal.width,
              h: _asal.height,
            ),
            lebar: ukuran.width,
            tinggi: ukuran.height,
          )
        : null;
    // Detail di atas cabang asal selama sesi.
    final urutan = [
      for (var i = 0; i < widget.anak.length; i++)
        if (sesi == null || i != tabDetail) i,
      if (sesi != null) tabDetail,
    ];
    return ColoredBox(
      color: WarnaSeluler.dasar,
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final i in urutan)
            KeyedSubtree(
              key: ValueKey(i),
              child: _cabang(
                i,
                tampil: g == null
                    ? i == aktif
                    : i == tabDetail || i == _tabAsal,
                detail: i == tabDetail ? g : null,
                belakang: i == _tabAsal ? g : null,
              ),
            ),
          // KM6: zona seret hanya untuk Detail yang dibuka lewat kartu.
          if (sesi != null && aktif == tabDetail && !_sedangMundur)
            Positioned(
              key: kunciTepiMundur,
              left: 0,
              top: 0,
              bottom: 0,
              width: _lebarTepi,
              child: Listener(
                behavior: HitTestBehavior.translucent,
                // Dibatalkan sistem bukan dilepas: `onDragEnd` tetap
                // dipanggil, jadi ditandai lebih dulu di sini.
                onPointerCancel: (_) {
                  _awalSeret = null;
                  _batalTarik();
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  excludeFromSemantics: true,
                  onHorizontalDragDown: (d) {
                    _awalSeret = d.globalPosition.dx;
                    _jarakSeret = 0;
                  },
                  onHorizontalDragUpdate: (d) {
                    final awal = _awalSeret;
                    if (awal == null || !_bisaDitarik) return;
                    _jarakSeret = d.globalPosition.dx - awal;
                    _tarik(_jarakSeret);
                  },
                  onHorizontalDragEnd: (d) =>
                      _lepasTepi(d.velocity.pixelsPerSecond.dx),
                  onHorizontalDragCancel: () {
                    _awalSeret = null;
                    _batalTarik();
                  },
                ),
              ),
            ),
          if (g != null && g.opasitasHantu > 0)
            Positioned.fromRect(
              key: kunciBayanganKartu,
              rect: _asal,
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Opacity(
                    opacity: g.opasitasHantu,
                    child: Material(
                      type: MaterialType.transparency,
                      child: sesi!.bayangan,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Susunan tiap cabang tetap sama; hanya angkanya yang berubah.
  Widget _cabang(
    int i, {
    required bool tampil,
    required GambarMekar? detail,
    required GambarMekar? belakang,
  }) {
    final geser = detail == null ? 0.0 : _dx.value.clamp(0.0, double.infinity);
    final skala = detail?.skalaDetail ?? belakang?.skalaBelakang ?? 1;
    return Offstage(
      offstage: !tampil,
      child: TickerMode(
        enabled: tampil,
        // KM7: halaman belakang tidak disentuh dan tidak dibacakan.
        child: IgnorePointer(
          ignoring: belakang != null,
          child: ExcludeSemantics(
            excluding: belakang != null,
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..translateByDouble(geser, 0, 0, 1)
                ..scaleByDouble(skala, skala, 1, 1),
              child: ClipRRect(
                clipper: _Potong(detail, belakang?.radiusBelakang ?? 0),
                clipBehavior: detail == null && belakang == null
                    ? Clip.none
                    : Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: WarnaSeluler.dasar,
                      child: Opacity(
                        opacity: detail?.opasitasIsi ?? 1,
                        child: widget.anak[i],
                      ),
                    ),
                    if (belakang != null)
                      ColoredBox(
                        color: WarnaSeluler.tirai.withValues(
                          alpha: belakang.redup,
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

/// Potongan Detail yang mekar, atau sudut membulat halaman belakang.
class _Potong extends CustomClipper<RRect> {
  _Potong(this.detail, this.radiusBelakang);

  final GambarMekar? detail;
  final double radiusBelakang;

  @override
  RRect getClip(Size size) {
    final d = detail;
    return d == null
        ? RRect.fromRectAndRadius(
            Offset.zero & size,
            Radius.circular(radiusBelakang),
          )
        : RRect.fromLTRBR(
            d.kiri,
            d.atas,
            size.width - d.kanan,
            size.height - d.bawah,
            Radius.circular(d.radius),
          );
  }

  @override
  bool shouldReclip(_Potong lama) =>
      lama.detail != detail || lama.radiusBelakang != radiusBelakang;
}
