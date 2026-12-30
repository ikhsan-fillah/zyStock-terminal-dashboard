/// Tombol "Tanya" bulat di kanan dock dan keping "Tanya" di kartu chart
/// (DK2, DK3, DK4). Hanya tampil bila fitur chat tersedia (CP3).
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/chat/teks_tampilan_chat.dart' show kodeChatUmum;
import '../../core/chat_hp/tampilan_chat_hp.dart';
import '../../core/idx/kode_saham.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_chat_hp.dart';
import 'dock_seluler.dart' show sisiTombolDock;
import 'gerak_getar.dart';
import 'gulir_tab.dart' show tabAnalisa;
import 'lembar_cari.dart';
import 'menu_busur_hp.dart';
import 'rute_seluler.dart';

/// Membuka layar chat tentang [kode].
Future<void> bukaChatHp(BuildContext context, String kode) =>
    context.push<void>(
      Uri(path: rutChatSeluler, queryParameters: {'kode': kode}).toString(),
    );

/// Tombol Tanya yang tersambung ke keadaan chat. Membuka chat yang sedang
/// dijawab atau yang jawabannya belum dibuka (U); selain itu menurut tab yang
/// sedang dibuka (CP21).
class TombolTanyaDock extends ConsumerWidget {
  /// Membuat tombol untuk dock kerangka [shell].
  const TombolTanyaDock({required this.shell, super.key});

  /// Kerangka tab.
  final StatefulNavigationShell shell;

  String _kode(WidgetRef ref) {
    final chat = ref.read(chatHpHpProvider);
    for (final c in chat.daftar) {
      if (c.pesan.any((p) => p.status.aktif)) return c.kode;
    }
    if (keadaanTombolTanya(chat.daftar, chat.dibaca) ==
        KeadaanTombolTanya.siap) {
      return jawabanTerbaruHp(chat.daftar)!.chat.kode;
    }
    if (shell.currentIndex == 0) return kodeIhsgYahoo;
    if (shell.currentIndex != tabAnalisa) {
      return ref.read(sahamTerpilihProvider);
    }
    final uri = shell.shellRouteContext.routerState.uri;
    return (uri.path == rutAnalisaSeluler
            ? uri.queryParameters['kode']
            : null) ??
        kodeChatUmum;
  }

  void _tanya(BuildContext context, WidgetRef ref) =>
      unawaited(bukaChatHp(context, _kode(ref)));

  /// BS3: lembar Cari; yang dipilih dibuka di Detail (USULAN).
  Future<void> _cari(BuildContext context) async {
    final router = GoRouter.of(context);
    final kode = await bukaLembarCari(context);
    if (kode != null) router.go(rutDetailSeluler);
  }

  /// BS3: bagian analisa saham terpilih. IHSG (atau belum memilih) tidak
  /// punya analisa per saham, jadi cari dulu.
  Future<void> _analisa(BuildContext context, WidgetRef ref) async {
    final router = GoRouter.of(context);
    if (isIndeks(ref.read(sahamTerpilihProvider))) {
      final kode = await bukaLembarCari(context);
      if (kode == null || isIndeks(kode)) return;
    }
    router.go('$rutDetailSeluler?analisa=1');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keadaan = ref.watch(
      chatHpHpProvider.select((s) => keadaanTombolTanya(s.daftar, s.dibaca)),
    );
    final gerak = ref.watch(sakelarGerakPenuhProvider);
    return MenuBusurHp(
      butir: [
        ButirBusurHp(
          'Cari saham',
          JenisIkon.cari,
          () => unawaited(_cari(context)),
        ),
        ButirBusurHp(
          'Minta analisa',
          JenisIkon.kilau,
          () => unawaited(_analisa(context, ref)),
        ),
        ButirBusurHp(
          'Tanya Claude',
          JenisIkon.obrolan,
          () => _tanya(context, ref),
        ),
      ],
      wajah: TombolTanyaHp(keadaan: keadaan, gerak: gerak, onTekan: () {}),
      builder: (_, buka) => TombolTanyaHp(
        keadaan: keadaan,
        gerak: gerak,
        onMenu: buka,
        onTekan: () {
          ref.read(getarProvider)(JenisGetar.pilih);
          _tanya(context, ref);
        },
      ),
    );
  }
}

/// DK3: satu putaran cincin "Proses".
const Duration putaranTombolTanya = Duration(milliseconds: 1600);

/// Tombol Tanya di dock.
class TombolTanyaHp extends StatefulWidget {
  /// Membuat tombol.
  const TombolTanyaHp({
    required this.keadaan,
    required this.onTekan,
    this.gerak = true,
    this.onMenu,
    super.key,
  });

  /// BS4: aksi pembaca layar "Buka menu pintas".
  final VoidCallback? onMenu;

  /// Tanya, Proses, atau Siap.
  final KeadaanTombolTanya keadaan;

  /// Membuka chat.
  final VoidCallback onTekan;

  /// Sakelar "Gerak penuh"; pengaturan sistem diperiksa di sini juga (GD6).
  final bool gerak;

  @override
  State<TombolTanyaHp> createState() => _TombolTanyaState();
}

class _TombolTanyaState extends State<TombolTanyaHp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _putar = AnimationController(
    vsync: this,
    duration: putaranTombolTanya,
  );

  void _atur() {
    final jalan =
        widget.keadaan == KeadaanTombolTanya.proses &&
        widget.gerak &&
        !MediaQuery.disableAnimationsOf(context);
    if (jalan) {
      if (!_putar.isAnimating) _putar.repeat();
    } else {
      _putar.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _atur();
  }

  @override
  void didUpdateWidget(TombolTanyaHp lama) {
    super.didUpdateWidget(lama);
    _atur();
  }

  @override
  void dispose() {
    _putar.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (teks, nama) = switch (widget.keadaan) {
      KeadaanTombolTanya.tanya => ('Tanya', 'Tanya Claude'),
      KeadaanTombolTanya.proses => ('Proses', 'Buka chat, menunggu jawaban'),
      KeadaanTombolTanya.siap => ('Siap', 'Buka chat, jawaban siap'),
    };
    return Semantics(
      container: true,
      button: true,
      label: nama,
      excludeSemantics: true,
      onTap: widget.onTekan,
      customSemanticsActions: widget.onMenu == null
          ? null
          : {
              const CustomSemanticsAction(label: 'Buka menu pintas'):
                  widget.onMenu!,
            },
      child: DecoratedBox(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: WarnaSeluler.bayanganKaca,
              blurRadius: 24,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: Material(
          color: WarnaSeluler.ungu,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTekan,
            child: SizedBox.square(
              dimension: sisiTombolDock,
              child: Stack(
                children: [
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IkonSeluler(
                          widget.keadaan == KeadaanTombolTanya.siap
                              ? JenisIkon.obrolanSiap
                              : JenisIkon.obrolan,
                          ukuran: 24,
                          tebal: 2.4,
                          warna: WarnaSeluler.dasar,
                        ),
                        const SizedBox(height: 3),
                        // DK5: teks sistem besar tidak membesarkan tombol.
                        SizedBox(
                          width: sisiTombolDock - 16,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              teks,
                              maxLines: 1,
                              textScaler: TextScaler.noScaling,
                              style: HurufSeluler.isi(
                                12,
                                berat: FontWeight.w800,
                                warna: WarnaSeluler.dasar,
                                tinggi: 1.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.keadaan == KeadaanTombolTanya.proses)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: RotationTransition(
                          turns: _putar,
                          child: const CustomPaint(painter: _Cincin()),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Cincin extends CustomPainter {
  const _Cincin();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawArc(
      Rect.fromCircle(center: size.center(Offset.zero), radius: 34),
      0,
      // 64,8 dari keliling 213,6 (artboard 36).
      2 * math.pi * 64.8 / (2 * math.pi * 34),
      false,
      Paint()
        ..color = WarnaSeluler.dasar
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_Cincin lama) => false;
}

/// Keping "Tanya" di kepala kartu chart: chat tentang saham itu.
class KepingTanyaChart extends StatelessWidget {
  /// Membuat keping.
  const KepingTanyaChart({required this.onTekan, super.key});

  /// Membuka chat.
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: 'Tanya Claude soal chart ini',
    excludeSemantics: true,
    onTap: onTekan,
    child: Material(
      color: WarnaSeluler.unguIsi,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTekan,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: BentukSeluler.sentuhMinimum,
            minWidth: BentukSeluler.sentuhMinimum,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const IkonSeluler(
                  JenisIkon.obrolan,
                  ukuran: 18,
                  tebal: 2.4,
                  warna: WarnaSeluler.unguTeks,
                ),
                const SizedBox(width: 6),
                Text(
                  'Tanya',
                  style: HurufSeluler.isi(
                    14,
                    berat: FontWeight.w700,
                    warna: WarnaSeluler.unguTeks,
                    tinggi: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
