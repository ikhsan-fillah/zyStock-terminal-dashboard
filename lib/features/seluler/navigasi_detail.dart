/// Bagian layar Detail untuk berpindah (UX3): baris chip lompat bagian, titik
/// posisi Watchlist saya, dan bilah ringkas yang menempel di atas setelah
/// kepala saham keluar layar.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../core/format/format_angka.dart';
import '../../core/seluler/detail_navigasi.dart';
import '../../core/seluler/judul_menyusut.dart';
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

/// Kepala kecil Detail (JS3): kembali, harga, titik posisi, ganti saham, dan
/// baris chip yang menempel sesudah baris chip halaman lewat. Kode sahamnya
/// digambar `JudulMenyusut` di atas bilah ini.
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
    required this.lebarJudul,
    this.onKembali,
    this.opasitas = 1,
    this.tampilChip = true,
    this.kunciKepala,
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

  /// Ketuk tombol kembali; null = Detail tidak dibuka lewat kartu (KM5).
  final VoidCallback? onKembali;

  /// Lebar judul kecil, untuk disisihkan di kepala.
  final double lebarJudul;

  /// Opasitas kepala kecil (JS1).
  final double opasitas;

  /// Baris chip sudah menempel.
  final bool tampilChip;

  /// Kunci kepala kecil, untuk mengukur tingginya.
  final Key? kunciKepala;

  /// Aksi pengganti geser untuk pembaca layar.
  final void Function({required bool berikut})? onGeser;

  /// Harga dan titik posisi sebaris dengan judul bila muat; bila tidak
  /// (layar sempit, teks besar), turun ke baris kedua.
  Widget _isiKepala(BuildContext context, double lebar) {
    final r = ringkasan;
    final p = posisi;
    final skala = MediaQuery.textScalerOf(context);
    double ukur(String teks, TextStyle gaya) {
      final pelukis = TextPainter(
        text: TextSpan(text: teks, style: gaya),
        textScaler: skala,
        textDirection: Directionality.of(context),
      )..layout();
      final hasil = pelukis.width;
      pelukis.dispose();
      return hasil;
    }

    final harga = formatHargaKode(kode, r?.tutup);
    final gayaHarga = HurufSeluler.judul(17);
    final ruangJudul = judulAkhirX + lebarJudul + 8 - BentukSeluler.tepi - 44;
    final ruangTitik = p == null
        ? 0.0
        : ukur('${p.urutan}/${p.total}', HurufSeluler.isi(13)) + 36;
    final perlu = math.max(
      ukur(harga, gayaHarga),
      ukur(formatPersen(r?.persen, 2), HurufSeluler.isi(14)) +
          skala.scale(14) * 1.2 +
          10,
    );
    final sebaris = lebar - 44 - ruangJudul - ruangTitik - 52 >= perlu;

    // Tanpa tombol, tempatnya tetap: posisi judul tidak berubah (JS1).
    final keluar = onKembali;
    final kembali = keluar == null
        ? const SizedBox(width: 44, height: 44)
        : TombolBulat(
            ikon: JenisIkon.kembali,
            label: 'Kembali',
            onTekan: keluar,
          );
    final cari = TombolBulat(
      ikon: JenisIkon.cari,
      label: 'Ganti saham',
      onTekan: onCari,
    );
    final titik = p == null ? null : TitikPosisi(p, onGeser: onGeser);
    Widget angka(Alignment rata) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: rata,
      child: Column(
        crossAxisAlignment: rata == Alignment.centerRight
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Text(harga, style: gayaHarga),
          TeksPerubahan(persen: r?.persen, ukuran: 14),
        ],
      ),
    );

    if (sebaris) {
      return Row(
        children: [
          kembali,
          // Ruang untuk judul kecil.
          SizedBox(width: ruangJudul),
          Expanded(child: angka(Alignment.centerRight)),
          if (titik != null) ...[const SizedBox(width: 8), titik],
          const SizedBox(width: 8),
          cari,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [kembali, const Spacer(), cari]),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(child: angka(Alignment.centerLeft)),
            if (titik != null) ...[const SizedBox(width: 8), titik],
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Opacity(
          key: kunciKepala,
          opacity: opasitas,
          child: Material(
            color: WarnaSeluler.dasar,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                BentukSeluler.tepi,
                14,
                BentukSeluler.tepi,
                10,
              ),
              child: LayoutBuilder(
                builder: (context, c) => _isiKepala(context, c.maxWidth),
              ),
            ),
          ),
        ),
        if (bagian.isNotEmpty)
          // Ukurannya tetap dihitung walau belum tampil, supaya tujuan lompat
          // chip sama sebelum dan sesudah menempel.
          Visibility(
            visible: tampilChip,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: Material(
              color: WarnaSeluler.dasar,
              elevation: 4,
              shadowColor: WarnaSeluler.bayanganDock,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  BentukSeluler.tepi,
                  0,
                  BentukSeluler.tepi,
                  8,
                ),
                child: BarisChipLompat(
                  bagian: bagian,
                  aktif: aktif,
                  onPilih: onPilih,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
