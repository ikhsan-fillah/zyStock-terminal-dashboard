/// Hitungan gambar bagian Jenuh bawah di HP (HJ4, HJ5, HJ6). Murni Dart.
/// Kondisi, syarat, dan riwayatnya sendiri dari `lib/core/pemindai/`.
library;

import 'dart:math' as math;

import '../format/format_angka.dart';
import '../pemindai/daftar_jenuh.dart';
import '../pemindai/jenuh_bawah.dart';

/// Alat ukur batas: [dari] sampai [sampai] adalah daerah yang memenuhi syarat,
/// [posisi] nilai saham (null = tidak ada data). Semua 0 sampai 1. Rentang
/// sumbunya USULAN, mengikuti gambar acuan.
typedef UkurBatas = ({double? posisi, double dari, double sampai});

double _jepit(double x) => x.clamp(0.0, 1.0).toDouble();

/// StochRSI %K, sumbu 0 sampai 100.
UkurBatas ukurStoch(double? k) => (
  posisi: k == null ? null : _jepit(k / 100),
  dari: 0,
  sampai: batasStochJenuh / 100,
);

/// Histogram (% dari harga): nol di tengah, memenuhi di kiri p10. p10 tidak
/// negatif berarti batasnya "di bawah nol".
UkurBatas ukurHistogram(double? hn, double? p10) {
  final batas = p10 != null && p10 < 0 ? p10 : 0.0;
  final m = math.max(math.max(2 * batas.abs(), hn?.abs() ?? 0), 1e-9);
  return (
    posisi: hn == null ? null : _jepit((hn + m) / (2 * m)),
    dari: 0,
    sampai: _jepit((batas + m) / (2 * m)),
  );
}

/// Jarak tutup di atas support (%), sumbu −3 sampai 8.
UkurBatas ukurSupport(double? jarak) {
  const bawah = -3.0, atas = 8.0;
  double x(double v) => _jepit((v - bawah) / (atas - bawah));
  return (
    posisi: jarak == null ? null : x(jarak),
    dari: x(0),
    sampai: x((batasDekatSupport - 1) * 100),
  );
}

/// Tutup terhadap high kemarin: high di tengah, memenuhi di kanannya.
UkurBatas ukurHigh(double tutup, double? high) {
  if (high == null || high == 0) return (posisi: null, dari: 0.5, sampai: 1);
  final d = (tutup / high - 1) * 100;
  final m = math.max(6.0, d.abs());
  return (posisi: _jepit((d + m) / (2 * m)), dari: 0.5, sampai: 1);
}

/// Volume sebagai kelipatan rata-rata: ambang di tengah sumbu.
UkurBatas ukurVolume(double? kali) => (
  posisi: kali == null ? null : _jepit(kali / (2 * faktorVolume)),
  dari: 0.5,
  sampai: 1,
);

/// Pil umur kondisi: berapa terisi dari berapa. Null untuk Batal dan tanpa
/// kondisi.
({int isi, int total})? pilUmur(KondisiJenuh? k, int? umur) {
  final total = switch (k) {
    KondisiJenuh.pantau => masaPantau,
    KondisiJenuh.berbalik => masaBerbalik - 1,
    KondisiJenuh.batal || null => null,
  };
  if (total == null || umur == null) return null;
  return (isi: math.min(umur, total), total: total);
}

/// HJ4. Tinggi tiap tutup terhadap lantai, −1 sampai 1: 0 tepat di support,
/// negatif di bawahnya. Tanpa support, tutup terendah jadi lantai.
List<double> skalaGarisJenuh(List<double> tutup, double? support) {
  if (tutup.isEmpty) return const [];
  final terendah = tutup.reduce(math.min);
  final dasar = support ?? terendah;
  final rentang = math.max(tutup.reduce(math.max) - dasar, dasar - terendah);
  return [for (final c in tutup) rentang <= 0 ? 0 : (c - dasar) / rentang];
}

/// HJ10. Lebar tiga blok jumlah: mengikuti jumlah, tidak lebih sempit dari
/// [minimal] supaya katanya muat. Semua nol berarti semua selebar [minimal].
List<double> lebarBlok(List<int> jumlah, double total, double minimal) {
  final n = jumlah.length;
  if (total <= n * minimal) return List.filled(n, total / n);
  final tetap = <int>{};
  while (true) {
    var sisa = total - minimal * tetap.length;
    var bobot = 0;
    for (var i = 0; i < n; i++) {
      if (!tetap.contains(i)) bobot += jumlah[i];
    }
    final hasil = [
      for (var i = 0; i < n; i++)
        tetap.contains(i) || bobot == 0 ? minimal : sisa * jumlah[i] / bobot,
    ];
    final sempit = [
      for (var i = 0; i < n; i++)
        if (!tetap.contains(i) && hasil[i] < minimal) i,
    ];
    if (sempit.isEmpty) return hasil;
    tetap.addAll(sempit);
  }
}

/// HJ10. Syarat berbalik yang kurang; "-" bila server tidak mengisinya.
String teksKurangBerbalik(SyaratBerbalik? s) {
  if (s == null) return teksKosong;
  final kurang = [
    if (!s.momentum) 'momentum',
    if (!s.harga) 'harga',
    if (!s.volume) 'volume',
  ];
  return switch (kurang.length) {
    0 => 'syarat lengkap',
    3 => 'belum ada syarat',
    _ => 'kurang ${kurang.join(', ')}',
  };
}

/// HJ13. Umur singkat di kartu watchlist.
String teksHariJenuh(int? umur) => switch (umur) {
  null => teksKosong,
  0 => 'hari ini',
  _ => 'hari $umur',
};

/// Letak garis support di lintasan dan jarak per 1%. USULAN.
const double _xSupport = 16;
const double _pxPerPersen = 24;

/// HJ11. Letak garis support dan titik harga di lintasan selebar [lebar].
/// Skala sama untuk semua baris; yang terlalu jauh dipotong di ujung dengan
/// [ruangAngka] disisihkan untuk angkanya.
({double support, double titik}) lintasanJarak(
  double jarak,
  double lebar, {
  required double ruangAngka,
}) => (
  support: _xSupport,
  titik: math.max(
    7,
    math.min(_xSupport + jarak * _pxPerPersen, lebar - ruangAngka),
  ),
);

/// HJ10. Urutan daftar di HP; hitungannya dari `urutJenuh` (JB18).
enum UrutanJenuhHp {
  /// Bawaan desktop.
  terbaru('Terbaru', UrutanJenuh.bawaan),

  /// Jarak ke support, terkecil dulu.
  dekat('Dekat support', UrutanJenuh(KolomJenuh.jarak, naik: true)),

  /// Abjad.
  kode('Kode', UrutanJenuh(KolomJenuh.kode, naik: true));

  const UrutanJenuhHp(this.label, this.urutan);

  /// Label pilihan.
  final String label;

  /// Urutan untuk `urutJenuh`.
  final UrutanJenuh urutan;
}
