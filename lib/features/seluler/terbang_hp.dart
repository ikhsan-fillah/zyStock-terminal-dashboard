/// G14 (TG1 sampai TG5): sesudah permintaan diterima, keping berkode saham
/// terbang dari tombol ke tab Analisa, lalu tab memantul.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:motor/motor.dart';

import '../../core/seluler/keping_terbang.dart';
import '../../ui/tema_seluler/gerak_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gerak_getar.dart';

/// Tombol tab Analisa di dock, sasaran keping.
final GlobalKey kunciTabAnalisa = GlobalKey(debugLabel: 'tab-analisa');

/// Kunci keping yang sedang terbang.
const Key kunciKeping = Key('keping-terbang');

/// Bertambah tiap keping tiba: dock memantulkan tab Analisa.
final pantulAnalisaProvider = NotifierProvider<PantulAnalisa, int>(
  PantulAnalisa.new,
);

/// Hitungan pantulan tab Analisa.
class PantulAnalisa extends Notifier<int> {
  @override
  int build() => 0;

  /// Memantul sekali.
  void pantul() => state++;
}

/// TG5: getar "sukses" satu kali per id permintaan, juga bila layar atau
/// daftarnya dibangun ulang.
class GetarSelesai {
  /// Membuat pencatat.
  GetarSelesai(this._getar);

  final void Function() _getar;
  final Set<String> _aktif = {};

  /// Menyerap satu pembacaan antrean: [aktif] yang sedang berjalan dan
  /// [selesai] yang sudah selesai. Yang selesai tanpa pernah terlihat
  /// berjalan tidak digetarkan.
  void serap({
    required Iterable<String> aktif,
    required Iterable<String> selesai,
  }) {
    _aktif.addAll(aktif);
    var baru = false;
    for (final id in selesai) {
      if (_aktif.remove(id)) baru = true;
    }
    if (baru) _getar();
  }
}

/// Hidup selama app terbuka.
final getarSelesaiProvider = Provider<GetarSelesai>(
  (ref) => GetarSelesai(() => ref.read(getarProvider)(JenisGetar.sukses)),
);

/// Kotak global widget berkunci [kunci]; null bila tidak sedang tampil.
Rect? kotakDari(GlobalKey kunci) {
  final o = kunci.currentContext?.findRenderObject();
  if (o is! RenderBox || !o.attached || !o.hasSize) return null;
  return o.localToGlobal(Offset.zero) & o.size;
}

/// Menerbangkan keping [kode] dari [dari] ke tab Analisa. Dengan gerak
/// dimatikan tidak ada yang terbang; keadaan akhir langsung tampil (TG4).
/// [onUsai] dipanggil tepat sekali: saat tiba, batal, atau tidak terbang.
void terbangkanKeping(
  BuildContext context,
  WidgetRef ref, {
  required Rect? dari,
  required String kode,
  VoidCallback? onUsai,
}) {
  final getar = ref.read(getarProvider);
  final ke = kotakDari(kunciTabAnalisa);
  final gerak =
      ref.read(sakelarGerakPenuhProvider) &&
      !MediaQuery.disableAnimationsOf(context); // GD6
  if (dari == null || ke == null || !gerak) {
    getar(JenisGetar.tangkap);
    onUsai?.call();
    return;
  }
  final pantul = ref.read(pantulAnalisaProvider.notifier);
  final rute = GoRouter.maybeOf(context)?.routerDelegate;
  late final OverlayEntry entri;
  var lepas = false;
  void buang() {
    if (lepas) return;
    lepas = true;
    entri
      ..remove()
      ..dispose();
    onUsai?.call();
  }

  entri = OverlayEntry(
    builder: (_) => _Keping(
      dari: dari,
      ke: ke,
      kode: kode,
      rute: rute,
      onTiba: () {
        buang();
        getar(JenisGetar.tangkap);
        pantul.pantul();
      },
      onBatal: buang,
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(entri);
}

class _Keping extends StatefulWidget {
  const _Keping({
    required this.dari,
    required this.ke,
    required this.kode,
    required this.rute,
    required this.onTiba,
    required this.onBatal,
  });

  final Rect dari;
  final Rect ke;
  final String kode;
  final Listenable? rute;
  final VoidCallback onTiba;
  final VoidCallback onBatal;

  @override
  State<_Keping> createState() => _KepingState();
}

class _KepingState extends State<_Keping>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final SingleMotionController _t = SingleMotionController(
    motion: PegasSeluler.terbang,
    vsync: this,
    initialValue: 0,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.rute?.addListener(_batal);
    unawaited(
      _t.animateTo(1).orCancel.then((_) {
        if (mounted) widget.onTiba();
      }, onError: (Object _) {}),
    );
  }

  /// TG4: pindah tab, putar layar, atau app ke latar di tengah jalan.
  void _batal() => scheduleMicrotask(widget.onBatal);

  @override
  void didChangeMetrics() => _batal();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _batal();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.rute?.removeListener(_batal);
    _t.dispose();
    super.dispose();
  }

  static KotakKeping _kotak(Rect r) =>
      (x: r.left, y: r.top, w: r.width, h: r.height);

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _t,
        builder: (context, _) {
          final k = kepingTerbang(
            _kotak(widget.dari),
            _kotak(widget.ke),
            _t.value,
          );
          return Stack(
            children: [
              Positioned(
                key: kunciKeping,
                left: k.x - k.lebar / 2,
                top: k.y - k.tinggi / 2,
                width: k.lebar,
                height: k.tinggi,
                child: Material(
                  color: WarnaSeluler.lavender,
                  shape: const StadiumBorder(),
                  child: Center(
                    child: k.teks
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              widget.kode,
                              style: HurufSeluler.isi(
                                16,
                                berat: FontWeight.w700,
                                warna: WarnaSeluler.dasar,
                              ),
                            ),
                          )
                        : null,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
