/// Hasil analisa swing.
///
/// Level, keyakinan, dan hasil PERLU SKEMA (Q6): `analysis_result` tidak punya
/// kolomnya. Dari `analysis_result` hanya [SwingAnalisa.catatan] yang terisi
/// (teks utuh); sisanya null sampai skema B1 (`docs/permintaan-skema.md`) dibuat.
library;

import '../../core/swing/istilah_swing.dart';
import '../../core/swing/rencana_level.dart';

export '../../core/swing/istilah_swing.dart'
    show ArgumenSwing, BiasSwing, HasilSwing, SumberArgumen;

/// Satu analisa swing (PERLU SKEMA, Q6).
class SwingAnalisa {
  /// Membuat analisa swing.
  const SwingAnalisa({
    required this.ticker,
    required this.tanggal,
    this.bias,
    this.zonaBawah,
    this.zonaAtas,
    this.sl,
    this.tp1,
    this.tp2,
    this.keyakinan,
    this.argumen = const [],
    this.syaratBatal,
    this.hasil,
    this.catatan,
  }) : assert(
         keyakinan == null || (keyakinan >= 1 && keyakinan <= 5),
         'keyakinan 1 sampai 5',
       );

  /// Kode saham.
  final String ticker;

  /// Tanggal penutupan acuan analisa.
  final DateTime tanggal;

  /// Bias.
  final BiasSwing? bias;

  /// Batas bawah zona entry.
  final double? zonaBawah;

  /// Batas atas zona entry.
  final double? zonaAtas;

  /// Stop loss.
  final double? sl;

  /// Target 1.
  final double? tp1;

  /// Target 2.
  final double? tp2;

  /// Keyakinan 1 sampai 5 (dilaporkan Claude sendiri, belum terkalibrasi).
  final int? keyakinan;

  /// Dasar argumen per sumber.
  final List<ArgumenSwing> argumen;

  /// Syarat batal.
  final String? syaratBatal;

  /// Hasil akhir, null bila belum tercatat (dianggap berjalan).
  final HasilSwing? hasil;

  /// Teks utuh analisa dari `analysis_result.technical_note` (catatan Claude).
  /// Tidak di-parse menjadi level; bila [saran] null, teks ini yang dibaca.
  final String? catatan;

  /// Saran level dari Claude, atau null bila ada satu saja yang kosong
  /// (aplikasi tidak melengkapi level sendiri).
  RencanaLevel? get saran {
    final a = zonaBawah;
    final b = zonaAtas;
    final s = sl;
    final t1 = tp1;
    final t2 = tp2;
    if (a == null || b == null || s == null || t1 == null || t2 == null) {
      return null;
    }
    return RencanaLevel(zonaBawah: a, zonaAtas: b, sl: s, tp1: t1, tp2: t2);
  }

  /// Kunci unik analisa ini di memori: kode dan tanggal (ISO).
  String get kunci => '$ticker|${tanggal.toIso8601String().substring(0, 10)}';
}
