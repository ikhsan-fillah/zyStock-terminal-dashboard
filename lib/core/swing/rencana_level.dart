/// Level rencana swing (zona entry, stop loss, dua target) yang bisa diubah
/// pengguna di aplikasi. Murni Dart.
library;

import 'hitung_rr.dart';

/// Lima level sebuah rencana swing. Nilai tak berubah; dua rencana dengan
/// angka sama dianggap sama (dipakai untuk menentukan tag DISESUAIKAN).
class RencanaLevel {
  /// Membuat rencana.
  const RencanaLevel({
    required this.zonaBawah,
    required this.zonaAtas,
    required this.sl,
    required this.tp1,
    required this.tp2,
  });

  /// Batas bawah zona entry.
  final double zonaBawah;

  /// Batas atas zona entry.
  final double zonaAtas;

  /// Stop loss.
  final double sl;

  /// Target 1.
  final double tp1;

  /// Target 2.
  final double tp2;

  /// R:R untuk level ini. Galat "SL harus di bawah entry" bila SL tidak di
  /// bawah titik tengah zona.
  HasilRR get rr => hitungRR(
        zonaBawah: zonaBawah,
        zonaAtas: zonaAtas,
        sl: sl,
        tp1: tp1,
        tp2: tp2,
      );

  /// Salinan dengan sebagian nilai diganti.
  RencanaLevel salin({
    double? zonaBawah,
    double? zonaAtas,
    double? sl,
    double? tp1,
    double? tp2,
  }) =>
      RencanaLevel(
        zonaBawah: zonaBawah ?? this.zonaBawah,
        zonaAtas: zonaAtas ?? this.zonaAtas,
        sl: sl ?? this.sl,
        tp1: tp1 ?? this.tp1,
        tp2: tp2 ?? this.tp2,
      );

  @override
  bool operator ==(Object other) =>
      other is RencanaLevel &&
      other.zonaBawah == zonaBawah &&
      other.zonaAtas == zonaAtas &&
      other.sl == sl &&
      other.tp1 == tp1 &&
      other.tp2 == tp2;

  @override
  int get hashCode => Object.hash(zonaBawah, zonaAtas, sl, tp1, tp2);

  @override
  String toString() =>
      'RencanaLevel($zonaBawah-$zonaAtas, SL $sl, TP1 $tp1, TP2 $tp2)';
}

/// Apakah [saatIni] berbeda dari [saran] Claude (tag DISESUAIKAN). Tanpa
/// saran tidak ada yang bisa disesuaikan: false.
bool disesuaikan(RencanaLevel? saran, RencanaLevel? saatIni) =>
    saran != null && saatIni != null && saran != saatIni;
