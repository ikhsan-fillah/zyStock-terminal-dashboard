/// Teks, warna, dan tag bersama untuk panel Jurnal.
library;

import 'package:flutter/material.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/swing/istilah_swing.dart';
import '../../../core/swing/jurnal/ringkasan_jurnal.dart';
import '../../../core/swing/jurnal/teks_jurnal.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';

/// ▲ positif, ▼ negatif, ◆ nol (aturan f: bukan hanya warna).
String panahR(double r) => r > 0 ? '▲' : (r < 0 ? '▼' : '◆');

/// "▲ +1,5R". Null menjadi "-".
String teksR(double? r, {int digit = 1}) =>
    r == null ? teksKosong : '${panahR(r)} ${formatTanda(r, digit)}R';

/// Warna R; selalu disertai panah dan tanda.
Color warnaR(double? r) => r == null
    ? ZyColors.mute
    : (r > 0 ? ZyColors.up : (r < 0 ? ZyColors.down : ZyColors.text));

/// Win rate "53,3%", diberi "*" bila penyebut di bawah ambang (USULAN D4).
/// Penyebut nol: "-".
String teksWinRate(RingkasanJurnal r) => r.winRate == null
    ? teksKosong
    : '${persenWinRate(r)}${r.nKecilWinRate ? '*' : ''}';

/// "▲ +0,73R", diberi "*" bila jumlahnya di bawah ambang. Tanpa R: "-".
String teksRataR(RingkasanJurnal r) {
  final x = r.rataR;
  if (x == null) return teksKosong;
  return '${teksR(x, digit: 2)}${r.nKecilR ? '*' : ''}';
}

/// "n 15 · 95%: 30–75%" (selang Wilson). Penyebut nol: keterangan.
String teksSelang(RingkasanJurnal r) {
  final s = r.selang;
  if (s == null) return 'belum ada entry dengan TP atau SL';
  return 'n ${formatInt(r.penyebut)} · 95%: '
      '${formatDesimal(s.bawah * 100, 0)}–${formatDesimal(s.atas * 100, 0)}%';
}

/// "▲ UP", "◆ SIDEWAYS", "▼ DOWN"; arah tidak tercatat "-".
String teksArahPendek(ArahSwing? arah) => arah == null
    ? teksKosong
    : '${arah.simbol} ${arah.label.replaceAll(' TREND', '')}';

/// Tag pojok panel: "CONTOH" untuk data contoh, selain itu status kesegaran.
class TagPanelJurnal extends StatelessWidget {
  /// Membuat tag.
  const TagPanelJurnal({required this.status, this.contoh = false, super.key});

  /// Status panel.
  final FreshnessStatus status;

  /// Data contoh.
  final bool contoh;

  @override
  Widget build(BuildContext context) =>
      contoh && status != FreshnessStatus.kosong
      ? const ZyTag(ZyTagVarian.ml, label: 'CONTOH')
      : ZyStatusTag(status);
}
