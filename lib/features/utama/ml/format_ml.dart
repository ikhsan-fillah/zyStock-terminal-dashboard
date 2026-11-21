import 'dart:ui' show Color;

import '../../../core/format/format_angka.dart';
import '../../../core/format/perubahan.dart';
import '../../../core/ml/rekam_jejak.dart';
import '../../../data/models/ml_prediction.dart';
import '../../../ui/komponen/zy_change_text.dart';
import '../../../ui/tema/zy_colors.dart';
import '../chart/tooltip_chart.dart' show teksPerubahan;

/// Peringatan wajib di panel ML (kontrak: sinyal selalu disertai base rate
/// dan label ini).
const String teksBukanSaran = 'Bukan saran investasi.';

/// Definisi "menang" untuk kolom "Hasil 10H". USULAN (Q9, belum dijawab
/// Ikhsan): aplikasi tidak menghitung ulang, ia membaca kolom `outcome_win`
/// dari ML.
const String keteranganHasil10H =
    'Hasil 10H: menang = hasil bersih setelah biaya 0,4% di atas 0 (definisi '
    'USULAN, Q9; aplikasi membaca outcome_win dari ML). "berjalan" = belum '
    'genap 10 hari bursa, belum bisa dinilai.';

/// Kalimat skor. Skor SELALU bersama base rate; bila salah satunya kosong
/// hasilnya null (skor tidak ditampilkan tanpa pembandingnya).
String? teksSkor(double? prob, double? base) {
  if (prob == null || base == null) return null;
  return 'Peluang menyentuh batas atas lebih dulu: '
      '${formatDesimal(prob, 3)} vs base ${formatDesimal(base, 3)}';
}

/// Selisih skor terhadap base rate: "+0,085 dari base", "−0,030 dari base".
String? teksSelisihBase(double? prob, double? base) {
  if (prob == null || base == null) return null;
  final d = bulatkanUntukTampil(prob - base, 3)!;
  final arah = ZyArah.dari(d);
  final besaran = formatDesimal(d.abs(), 3);
  return switch (arah) {
    ZyArah.naik => '▲ +$besaran dari base',
    ZyArah.turun => '▼ −$besaran dari base',
    ZyArah.nol || ZyArah.kosong => '◆ sama dengan base',
  };
}

/// Label sinyal dengan simbol dan kata (warna bukan satu-satunya penanda).
class LabelSinyal {
  /// Membuat label.
  const LabelSinyal(this.simbol, this.kata, this.warna, this.arti);

  /// ▲ ◆ ▼ atau kosong.
  final String simbol;

  /// PELUANG, NETRAL, RISIKO, atau "-".
  final String kata;

  /// Warna teks.
  final Color warna;

  /// Arti menurut kontrak, untuk keterangan.
  final String arti;

  /// "▲ PELUANG".
  String get teks => simbol.isEmpty ? kata : '$simbol $kata';
}

/// Label untuk [sinyal] (kontrak: peluang bila prob >= base + 0,05, risiko
/// bila prob <= base - 0,05, selain itu netral).
LabelSinyal labelSinyal(SinyalMl? sinyal) => switch (sinyal) {
      SinyalMl.peluang => const LabelSinyal(
          '▲', 'PELUANG', ZyColors.up, 'skor di atas base rate (selisih 0,05 atau lebih)'),
      SinyalMl.netral => const LabelSinyal(
          '◆', 'NETRAL', ZyColors.dim, 'skor dekat base rate (dalam 0,05)'),
      SinyalMl.risiko => const LabelSinyal(
          '▼', 'RISIKO', ZyColors.down, 'skor di bawah base rate (selisih 0,05 atau lebih)'),
      null => const LabelSinyal('', '-', ZyColors.dim, 'sinyal tidak ada'),
    };

/// Jarak batas dalam persen dari penutupan. Nilai mutlak dipakai karena tanda
/// `lower_pct` di database belum tercatat (PERLU DICEK): batas atas selalu
/// "+x%" dan batas bawah selalu "−x%".
String teksBatasAtas(double? upperPct) => upperPct == null
    ? teksKosong
    : '+${formatDesimal(upperPct.abs() * 100, 2)}%';

/// Lihat [teksBatasAtas].
String teksBatasBawah(double? lowerPct) => lowerPct == null
    ? teksKosong
    : '−${formatDesimal(lowerPct.abs() * 100, 2)}%';

/// Hasil 10 hari satu prediksi.
class HasilSepuluhHari {
  /// Membuat hasil.
  const HasilSepuluhHari(this.kata, this.arah, this.retur);

  /// "berjalan", "menang", "kalah", atau "-".
  final String kata;

  /// Arah hasil bersih, kosong bila belum ada.
  final ZyArah arah;

  /// Hasil bersih bertanda ("▲ +2,31%") atau null.
  final String? retur;

  /// Teks gabungan, mis. "menang ▲ +2,31%".
  String get teks => retur == null ? kata : '$kata $retur';
}

/// Hasil 10H untuk [p]. Belum selesai (tanpa tanggal hasil): "berjalan", bukan
/// benar atau salah. Selesai tetapi `outcome_win` kosong: "-".
HasilSepuluhHari hasil10H(MlPrediction p) {
  if (!p.selesai) return const HasilSepuluhHari('berjalan', ZyArah.kosong, null);
  final menang = p.outcomeWin;
  if (menang == null) return const HasilSepuluhHari(teksKosong, ZyArah.kosong, null);
  final persen = bulatkanUntukTampil(
    p.outcomeRetNet == null ? null : p.outcomeRetNet! * 100,
    2,
  );
  final arah = ZyArah.dari(persen);
  return HasilSepuluhHari(
    menang ? 'menang' : 'kalah',
    arah,
    persen == null ? null : teksPerubahan(arah, persen),
  );
}

/// Kalimat rekam jejak untuk [ZyHonestWarning]. Jumlah dihitung dari data,
/// tidak pernah ditulis tetap. N = 0: "-".
String teksRekamJejak(RekamJejak r) {
  if (r.kosong) {
    return 'Rekam jejak live: $teksKosong. Belum ada prediksi yang selesai '
        '(hasil nyata baru terisi setelah hari ke-10).';
  }
  final i = r.interval!;
  final a = formatDesimal(i.bawah * 100, 0);
  final b = formatDesimal(i.atas * 100, 0);
  final dasar = 'Rekam jejak live: ${formatInt(r.menang)} dari '
      '${formatInt(r.selesai)} (${formatDesimal(r.persen, 1)}%). '
      'Interval 95% sekitar $a–$b%';
  final sedikit = r.terlaluSedikit
      ? ' Jumlahnya terlalu sedikit (kurang dari $ambangSampelKecil).'
      : '';
  if (r.intervalMencakup(0.5)) {
    return '$dasar, jadi belum bisa disimpulkan model ini lebih baik dari '
        'tebakan.$sedikit';
  }
  return '$dasar, tidak mencakup 50%. Itu belum cukup untuk menyimpulkan: '
      'sampel kecil, antarprediksi tidak saling bebas, dan biaya ikut '
      'menentukan.$sedikit';
}
