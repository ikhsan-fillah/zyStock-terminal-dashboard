/// Aturan tab Detail HP: jendela chart, muat bertahap, label tepi kanan, dan
/// teks. Murni Dart.
library;

import 'dart:math' as math;

import '../format/format_angka.dart';
import '../swing/istilah_swing.dart';
import '../swing/status_sentuh.dart';
import 'ringkasan_malam.dart';
import 'tab_ihsg.dart';
import 'teks_ringkasan.dart';

/// Bar yang dimuat pertama kali (USULAN; desktop memuat 1.300).
const int barAwalDetail = 250;

/// Tambahan bar tiap kali pengguna menggulir ke ujung kiri (USULAN).
const int tambahBarDetail = 250;

/// Batas bar, sama dengan chart desktop.
const int barMaksDetail = 1300;

/// Banyak candle pada tampilan awal (artboard 3).
const int lebarJendelaAwal = 60;

/// Batas cubit: paling sedikit.
const int lebarJendelaMin = 15;

/// Batas cubit: paling banyak (1 tahun bursa).
const int lebarJendelaMaks = 250;

/// Sisa bar di kiri jendela yang memicu muat tambahan.
const int jarakMuatLagi = 20;

/// Jendela chart: [lebar] candle, dengan [geser] candle terbaru tersembunyi di
/// kanan. Dihitung dari kanan supaya tampilan tidak melompat saat bar lama
/// ditambahkan.
class JendelaChart {
  /// Membuat jendela.
  const JendelaChart({this.lebar = lebarJendelaAwal, this.geser = 0});

  /// Banyak candle.
  final int lebar;

  /// Candle terbaru yang tidak terlihat.
  final int geser;

  /// Jendela yang sah untuk data berisi [total] bar.
  JendelaChart jepit(int total) {
    final l = lebar.clamp(lebarJendelaMin, lebarJendelaMaks);
    final maks = math.max<int>(0, total - math.min<int>(l, total));
    return JendelaChart(lebar: l, geser: geser.clamp(0, maks));
  }

  /// Menggeser [bar] candle ke masa lalu (negatif: ke masa kini).
  JendelaChart geserSebanyak(int bar, int total) =>
      JendelaChart(lebar: lebar, geser: geser + bar).jepit(total);

  /// Cubit: [skala] > 1 memperbesar (candle lebih sedikit). [posisi] (0 kiri,
  /// 1 kanan) adalah titik cubit; candle di situ tetap di tempatnya.
  JendelaChart cubit(
    double skala, {
    required double posisi,
    required int total,
  }) {
    if (skala <= 0) return this;
    final baru = (lebar / skala).round().clamp(
      lebarJendelaMin,
      lebarJendelaMaks,
    );
    final kanan = 1 - posisi.clamp(0.0, 1.0);
    return JendelaChart(
      lebar: baru,
      geser: geser + (kanan * (lebar - baru)).round(),
    ).jepit(total);
  }

  @override
  bool operator ==(Object other) =>
      other is JendelaChart && other.lebar == lebar && other.geser == geser;

  @override
  int get hashCode => Object.hash(lebar, geser);

  @override
  String toString() => 'JendelaChart(lebar: $lebar, geser: $geser)';
}

/// Apakah perlu memuat bar yang lebih lama. [terisi] = bar yang digambar,
/// [diterima] = baris dari server, [diminta] = jumlah yang diminta. Server
/// yang memberi kurang dari yang diminta berarti riwayatnya sudah habis.
bool perluBarLama(
  JendelaChart jendela, {
  required int terisi,
  required int diterima,
  required int diminta,
}) =>
    diminta < barMaksDetail &&
    diterima >= diminta &&
    terisi - jendela.geser - jendela.lebar <= jarakMuatLagi;

/// Menata pusat label setinggi [tinggi] di antara [atas] dan [bawah] supaya
/// tidak bertumpuk. Urutan hasil sama dengan [y].
List<double> susunLabel(
  List<double> y, {
  required double tinggi,
  required double atas,
  required double bawah,
}) {
  final urut = List<int>.generate(y.length, (i) => i)
    ..sort((a, b) => y[a].compareTo(y[b]));
  final hasil = List<double>.filled(y.length, 0);
  var batas = atas + tinggi / 2;
  for (final i in urut) {
    hasil[i] = math.max(y[i], batas);
    batas = hasil[i] + tinggi;
  }
  var maks = bawah - tinggi / 2;
  for (final i in urut.reversed) {
    hasil[i] = math.min(hasil[i], maks);
    maks = hasil[i] - tinggi;
  }
  return hasil;
}

/// Volume dari LEMBAR menjadi lot ringkas, mis. "1,2 jt lot". Null: "-".
String teksVolumeLot(int? lembar) => lembar == null
    ? teksKosong
    : '${teksRingkasHp((lembar ~/ 100).toDouble())} lot';

/// Ringkasan untuk pembaca layar, mis. "BBCA, tutup 9.450, naik 1,20 persen,
/// data 5 Des". Bagian tanpa data ditulis "tidak ada data".
String ringkasanPembacaLayar({
  required String label,
  required String harga,
  required double? persen,
  required String tanggal,
}) {
  final arah = persen == null
      ? 'perubahan tidak ada data'
      : '${persen > 0
            ? 'naik'
            : persen < 0
            ? 'turun'
            : 'tetap'} ${formatDesimal(persen.abs(), 2)} persen';
  return '$label, '
      '${harga == teksKosong ? 'harga tidak ada data' : 'tutup $harga'}, '
      '$arah, '
      '${tanggal == teksKosong ? 'tanggal tidak ada data' : 'data $tanggal'}';
}

/// Nama arah untuk HP: "Up trend", "Sideways", "Down trend", atau "Arah -".
String namaArahHp(ArahSwing? arah) => arah == null
    ? 'Arah $teksKosong'
    : '${arah.label[0]}${arah.label.substring(1).toLowerCase()}';

/// Judul strip swing, mis. "Up trend, entry".
String judulStripSwing(ArahSwing? arah, StatusSentuh? status) {
  final a = namaArahHp(arah);
  final s = switch (status) {
    null => 'belum dievaluasi',
    StatusSentuh.tp1Tersentuh ||
    StatusSentuh.tp2Tersentuh ||
    StatusSentuh.slTersentuh => namaStatusPendek(status),
    _ => namaStatusPendek(status).toLowerCase(),
  };
  return '$a, $s';
}

/// Baris kedua strip swing: jarak ke level terdekat, atau tanda perlu
/// keputusan, atau "-".
String keteranganStripSwing(AnalisaPantau a) {
  final level = levelTerdekat(a);
  if (level != null) {
    return 'Tinggal ${formatDesimal(level.persen, 1)}% lagi ke '
        '${level.nama} ${teksHarga(level.nilai)}';
  }
  if (a.status?.menuntutKeputusan ?? false) return 'Perlu keputusan';
  return teksKosong;
}
