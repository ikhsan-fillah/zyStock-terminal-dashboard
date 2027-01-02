/// Info data hilang pada Broker summary (N5). Tanpa Flutter.
///
/// Sumber: `v_broker_coverage` (per tanggal: ada atau tidak, kualitas) dan
/// `v_broker_streak`. Aturan streak USULAN: "perlu cek" tetap dihitung,
/// "janggal" memutus.
library;

import '../format/format_angka.dart' show teksKosong;
import '../format/format_tanggal.dart';

/// Satu hari pada strip cakupan.
typedef HariCakupan = ({DateTime tanggal, bool ada, String? kualitas});

/// Ringkasan streak. Null = tidak ada data (ditulis "-").
typedef InfoStreak = ({
  DateTime? bolongTerakhir,
  int? hariBerturut,
  int? jumlahPerluCek,
});

/// Keadaan satu sel strip.
enum KeadaanSel {
  /// Ada dan baik.
  ada('ada'),

  /// Ada tetapi perlu dicek (bar kosong bergaris).
  perluCek('perlu cek'),

  /// Janggal: tidak dihitung (✕).
  janggal('janggal'),

  /// Tidak ada data (○).
  bolong('bolong');

  const KeadaanSel(this.kata);

  /// Kata untuk pembaca layar.
  final String kata;
}

/// Keadaan sel dari satu hari.
KeadaanSel keadaanSel(HariCakupan h) {
  if (!h.ada) return KeadaanSel.bolong;
  return switch (h.kualitas) {
    'janggal' => KeadaanSel.janggal,
    'perlu_cek' => KeadaanSel.perluCek,
    _ => KeadaanSel.ada,
  };
}

/// Mengurutkan [hari] naik dan memotong ke [n] terbaru.
List<HariCakupan> stripTerbaru(List<HariCakupan> hari, {int n = 20}) {
  final urut = [...hari]..sort((a, b) => a.tanggal.compareTo(b.tanggal));
  return urut.length > n ? urut.sublist(urut.length - n) : urut;
}

/// Teks singkat, mis. "Bolong: 4 Nov · 1 perlu cek · berturut-turut 9 hari".
///
/// - Bolong: tanggal bolong terakhir dari [streak], atau dari [hari] bila
///   streak tidak ada; "tidak ada" bila tak ada hari bolong pada strip.
/// - "n perlu cek" hanya bila n lebih dari 0 (dari streak, atau dihitung dari
///   [hari]).
/// - "berturut-turut n hari" hanya bila streak memuatnya.
/// Strip kosong (tidak ada baris sama sekali): "-".
String teksInfoDataHilang(List<HariCakupan> hari, InfoStreak? streak) {
  if (hari.isEmpty && streak == null) return teksKosong;
  final bolongDariStrip = [
    for (final h in hari)
      if (keadaanSel(h) == KeadaanSel.bolong) h.tanggal,
  ]..sort();
  final bolong =
      streak?.bolongTerakhir ??
      (bolongDariStrip.isEmpty ? null : bolongDariStrip.last);
  final perluCek =
      streak?.jumlahPerluCek ??
      hari.where((h) => keadaanSel(h) == KeadaanSel.perluCek).length;
  final bagian = <String>[
    bolong == null
        ? 'Tidak ada hari bolong'
        : 'Bolong: ${bolong.day} ${namaBulanSingkat(bolong.month)}',
    if (perluCek > 0) '$perluCek perlu cek',
    if (streak?.hariBerturut != null)
      'berturut-turut ${streak!.hariBerturut} hari',
  ];
  return bagian.join(' · ');
}
