/// Satu kotak Peta panas: kode dan persen di atas warna skala. Tanpa data:
/// kotak garis putus-putus berisi "-". Arah selalu ikut ditulis lewat ikon dan
/// tanda +/− (aturan f); Watchlist saya diberi bingkai lavender 2,5 px.
library;

import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/seluler/peta_panas.dart';
import 'bentuk_seluler.dart';
import 'huruf_seluler.dart';
import 'penanda_arah.dart';
import 'warna_peta_panas.dart';
import 'tahan_intip.dart';
import 'warna_seluler.dart';

/// Tebal bingkai Watchlist saya.
const double tebalBingkaiSaya = 2.5;

/// Kotak untuk satu saham.
class KotakPetaPanas extends StatelessWidget {
  /// Membuat kotak. [onTekan] membuka Detail; [onTekanLama] membuka Intip
  /// (UX4a).
  const KotakPetaPanas(
    this.kotak, {
    this.onTekan,
    this.onTekanLama,
    this.tinggi = BentukSeluler.sentuhMinimum + 16,
    super.key,
  });

  /// Isi.
  final KotakPeta kotak;

  /// Ketuk.
  final VoidCallback? onTekan;

  /// Tekan lama.
  final ValueChanged<Offset?>? onTekanLama;

  /// Tinggi kotak.
  final double tinggi;

  @override
  Widget build(BuildContext context) {
    // MU6: harga janggal digambar netral, tanpa persen.
    final warna = kotak.janggal
        ? TingkatPetaPanas.datar.warna
        : warnaPetaPanas(kotak.persen);
    final arah = ArahHarga.dari(kotak.persen);
    final persen = formatPersen(kotak.persen, 2);
    final tinta = warna?.teks ?? WarnaSeluler.teks3;
    final kata = kotak.janggal
        ? 'harga janggal, menunggu penutupan'
        : arah == null
        ? 'tidak ada data'
        : '${arah.kata} $persen'
              '${kotak.belumTerambil ? ', belum terambil' : ''}'
              '${kotak.watchlistSaya ? ', Watchlist saya' : ''}';
    final skala = MediaQuery.textScalerOf(context);
    final isi = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            kotak.kode,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: HurufSeluler.isi(14, berat: FontWeight.w800, warna: tinta),
          ),
          const SizedBox(height: 2),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // MP4.
              if (kotak.belumTerambil) ...[
                Text('◐', style: HurufSeluler.isi(10, warna: tinta)),
                const SizedBox(width: 2),
              ],
              if (arah != null) ...[
                PenandaArah(arah, ukuran: skala.scale(12), warna: tinta),
                const SizedBox(width: 2),
              ],
              Flexible(
                child: Text(
                  kotak.janggal
                      ? 'janggal'
                      : arah == null
                      ? teksKosong
                      : persen,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: HurufSeluler.isi(
                    11.5,
                    berat: FontWeight.w700,
                    warna: tinta,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return Semantics(
      container: true,
      button: onTekan != null,
      label: '${kotak.kode}, $kata',
      excludeSemantics: true,
      onTap: onTekan,
      onLongPress: onTekanLama == null ? null : () => onTekanLama!(null),
      child: SizedBox(
        height: tinggi,
        child: Material(
          color: warna?.latar ?? Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: kotak.watchlistSaya
                ? const BorderSide(
                    color: WarnaSeluler.lavender,
                    width: tebalBingkaiSaya,
                  )
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: TahanIntip(
            onTahan: onTekanLama,
            child: InkWell(
              onTap: onTekan,
              child: warna == null
                  ? CustomPaint(
                      foregroundPainter: const _GarisPutus(),
                      child: Center(child: isi),
                    )
                  : Opacity(
                      opacity: kotak.belumTerambil ? 0.6 : 1,
                      child: Center(child: isi),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GarisPutus extends CustomPainter {
  const _GarisPutus();

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = WarnaSeluler.teks3
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final jalur = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(10),
        ),
      );
    for (final PathMetric m in jalur.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 9) {
        canvas.drawPath(m.extractPath(d, (d + 5).clamp(0, m.length)), cat);
      }
    }
  }

  @override
  bool shouldRepaint(_GarisPutus old) => false;
}
