import 'package:flutter/material.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/swing/istilah_swing.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';

/// Level harga untuk ditampilkan: bilangan bulat (tick IDX) tanpa desimal,
/// selain itu 2 desimal. Null menjadi "-".
String teksLevel(double? nilai) {
  if (!adaNilai(nilai)) return teksKosong;
  return nilai == nilai!.roundToDouble()
      ? formatInt(nilai)
      : formatDesimal(nilai, 2);
}

/// Teks bias pendek untuk tabel riwayat.
String teksBiasPendek(BiasSwing? bias) => switch (bias) {
  BiasSwing.naik => '▲ NAIK',
  BiasSwing.menungguKonfirmasi => '◆ MENUNGGU',
  null => teksKosong,
};

/// Tanggal tanpa tahun, mis. "14 Nov" (daftar saham dan riwayat).
String tanggalPendek(DateTime tanggal) =>
    '${tanggal.day} ${namaBulanSingkat(tanggal.month)}';

/// Bias untuk tabel riwayat gaya kanvas: "▲ naik" atau "◆ menunggu".
String teksBiasRiwayat(BiasSwing? bias) => switch (bias) {
  BiasSwing.naik => '▲ naik',
  BiasSwing.menungguKonfirmasi => '◆ menunggu',
  null => teksKosong,
};

/// Hasil untuk tabel riwayat gaya kanvas: "berjalan", "✓ TP1 tercapai",
/// "✓ TP2 tercapai", "✗ Cut loss", "◆ Sideways". Simbol bentuk menyertai
/// warna.
String teksHasilRiwayat(HasilSwing? hasil) =>
    switch (hasil ?? HasilSwing.berjalan) {
      HasilSwing.berjalan => 'berjalan',
      HasilSwing.tp1 => '✓ TP1 tercapai',
      HasilSwing.tp2 => '✓ TP2 tercapai',
      HasilSwing.cutLoss => '✗ Cut loss',
      HasilSwing.sideways => '◆ Sideways',
    };

/// Nama hasil di legenda donat (huruf biasa, seperti kanvas).
String namaHasilLegenda(HasilSwing hasil) => switch (hasil) {
  HasilSwing.berjalan => 'Berjalan',
  HasilSwing.tp1 => 'TP1 tercapai',
  HasilSwing.tp2 => 'TP2 tercapai',
  HasilSwing.cutLoss => 'Cut loss',
  HasilSwing.sideways => 'Sideways',
};

/// Teks hasil pendek untuk tabel riwayat, dengan simbol bentuk.
String teksHasilPendek(HasilSwing? hasil) {
  final h = hasil ?? HasilSwing.berjalan;
  final kata = switch (h) {
    HasilSwing.berjalan => 'BERJALAN',
    HasilSwing.tp1 => 'TP1',
    HasilSwing.tp2 => 'TP2',
    HasilSwing.cutLoss => 'CUT LOSS',
    HasilSwing.sideways => 'SIDEWAYS',
  };
  return '${h.simbol} $kata';
}

/// Warna hasil (donat dan riwayat): berjalan abu, TP1 hijau, TP2 hijau muda,
/// cut loss merah, sideways abu terang (Lampiran C.10). Warna selalu disertai
/// simbol dan teks.
Color warnaHasil(HasilSwing? hasil) => switch (hasil ?? HasilSwing.berjalan) {
  HasilSwing.berjalan => ZyColors.dim,
  HasilSwing.tp1 => ZyColors.up,
  HasilSwing.tp2 => ZyColors.tp2,
  HasilSwing.cutLoss => ZyColors.down,
  HasilSwing.sideways => ZyColors.textBright,
};

/// Varian tag untuk [hasil].
ZyTagVarian varianHasil(HasilSwing? hasil) =>
    switch (hasil ?? HasilSwing.berjalan) {
      HasilSwing.berjalan => ZyTagVarian.info,
      HasilSwing.tp1 || HasilSwing.tp2 => ZyTagVarian.segar,
      HasilSwing.cutLoss => ZyTagVarian.basi,
      HasilSwing.sideways => ZyTagVarian.kosong,
    };

/// Tag hasil analisa: simbol bentuk dan teks, bukan hanya warna.
class TagHasilSwing extends StatelessWidget {
  /// Membuat tag untuk [hasil] (null dianggap berjalan).
  const TagHasilSwing(this.hasil, {super.key});

  /// Hasil analisa.
  final HasilSwing? hasil;

  @override
  Widget build(BuildContext context) {
    final h = hasil ?? HasilSwing.berjalan;
    return ZyTag(varianHasil(h), label: h.label, ikon: h.simbol);
  }
}

/// Tag bias analisa: simbol ▲ atau ◆ dan teks.
class TagBiasSwing extends StatelessWidget {
  /// Membuat tag untuk [bias].
  const TagBiasSwing(this.bias, {super.key});

  /// Bias analisa.
  final BiasSwing bias;

  @override
  Widget build(BuildContext context) => ZyTag(
    bias == BiasSwing.naik ? ZyTagVarian.segar : ZyTagVarian.sebagian,
    label: bias.label,
    ikon: bias.simbol,
  );
}

/// Tag amber DISESUAIKAN: level berbeda dari saran Claude.
class TagDisesuaikan extends StatelessWidget {
  /// Membuat tag.
  const TagDisesuaikan({super.key});

  @override
  Widget build(BuildContext context) =>
      const ZyTag(ZyTagVarian.sebagian, label: 'DISESUAIKAN', ikon: '✎');
}
