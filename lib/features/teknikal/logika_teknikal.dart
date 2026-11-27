/// Logika murni tab Teknikal: menghitung indikator kartu contoh dengan fungsi
/// app (`stochRsi`, `macd` di `lib/core/indikator/indikator.dart`, rumus
/// tidak ditulis ulang), mencari persilangan, dan memetakan nilai ke piksel.
/// Dart murni, tanpa Flutter.
library;

import 'dart:math' as math;

import '../../core/indikator/indikator.dart';
import 'model_contoh.dart';

/// Stoch RSI 14·14·3·3 untuk bar yang tampil: dihitung atas pemanasan +
/// penutupan bar, lalu bagian pemanasan dipotong.
StochRsiHasil hitungStoch(KartuContoh kartu) {
  final n = kartu.tutupPemanasan.length;
  final st = stochRsi(kartu.tutupLengkap);
  return StochRsiHasil(k: st.k.sublist(n), d: st.d.sublist(n));
}

/// MACD 12·26·9 untuk bar yang tampil (lihat [hitungStoch]).
MacdHasil hitungMacd(KartuContoh kartu) {
  final n = kartu.tutupPemanasan.length;
  final m = macd(kartu.tutupLengkap);
  return MacdHasil(
    garis: m.garis.sublist(n),
    sinyal: m.sinyal.sublist(n),
    histogram: m.histogram.sublist(n),
  );
}

/// Indeks i dengan [a] memotong [b]: ke atas bila `a[i-1] <= b[i-1]` dan
/// `a[i] > b[i]`, ke bawah bila `a[i-1] >= b[i-1]` dan `a[i] < b[i]`. Pasangan
/// yang memuat null dilewati. Hanya indeks [dari] sampai [sampai] (inklusif)
/// yang diperiksa; [dari] paling kecil 1.
List<int> persilangan(
  List<double?> a,
  List<double?> b,
  ArahLingkaran arah, {
  int dari = 1,
  int? sampai,
}) {
  if (a.length != b.length) {
    throw ArgumentError('a dan b harus sama panjang');
  }
  final akhir = math.min(sampai ?? a.length - 1, a.length - 1);
  final hasil = <int>[];
  for (var i = math.max(dari, 1); i <= akhir; i++) {
    final a0 = a[i - 1], b0 = b[i - 1], a1 = a[i], b1 = b[i];
    if (a0 == null || b0 == null || a1 == null || b1 == null) continue;
    final keAtas = a0 <= b0 && a1 > b1;
    final keBawah = a0 >= b0 && a1 < b1;
    final cocok = switch (arah) {
      ArahLingkaran.atas => keAtas,
      ArahLingkaran.bawah => keBawah,
      ArahLingkaran.semua => keAtas || keBawah,
    };
    if (cocok) hasil.add(i);
  }
  return hasil;
}

/// Rentang indeks kartu MACD "semua" (pasar datar), sama dengan generator:
/// `crossings(M, S, _, _i(10), _i(105))` di `gen_macd.py` dengan
/// `_i(i) = round(i × 59 / 109)` (60 bar, revisi 27 Nov), batas akhir
/// eksklusif, jadi 5 sampai 56 inklusif.
const ({int dari, int sampai}) rentangPersilanganSemuaMacd = (
  dari: 5,
  sampai: 56,
);

/// Deret indikator satu kartu yang siap digambar. Null untuk Chart.
sealed class DeretKartu {
  const DeretKartu();
}

/// Deret Stoch RSI.
final class DeretStoch extends DeretKartu {
  /// Membuat deret Stoch RSI.
  const DeretStoch(this.hasil);

  /// %K dan %D untuk bar yang tampil.
  final StochRsiHasil hasil;
}

/// Deret MACD.
final class DeretMacd extends DeretKartu {
  /// Membuat deret MACD.
  const DeretMacd(this.hasil);

  /// Garis, sinyal, histogram untuk bar yang tampil.
  final MacdHasil hasil;
}

/// Menghitung deret indikator [kartu] sesuai panelnya; null untuk volume.
DeretKartu? hitungDeret(KartuContoh kartu) => switch (kartu.panel) {
  JenisPanel.volume => null,
  JenisPanel.stochRsi => DeretStoch(hitungStoch(kartu)),
  JenisPanel.macd || JenisPanel.histogram => DeretMacd(hitungMacd(kartu)),
};

/// Persilangan yang dilingkari untuk [kartu] dengan [deret] hasil
/// [hitungDeret]: %K vs %D (Stoch RSI) atau garis vs sinyal (MACD). Kosong
/// bila kartu tidak punya `arahLingkaran`.
List<int> persilanganKartu(KartuContoh kartu, DeretKartu? deret) {
  final arah = kartu.arahLingkaran;
  if (arah == null || deret == null) return const [];
  return switch (deret) {
    DeretStoch(:final hasil) => persilangan(hasil.k, hasil.d, arah),
    DeretMacd(:final hasil) =>
      arah == ArahLingkaran.semua
          ? persilangan(
              hasil.garis,
              hasil.sinyal,
              arah,
              dari: rentangPersilanganSemuaMacd.dari,
              sampai: rentangPersilanganSemuaMacd.sampai,
            )
          : persilangan(hasil.garis, hasil.sinyal, arah),
  };
}

/// Pemetaan nilai ke piksel y. Dipakai bersama oleh skala linear
/// ([SkalaY]) dan skala harga log ([SkalaHargaLog]) supaya painter dan
/// crosshair tidak perlu tahu jenisnya.
abstract interface class SkalaNilai {
  /// y piksel untuk [nilai].
  double y(double nilai);
}

/// Skala harga log TETAP untuk area candle (bagian 4.3 dokumen
/// implementasi, revisi 27 Nov): `y(p) = atas + tinggi / 2 − (ln p −
/// tengahLog) / skalaLog × tinggi`. [skalaLog] dan [tengahLog] diambil dari
/// JSON kartu, tidak dihitung app, jadi satu persen gerak harga sama tingginya
/// di semua kartu.
class SkalaHargaLog implements SkalaNilai {
  /// Membuat skala. [skalaLog] harus > 0 (dijaga parser).
  const SkalaHargaLog({
    required this.skalaLog,
    required this.tengahLog,
    required this.atas,
    required this.tinggi,
  });

  /// Lebar rentang log harga yang mengisi [tinggi].
  final double skalaLog;

  /// Log harga di tengah area.
  final double tengahLog;

  /// y piksel atas area.
  final double atas;

  /// Tinggi area piksel.
  final double tinggi;

  @override
  double y(double nilai) =>
      atas + tinggi / 2 - (math.log(nilai) - tengahLog) / skalaLog * tinggi;
}

/// Pemetaan nilai ke sumbu y untuk area setinggi [tinggi] mulai [atas].
/// Nilai [maks] di [atas], [min] di `atas + tinggi`.
class SkalaY implements SkalaNilai {
  /// Membuat skala. Bila [min] = [maks] rentang dilebarkan 1 supaya tidak
  /// membagi nol.
  SkalaY({
    required double min,
    required double maks,
    required this.atas,
    required this.tinggi,
  }) : min = min == maks ? min - 0.5 : min,
       maks = min == maks ? maks + 0.5 : maks;

  /// Nilai terkecil.
  final double min;

  /// Nilai terbesar.
  final double maks;

  /// y piksel untuk [maks].
  final double atas;

  /// Tinggi area piksel.
  final double tinggi;

  @override
  double y(double nilai) => atas + (maks - nilai) / (maks - min) * tinggi;
}

/// Pemetaan indeks bar ke sumbu x: `slot = (lebar - 8) / jumlahBar`, pusat
/// bar i di `4 + slot * (i + 0,5)`.
class SkalaX {
  /// Membuat skala untuk area selebar [lebar] dengan [jumlahBar] bar.
  const SkalaX({required this.lebar, required this.jumlahBar});

  /// Lebar area.
  final double lebar;

  /// Jumlah bar.
  final int jumlahBar;

  /// Lebar satu slot bar.
  double get slot => jumlahBar == 0 ? 0 : (lebar - 8) / jumlahBar;

  /// Lebar badan candle: `max(1,6, slot × 0,62)`.
  double get lebarBadan => math.max(1.6, slot * 0.62);

  /// x pusat bar [i].
  double x(int i) => 4 + slot * (i + 0.5);

  /// Indeks bar di posisi [dx]: `floor((dx − 4) / slot)`, dijepit ke 0
  /// sampai `jumlahBar − 1`. Null bila tidak ada bar.
  int? indeksDari(double dx) {
    if (jumlahBar == 0 || slot <= 0) return null;
    final i = ((dx - 4) / slot).floor();
    return i.clamp(0, jumlahBar - 1);
  }
}

/// High tertinggi bar `i - radius` sampai `i + radius` (dijepit ke rentang).
double tertinggiSekitar(List<BarContoh> bar, int i, [int radius = 4]) {
  var hi = double.negativeInfinity;
  for (
    var j = math.max(0, i - radius);
    j <= math.min(bar.length - 1, i + radius);
    j++
  ) {
    hi = math.max(hi, bar[j].h);
  }
  return hi;
}

/// Low terendah bar `i - radius` sampai `i + radius` (dijepit ke rentang).
double terendahSekitar(List<BarContoh> bar, int i, [int radius = 4]) {
  var lo = double.infinity;
  for (
    var j = math.max(0, i - radius);
    j <= math.min(bar.length - 1, i + radius);
    j++
  ) {
    lo = math.min(lo, bar[j].l);
  }
  return lo;
}

/// Batas skala MACD simetris di sekitar nol: `1,1 × max(|nilai|)` atas semua
/// nilai non-null di [deret]. Paling kecil 1e-9 supaya tidak membagi nol.
double maksSimetris(Iterable<List<double?>> deret) {
  var m = 0.0;
  for (final d in deret) {
    for (final v in d) {
      if (v != null) m = math.max(m, v.abs());
    }
  }
  return math.max(m * 1.1, 1e-9);
}
