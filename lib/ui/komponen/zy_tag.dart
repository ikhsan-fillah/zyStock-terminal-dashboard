import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../tema/zy_colors.dart';
import '../tema/zy_text.dart';

/// Varian tag (Lampiran C.5 dan C.11).
enum ZyTagVarian {
  /// Data segar.
  segar('SEGAR'),

  /// Data sebagian.
  sebagian('SEBAGIAN'),

  /// Data basi.
  basi('BASI'),

  /// Data kosong.
  kosong('KOSONG'),

  /// Sumber dimatikan.
  dimatikan('DIMATIKAN'),

  /// Informasi netral.
  info('INFO'),

  /// Model ML aktif.
  ml('MODEL AKTIF'),

  /// Model kandidat (belum aktif).
  kandidat('KANDIDAT'),

  /// Gagal gate.
  gagal('GAGAL GATE'),

  /// Diisi manual.
  manual('MANUAL'),

  /// Fitur untuk fase berikutnya.
  faseBerikutnya('FASE BERIKUTNYA'),

  /// Berita yang belum dinilai (garis putus-putus).
  belumDinilai('? BELUM DINILAI');

  const ZyTagVarian(this.labelBawaan);

  /// Latar tag varian ini (dipakai tag bar saham yang berukuran lain).
  Color get latar => _gaya.latar;

  /// Warna teks tag varian ini.
  Color get warnaTeks => _gaya.teks;

  /// Teks bawaan tag.
  final String labelBawaan;

  ({Color latar, Color teks, Color? garis, bool putus}) get _gaya =>
      switch (this) {
        ZyTagVarian.segar => (
            latar: ZyColors.tagSegarBg,
            teks: ZyColors.tagSegarFg,
            garis: null,
            putus: false
          ),
        ZyTagVarian.sebagian => (
            latar: ZyColors.tagSebagianBg,
            teks: ZyColors.tagSebagianFg,
            garis: null,
            putus: false
          ),
        ZyTagVarian.basi || ZyTagVarian.gagal => (
            latar: ZyColors.tagNegBg,
            teks: ZyColors.tagNegFg,
            garis: null,
            putus: false
          ),
        ZyTagVarian.kosong || ZyTagVarian.info => (
            latar: ZyColors.tagInfoBg,
            teks: ZyColors.tagInfoFg,
            garis: null,
            putus: false
          ),
        ZyTagVarian.dimatikan => (
            latar: ZyColors.tagInfoBg,
            teks: ZyColors.mute,
            garis: ZyColors.lineControl,
            putus: false
          ),
        ZyTagVarian.manual || ZyTagVarian.faseBerikutnya => (
            latar: ZyColors.tagInfoBg,
            teks: ZyColors.tagInfoFg,
            garis: ZyColors.lineControl,
            putus: false
          ),
        ZyTagVarian.ml => (
            latar: ZyColors.tagMlBg,
            teks: ZyColors.tagMlFg,
            garis: null,
            putus: false
          ),
        ZyTagVarian.kandidat => (
            latar: ZyColors.tagTeknikalBg,
            teks: ZyColors.tagTeknikalFg,
            garis: null,
            putus: false
          ),
        ZyTagVarian.belumDinilai => (
            latar: Colors.transparent,
            teks: ZyColors.dim,
            garis: ZyColors.lineControl,
            putus: true
          ),
      };
}

/// Tag 16 px. Maknanya selalu ada di teks, bukan hanya warna (aturan f).
class ZyTag extends StatelessWidget {
  /// Membuat tag. [label] menimpa teks bawaan varian; [ikon] adalah glif
  /// bentuk opsional di depan teks.
  const ZyTag(this.varian, {this.label, this.ikon, super.key});

  /// Varian tampilan.
  final ZyTagVarian varian;

  /// Teks tag; bawaan [ZyTagVarian.labelBawaan].
  final String? label;

  /// Glif bentuk opsional (mis. ●).
  final String? ikon;

  /// Tinggi tag.
  static const double tinggi = 16;

  /// Sudut tag (kanvas desain desktop).
  static const double sudut = 2;

  @override
  Widget build(BuildContext context) {
    final gaya = varian._gaya;
    final teks = [?ikon, label ?? varian.labelBawaan].join(' ');
    final isi = Container(
      height: tinggi,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: gaya.latar,
        borderRadius: BorderRadius.circular(sudut),
        border: gaya.garis != null && !gaya.putus
            ? Border.all(color: gaya.garis!)
            : null,
      ),
      // Row (bukan alignment) agar lebar mengikuti isi, tidak melebar.
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            teks,
            maxLines: 1,
            softWrap: false,
            style: ZyText.tag.copyWith(color: gaya.teks),
          ),
        ],
      ),
    );
    final bungkus = gaya.putus
        ? CustomPaint(
            foregroundPainter: _GarisPutus(gaya.garis!),
            child: isi,
          )
        : isi;
    return Semantics(label: teks, excludeSemantics: true, child: bungkus);
  }
}

class _GarisPutus extends CustomPainter {
  const _GarisPutus(this.warna);

  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final jalur = Path()
      ..addRRect(RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(0.5),
        const Radius.circular(ZyTag.sudut),
      ));
    for (final PathMetric m in jalur.computeMetrics()) {
      for (double d = 0; d < m.length; d += 5) {
        canvas.drawPath(m.extractPath(d, (d + 3).clamp(0, m.length)), cat);
      }
    }
  }

  @override
  bool shouldRepaint(_GarisPutus lama) => lama.warna != warna;
}
