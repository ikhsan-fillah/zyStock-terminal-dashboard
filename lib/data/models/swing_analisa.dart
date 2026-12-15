/// Hasil analisa swing.
///
/// Dibaca dari tabel `swing_analisa` (skema B1, `docs/permintaan-skema.md`).
library;

import '../../core/swing/istilah_swing.dart';
import '../../core/swing/rencana_level.dart';

export '../../core/swing/istilah_swing.dart'
    show ArahSwing, ArgumenSwing, BiasSwing, HasilSwing, SumberArgumen;

/// Satu analisa swing.
class SwingAnalisa {
  /// Membuat analisa swing.
  const SwingAnalisa({
    required this.ticker,
    required this.tanggal,
    this.id,
    this.arah,
    this.levelBatal,
    this.menggantikanId,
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
    this.ruleVersion,
  }) : assert(
         keyakinan == null || (keyakinan >= 1 && keyakinan <= 5),
         'keyakinan 1 sampai 5',
       );

  /// Kode saham.
  final String ticker;

  /// Tanggal penutupan acuan analisa.
  final DateTime tanggal;

  /// Id baris `swing_analisa` (kunci `swing_status.swing_id`). Null untuk
  /// analisa tanpa id (mis. simulasi). Bukan bagian dari [kunci].
  final String? id;

  /// Arah tren (kolom `arah`). Null bila tidak tercatat.
  final ArahSwing? arah;

  /// Level penutupan yang membatalkan analisa sebelum entry (`level_batal`).
  /// Null bila syarat batal tidak berbentuk angka.
  final double? levelBatal;

  /// Id analisa lama yang digantikan baris ini (`menggantikan_id`).
  final String? menggantikanId;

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

  /// Penanda versi aturan (`rule_version`), mis. nilai `ruleVersionAnalisaB` untuk
  /// analisa otomatis versi B. Null bila tidak tercatat (cache lama, data
  /// contoh, simulasi).
  final String? ruleVersion;

  /// Kunci unik analisa ini di memori: kode, tanggal (ISO), dan
  /// [ruleVersion] (null menjadi teks kosong). USULAN (laporan-b0 pertanyaan
  /// 4, belum disetujui Ikhsan): `rule_version` ikut kunci supaya baris
  /// analisa B tampil berdampingan dengan baris versi lain pada tanggal yang
  /// sama, tidak saling menyembunyikan.
  String get kunci =>
      '$ticker|${tanggal.toIso8601String().substring(0, 10)}|'
      '${ruleVersion ?? ''}';
}
