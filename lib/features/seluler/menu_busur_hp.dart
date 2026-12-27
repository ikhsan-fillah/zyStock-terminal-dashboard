/// Menu busur di tombol Tanya (BS1, BS2, BS4; artboard 46).
library;

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:motor/motor.dart';

import '../../core/seluler/busur.dart';
import '../../ui/tema_seluler/gerak_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gerak_getar.dart';

/// BS1: lama menahan sampai busur terbuka.
const Duration lamaTahanBusur = Duration(milliseconds: 280);

/// Garis tengah butir.
const double _sisiButir = 60;

/// Jarak label dari butirnya.
const double _celahLabel = 8;

/// Satu butir busur.
class ButirBusurHp {
  /// Membuat butir.
  const ButirBusurHp(this.label, this.ikon, this.onPilih);

  /// Tulisan di samping butir.
  final String label;

  /// Ikon di dalam butir.
  final JenisIkon ikon;

  /// Aksinya.
  final VoidCallback onPilih;
}

/// Membungkus tombol: menahannya membuka busur, ketuk biasa tetap milik tombol.
class MenuBusurHp extends ConsumerStatefulWidget {
  /// Membuat menu. Urutan [butir] mengikuti `sudutBusur`.
  const MenuBusurHp({
    required this.butir,
    required this.wajah,
    required this.builder,
    super.key,
  }) : assert(butir.length == 3, 'busur berisi tiga butir');

  /// Tiga butir: Cari saham, Minta analisa, Tanya Claude.
  final List<ButirBusurHp> butir;

  /// Gambar tombol di atas tirai; mengetuknya menutup busur.
  final Widget wajah;

  /// Membuat tombolnya. `buka` dipakai aksi pembaca layar (BS4).
  final Widget Function(BuildContext context, VoidCallback buka) builder;

  @override
  ConsumerState<MenuBusurHp> createState() => _MenuBusurState();
}

class _MenuBusurState extends ConsumerState<MenuBusurHp>
    with TickerProviderStateMixin {
  final OverlayPortalController _lapis = OverlayPortalController();

  late final List<SingleMotionController> _mekar = [
    for (var i = 0; i < 3; i++)
      SingleMotionController(
        motion: PegasSeluler.butir(i),
        vsync: this,
        initialValue: 0,
      ),
  ];

  bool _terbuka = false;
  bool _penuh = true;
  int? _kena;

  /// Pusat tombol, dalam koordinat lapisan.
  Offset _pusat = Offset.zero;
  Size? _layar;

  /// Menandai giliran buka-tutup, supaya penutupan lama tidak menyembunyikan
  /// busur yang sudah dibuka lagi.
  int _giliran = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final layar = MediaQuery.sizeOf(context);
    // Layar diputar: letak tombol berubah, jadi busur ditutup.
    if (_terbuka && _layar != null && layar != _layar) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _tutup();
      });
    }
    _layar = layar;
  }

  @override
  void dispose() {
    for (final m in _mekar) {
      m.dispose();
    }
    super.dispose();
  }

  void _getar(JenisGetar jenis) => ref.read(getarProvider)(jenis);

  void _gerakkan(double tujuan) {
    for (final m in _mekar) {
      if (_penuh) {
        unawaited(m.animateTo(tujuan).orCancel.catchError((Object _) {}));
      } else {
        m.value = tujuan;
      }
    }
  }

  void _buka() {
    if (_terbuka) return;
    final kotak = context.findRenderObject()! as RenderBox;
    final lapis = Overlay.of(context).context.findRenderObject()! as RenderBox;
    _pusat = kotak.localToGlobal(
      kotak.size.center(Offset.zero),
      ancestor: lapis,
    );
    _giliran++;
    _getar(JenisGetar.tangkap);
    setState(() {
      _terbuka = true;
      _kena = null;
    });
    _lapis.show();
    _gerakkan(1);
  }

  Future<void> _tutup() async {
    if (!_terbuka) return;
    final giliran = ++_giliran;
    setState(() {
      _terbuka = false;
      _kena = null;
    });
    if (_penuh) {
      await Future.wait([
        for (final m in _mekar)
          m.animateTo(0).orCancel.catchError((Object _) {}),
      ]);
    } else {
      _gerakkan(0);
    }
    if (mounted && giliran == _giliran) _lapis.hide();
  }

  void _pilih(int i) {
    _getar(JenisGetar.jadi);
    unawaited(_tutup());
    widget.butir[i].onPilih();
  }

  void _geser(Offset global) {
    if (!_terbuka) return;
    final kotak = context.findRenderObject()! as RenderBox;
    final d = kotak.globalToLocal(global) - kotak.size.center(Offset.zero);
    final kena = busurKena(d.dx, d.dy);
    if (kena == _kena) return;
    setState(() => _kena = kena);
    if (kena != null) _getar(JenisGetar.pilih);
  }

  void _lepas() {
    final kena = _kena;
    if (_terbuka && kena != null) _pilih(kena);
  }

  @override
  Widget build(BuildContext context) {
    _penuh = gerakPenuh(context, ref);
    Widget isi = RawGestureDetector(
      gestures: {
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(duration: lamaTahanBusur),
              (r) => r
                ..onLongPressStart = (_) {
                  _buka();
                }
                ..onLongPressMoveUpdate = (d) {
                  _geser(d.globalPosition);
                }
                ..onLongPressEnd = (_) {
                  _lepas();
                },
            ),
      },
      excludeFromSemantics: true,
      child: widget.builder(context, _buka),
    );
    // Tombol kembali menutup busur lebih dulu (BS4).
    if (Router.maybeOf(context)?.backButtonDispatcher != null) {
      isi = BackButtonListener(
        onBackButtonPressed: () async {
          if (!_terbuka) return false;
          unawaited(_tutup());
          return true;
        },
        child: isi,
      );
    }
    return OverlayPortal(
      controller: _lapis,
      overlayChildBuilder: _lapisan,
      child: isi,
    );
  }

  Widget _lapisan(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      ignoring: !_terbuka,
      child: Stack(
        children: [
          Positioned.fill(
            child: BlockSemantics(
              child: Semantics(
                button: true,
                label: 'Tutup menu',
                onTap: () => unawaited(_tutup()),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: () => unawaited(_tutup()),
                  child: AnimatedBuilder(
                    animation: _mekar[1],
                    builder: (_, _) => ColoredBox(
                      color: WarnaSeluler.tirai.withValues(
                        alpha: opasitasTiraiBusur(_mekar[1].value),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          for (var i = 0; i < widget.butir.length; i++)
            Positioned.fill(child: _butir(i)),
          Positioned(
            left: _pusat.dx - 36,
            top: _pusat.dy - 36,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: () => unawaited(_tutup()),
              // Wajahnya hanya gambar; ketukan tidak diteruskan ke tombolnya.
              child: IgnorePointer(
                child: ExcludeSemantics(child: widget.wajah),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _butir(int i) {
    final butir = widget.butir[i];
    final kena = _kena == i;
    final latar = kena ? WarnaSeluler.ungu : WarnaSeluler.teks;
    return AnimatedBuilder(
      animation: _mekar[i],
      builder: (context, _) {
        final x = _mekar[i].value;
        final (dx, dy) = posisiBusur(i, x);
        final tengah = _pusat + Offset(dx, dy);
        final label = Opacity(
          opacity: opasitasLabelBusur(x),
          child: ExcludeSemantics(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: WarnaSeluler.teks,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 5,
                ),
                child: Text(
                  butir.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.3),
                  style: HurufSeluler.isi(
                    14,
                    berat: FontWeight.w700,
                    warna: WarnaSeluler.dasar,
                  ),
                ),
              ),
            ),
          ),
        );
        // Butir teratas berlabel di atas; yang lain di kirinya.
        final atas = i == widget.butir.length - 1;
        return LayoutBuilder(
          builder: (context, batas) => Stack(
            clipBehavior: Clip.none,
            children: [
              if (atas)
                Positioned(
                  right: batas.maxWidth - tengah.dx - _sisiButir / 2,
                  bottom:
                      batas.maxHeight -
                      tengah.dy +
                      _sisiButir / 2 +
                      _celahLabel,
                  child: label,
                )
              else
                Positioned(
                  left: 0,
                  width: (tengah.dx - _sisiButir / 2 - _celahLabel).clamp(
                    0,
                    batas.maxWidth,
                  ),
                  top: tengah.dy - 24,
                  height: 48,
                  child: Align(alignment: Alignment.centerRight, child: label),
                ),
              Positioned(
                left: tengah.dx - _sisiButir / 2,
                top: tengah.dy - _sisiButir / 2,
                child: Transform.scale(
                  scale: skalaButirBusur(x),
                  child: Opacity(
                    opacity: opasitasButirBusur(x),
                    child: Semantics(
                      container: true,
                      button: true,
                      label: butir.label,
                      onTap: () => _pilih(i),
                      child: Material(
                        color: latar,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          excludeFromSemantics: true,
                          onTap: () => _pilih(i),
                          child: SizedBox.square(
                            dimension: _sisiButir,
                            child: Center(
                              child: IkonSeluler(
                                butir.ikon,
                                warna: WarnaSeluler.dasar,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
