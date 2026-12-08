/// Teks Jurnal yang dipakai desktop dan HP, supaya angka dan kalimatnya sama.
/// Murni Dart.
library;

import 'dart:math' as math;

import '../../berita/hari_bursa.dart';
import '../../format/format_angka.dart';
import '../../format/format_tanggal.dart';
import '../status_sentuh.dart';
import '../teks_swing.dart';
import 'baris_jurnal.dart';
import 'grafik_jurnal.dart';
import 'ringkasan_jurnal.dart';

/// Teks banner data contoh.
const String pesanContohJurnal =
    'Data buatan, bukan hasil nyata dan bukan data pasar.';

/// Catatan batas hari.
const String catatanBatasHari =
    'Batas $batasHariMenungguEntry hari bursa hanya untuk yang belum masuk '
    'zona.';

/// Win rate "53,3%"; penyebut nol "-".
String persenWinRate(RingkasanJurnal r) {
  final w = r.winRate;
  return w == null ? teksKosong : '${formatDesimal(w * 100, 1)}%';
}

/// Kalimat evaluasi basi.
String kalimatEvaluasiBasi(DateTime? evaluasi) =>
    'Evaluasi terakhir '
    '${formatTanggal(evaluasi == null ? null : tanggalWib(evaluasi))}, '
    'tertinggal lebih dari satu hari bursa.';

/// Kalimat analisa yang belum dievaluasi.
String kalimatBelumDievaluasi(int belum, int total) =>
    '${formatInt(belum)} dari ${formatInt(total)} analisa belum dievaluasi dan '
    'tidak masuk kelompok mana pun.';

/// Kalimat bila hanya [batas] analisa terbaru yang dibaca.
String kalimatTerpotong(int batas) =>
    'Hanya $batas analisa terbaru yang dibaca; angka di halaman ini tidak mencakup '
    'yang lebih lama.';

/// Rincian satu analisa yang masih berjalan. Hanya MENUNGGU yang punya batas
/// hari. [level] memformat harga level (desktop dan HP punya caranya sendiri).
String rincianBerjalan(BarisJurnal b, String Function(double?) level) {
  String tanggal(DateTime? t) => t == null ? teksKosong : tanggalPendek(t);
  return switch (b.status) {
    StatusSentuh.menungguEntry =>
      'zona ${level(b.zonaBawah)}–${level(b.zonaAtas)} · hari ke '
          '${b.umur} dari $batasHariMenungguEntry',
    StatusSentuh.entryTersentuh =>
      'masuk ${tanggal(b.entryTanggal)} · SL ${level(b.sl)} · TP1 '
          '${level(b.tp1)} · hari ke ${b.umur}',
    _ =>
      'TP1 ${tanggal(b.tp1Tanggal)} · menuju TP2 ${level(b.tp2)} atau SL '
          '${level(b.sl)} · hari ke ${b.umur}',
  };
}

/// Kalimat pembaca layar untuk kurva ekuitas.
String ucapanKurva(List<TitikEkuitas> titik) {
  if (titik.isEmpty) return 'Kurva ekuitas: belum ada R.';
  final akhir = titik.last.kumulatif;
  var rendah = 0.0;
  var tinggi = 0.0;
  for (final t in titik) {
    rendah = math.min(rendah, t.kumulatif);
    tinggi = math.max(tinggi, t.kumulatif);
  }
  return 'Kurva R kumulatif menurut urutan tanggal status. Nilai akhir '
      '${formatTanda(akhir, 2)}R dari ${titik.length} entry, '
      '${formatTanggal(titik.first.tanggal)} sampai '
      '${formatTanggal(titik.last.tanggal)}. Terendah '
      '${formatTanda(rendah, 2)}R, tertinggi ${formatTanda(tinggi, 2)}R.';
}

/// Kalimat pembaca layar untuk distribusi R.
String ucapanHistogram(Map<TabungR, int> cacah) =>
    'Distribusi R, jumlah entry per rentang. '
    '${[for (final e in cacah.entries) '${e.key.label}: ${e.value}'].join(', ')}.';
