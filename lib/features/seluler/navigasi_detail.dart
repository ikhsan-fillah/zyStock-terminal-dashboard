/// Bagian layar Detail untuk berpindah (UX3): baris chip lompat bagian, titik
/// posisi Watchlist saya, dan bilah ringkas yang menempel di atas setelah
/// kepala saham keluar layar.
library;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/detail_navigasi.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_ihsg_seluler.dart' show RingkasanIhsg;

/// Baris chip yang digeser ke samping. Chip [aktif] mengikuti bagian yang
/// terlihat; ketuk menggulir ke bagian itu.
class BarisChipLompat extends StatelessWidget {
  /// Membuat baris.
  const BarisChipLompat({
    required this.bagian,
    required this.aktif,
    required this.onPilih,
    this.latar = WarnaSeluler.permukaan,
    super.key,
  });

  /// Chip yang ada.
  final List<BagianLompat> bagian;

  /// Chip yang menyala.
  final BagianLompat aktif;

  /// Aksi ketuk.
  final ValueChanged<BagianLompat> onPilih;

  /// Warna chip yang tidak menyala.
  final Color latar;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final (i, b) in bagian.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          ChipPil(
            label: b.label,
            semantik: 'Lompat ke ${b.label}',
            terpilih: b == aktif,
            latar: latar,
            onTekan: () => onPilih(b),
          ),
        ],
      ],
    ),
  );
}

/// Titik posisi "i/N" di kanan nama saham Watchlist saya. Pembaca layar
/// mendapat dua aksi pengganti geser.
class TitikPosisi extends StatelessWidget {
  /// Membuat titik.
  const TitikPosisi(this.posisi, {this.onGeser, super.key});

  /// Posisi saham.
  final PosisiWatchlist posisi;

  /// Pindah saham: true = berikut, false = sebelumnya. Null: tanpa aksi.
  final void Function({required bool berikut})? onGeser;

  @override
  Widget build(BuildContext context) {
    final g = onGeser;
    return Semantics(
      container: true,
      label: 'Saham ${posisi.urutan} dari ${posisi.total} di Watchlist saya',
      excludeSemantics: true,
      customSemanticsActions: {
        if (g != null && posisi.urutan < posisi.total)
          const CustomSemanticsAction(label: 'Saham berikutnya'): () =>
              g(berikut: true),
        if (g != null && posisi.urutan > 1)
          const CustomSemanticsAction(label: 'Saham sebelumnya'): () =>
              g(berikut: false),
      },
      child: TagSeluler('${posisi.urutan}/${posisi.total}'),
    );
  }
}

/// Bilah ringkas yang menempel di atas layar Detail: kode, harga, perubahan,
/// titik posisi, tombol cari, dan baris chip.
class BilahDetailMenempel extends StatelessWidget {
  /// Membuat bilah.
  const BilahDetailMenempel({
    required this.kode,
    required this.ringkasan,
    required this.posisi,
    required this.bagian,
    required this.aktif,
    required this.onPilih,
    required this.onCari,
    this.onGeser,
    super.key,
  });

  /// Kode saham atau IHSG.
  final String kode;

  /// Angka hari terakhir; null = belum ada ("-").
  final RingkasanIhsg? ringkasan;

  /// Posisi di Watchlist saya, atau null.
  final PosisiWatchlist? posisi;

  /// Chip yang ada.
  final List<BagianLompat> bagian;

  /// Chip yang menyala.
  final BagianLompat aktif;

  /// Ketuk chip.
  final ValueChanged<BagianLompat> onPilih;

  /// Ketuk tombol cari.
  final VoidCallback onCari;

  /// Aksi pengganti geser untuk pembaca layar.
  final void Function({required bool berikut})? onGeser;

  @override
  Widget build(BuildContext context) {
    final r = ringkasan;
    final p = posisi;
    return Material(
      color: WarnaSeluler.dasar,
      elevation: 4,
      shadowColor: WarnaSeluler.bayanganDock,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          BentukSeluler.tepi,
          4,
          BentukSeluler.tepi,
          8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  // Wrap, bukan Row: pada teks 200% harga dan perubahan turun
                  // ke baris berikutnya, tidak terpotong.
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          labelKode(kode),
                          style: HurufSeluler.judul(22),
                        ),
                      ),
                      Text(
                        formatHargaKode(kode, r?.tutup),
                        style: HurufSeluler.judul(18),
                      ),
                      TeksPerubahan(persen: r?.persen, ukuran: 14),
                      if (p != null) TitikPosisi(p, onGeser: onGeser),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TombolBulat(
                  ikon: JenisIkon.cari,
                  label: 'Ganti saham',
                  onTekan: onCari,
                ),
              ],
            ),
            if (bagian.isNotEmpty) ...[
              const SizedBox(height: 4),
              BarisChipLompat(bagian: bagian, aktif: aktif, onPilih: onPilih),
            ],
          ],
        ),
      ),
    );
  }
}
