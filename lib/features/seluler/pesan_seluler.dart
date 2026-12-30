/// Pesan bawah app HP (LB6), pengganti bilah kabar bawaan: pil di atas dock, tampil 5
/// detik, lalu hilang dari pohon widget. Pesan baru menggantikan yang lama.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/gerak_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gerak_getar.dart';

/// Kunci pil pesan.
const Key kunciPesanBawah = Key('pesan-bawah');

/// Lama pesan tampil.
const Duration lamaPesanBawah = Duration(seconds: 5);

/// Pesan yang sedang tampil per overlay.
final Expando<OverlayEntry> _kini = Expando<OverlayEntry>();

/// Pengirim pesan bawah. Diambil sebelum `await`.
class PesanSeluler {
  const PesanSeluler._(this._overlay, this._penuh);

  /// Pesan untuk app tempat [context] berada.
  factory PesanSeluler.dari(BuildContext context) => PesanSeluler._(
    Overlay.of(context, rootOverlay: true),
    ProviderScope.containerOf(context).read(sakelarGerakPenuhProvider) &&
        !MediaQuery.disableAnimationsOf(context), // GD6
  );

  final OverlayState _overlay;
  final bool _penuh;

  /// Menampilkan [teks]; [aksi] dengan [onAksi] untuk "Urungkan".
  void tampilkan(String teks, {String? aksi, VoidCallback? onAksi}) {
    if (!_overlay.mounted) return;
    _buang(_kini[_overlay]);
    late final OverlayEntry entri;
    entri = OverlayEntry(
      builder: (_) => _Pil(
        key: ObjectKey(entri),
        teks: teks,
        aksi: aksi,
        onAksi: onAksi,
        penuh: _penuh,
        onSelesai: () {
          if (identical(_kini[_overlay], entri)) _buang(entri);
        },
      ),
    );
    _kini[_overlay] = entri;
    _overlay.insert(entri);
  }

  void _buang(OverlayEntry? entri) {
    if (entri == null) return;
    _kini[_overlay] = null;
    entri
      ..remove()
      ..dispose();
  }
}

class _Pil extends StatefulWidget {
  const _Pil({
    required this.teks,
    required this.aksi,
    required this.onAksi,
    required this.penuh,
    required this.onSelesai,
    super.key,
  });

  final String teks;
  final String? aksi;
  final VoidCallback? onAksi;
  final bool penuh;
  final VoidCallback onSelesai;

  @override
  State<_Pil> createState() => _PilState();
}

class _PilState extends State<_Pil> with SingleTickerProviderStateMixin {
  /// 1 tampil, 0 di bawah layar.
  late final AnimationController _anim = AnimationController.unbounded(
    vsync: this,
    value: widget.penuh ? 0 : 1,
  );
  Timer? _waktu;

  @override
  void initState() {
    super.initState();
    if (widget.penuh) _ke(1);
    _waktu = Timer(lamaPesanBawah, _pergi);
  }

  TickerFuture _ke(double akhir) => _anim.animateWith(
    PegasSeluler.lembar.createSimulation(start: _anim.value, end: akhir),
  );

  Future<void> _pergi() async {
    _waktu?.cancel();
    if (widget.penuh) await _ke(0).orCancel.catchError((Object _) {});
    if (mounted) widget.onSelesai();
  }

  @override
  void dispose() {
    _waktu?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Di atas dock, atau di atas papan ketik bila terbuka.
    final bawah = media.viewInsets.bottom > 0
        ? media.viewInsets.bottom + 16
        : media.viewPadding.bottom +
              BentukSeluler.bawahDock +
              BentukSeluler.tinggiDock +
              8;
    final gaya = HurufSeluler.isi(
      15,
      berat: FontWeight.w700,
      warna: WarnaSeluler.dasar,
    );
    return Positioned(
      left: 16 + media.viewPadding.left,
      right: 16 + media.viewPadding.right,
      bottom: bawah,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, child) => Opacity(
          opacity: _anim.value.clamp(0, 1),
          child: Transform.translate(
            offset: Offset(0, (1 - _anim.value) * 80),
            child: child,
          ),
        ),
        child: Material(
          key: kunciPesanBawah,
          color: WarnaSeluler.teks,
          borderRadius: BorderRadius.circular(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      container: true,
                      liveRegion: true,
                      child: Text(widget.teks, style: gaya),
                    ),
                  ),
                  if (widget.aksi != null)
                    TextButton(
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: WarnaSeluler.dasar,
                      ),
                      onPressed: () {
                        widget.onAksi?.call();
                        widget.onSelesai();
                      },
                      child: Text(
                        widget.aksi!,
                        style: gaya.copyWith(
                          decoration: TextDecoration.underline,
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
