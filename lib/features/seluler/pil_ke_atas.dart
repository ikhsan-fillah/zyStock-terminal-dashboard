/// Pil "Kembali ke atas" (DK7, artboard 10): muncul saat pengguna menggulir
/// naik dari posisi lebih dari 900 px; hilang saat turun atau sampai puncak.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gulir_tab.dart' show lamaGulirKeAtas;

/// Kunci pil.
const Key kunciPilKeAtas = Key('pil-ke-atas');

/// Posisi gulir minimum supaya pil muncul.
const double batasPilKeAtas = 900;

/// Jarak bawaan pil dari tepi atas halaman.
const double _atasBawaan = 48;

/// Membungkus satu halaman bergulir dan menaruh pil di atasnya.
class PenjagaKeAtas extends StatefulWidget {
  /// Membuat penjaga.
  const PenjagaKeAtas({
    required this.child,
    this.atas,
    this.gerak = true,
    super.key,
  });

  /// Halaman yang bergulir tegak.
  final Widget child;

  /// Jarak pil dari atas, mis. di bawah bilah menempel Detail.
  final ValueListenable<double>? atas;

  /// Gerak penuh: ketuk pil menggulir beranimasi.
  final bool gerak;

  @override
  State<PenjagaKeAtas> createState() => _PenjagaState();
}

class _PenjagaState extends State<PenjagaKeAtas> {
  final _tampil = ValueNotifier<bool>(false);
  ScrollPosition? _posisi;

  bool _dengar(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final konteks = n.context;
    if (n is! ScrollUpdateNotification || konteks == null) return false;
    final posisi = konteks.findAncestorStateOfType<ScrollableState>()?.position;
    if (posisi == null) return false;
    _posisi = posisi;
    if (posisi.pixels <= posisi.minScrollExtent) {
      _tampil.value = false;
    } else if (posisi.userScrollDirection == ScrollDirection.reverse) {
      _tampil.value = false;
    } else if (posisi.userScrollDirection == ScrollDirection.forward &&
        posisi.pixels > batasPilKeAtas) {
      // Gulir oleh kode (chip lompat) berarah idle, jadi tidak memunculkan.
      _tampil.value = true;
    }
    return false;
  }

  void _keAtas() {
    final p = _posisi;
    if (p == null || !p.hasPixels) return;
    _tampil.value = false;
    if (widget.gerak && !MediaQuery.disableAnimationsOf(context)) {
      p.animateTo(
        p.minScrollExtent,
        duration: lamaGulirKeAtas,
        curve: Curves.easeOutCubic,
      );
    } else {
      p.jumpTo(p.minScrollExtent);
    }
  }

  @override
  void dispose() {
    _tampil.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pil = Center(
      child: ValueListenableBuilder<bool>(
        valueListenable: _tampil,
        builder: (_, tampil, _) =>
            tampil ? _Pil(onTekan: _keAtas) : const SizedBox.shrink(),
      ),
    );
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _dengar,
          child: widget.child,
        ),
        if (widget.atas case final atas?)
          ValueListenableBuilder<double>(
            valueListenable: atas,
            builder: (_, y, _) =>
                Positioned(top: y, left: 0, right: 0, child: pil),
          )
        else
          Positioned(top: _atasBawaan, left: 0, right: 0, child: pil),
      ],
    );
  }
}

class _Pil extends StatelessWidget {
  const _Pil({required this.onTekan});

  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: 'Kembali ke atas',
    excludeSemantics: true,
    onTap: onTekan,
    child: Material(
      key: kunciPilKeAtas,
      color: WarnaSeluler.lavender,
      shape: const StadiumBorder(),
      elevation: 8,
      shadowColor: WarnaSeluler.bayanganDock,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTekan,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const IkonSeluler(
                  JenisIkon.keAtas,
                  ukuran: 20,
                  tebal: 2.6,
                  warna: WarnaSeluler.dasar,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Kembali ke atas',
                    style: HurufSeluler.isi(
                      15,
                      berat: FontWeight.w800,
                      warna: WarnaSeluler.dasar,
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
