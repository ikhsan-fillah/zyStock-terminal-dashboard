/// Saham terkuat (ST1 sampai ST8, ST10). Murni Dart; rumus acuannya fungsi
/// `terkuat` di `docs/2026-12-29/buy-sell/skrip/acuan.py`.
///
/// Belum terbukti untung; indikator pendukung saja.
library;

import 'dart:math' as math;

import '../../data/models/price_bar.dart';
import '../indikator/indikator.dart';
import 'indikator_buy_sell.dart';
import 'titik_balik.dart' show potongBarBuySell;

/// ST1. Indeks bar pertama yang punya label (bar ke-261).
const int mulaiTerkuat = 260;

/// ST2. Peringkat terkecil untuk disebut terkuat.
const double peringkatTerkuat = 0.8;

/// ST5, ST7. Nilai transaksi rata-rata 20 bar terkecil.
const double _nilaiMinimal = 20e9;

/// ST3. Delapan label.
enum LabelTerkuat {
  s('S', 'Dekat support'),
  j('J', 'Jenuh'),
  k('K', 'K berbalik'),
  jp('JP', 'Jebol palsu'),
  d('D', 'Divergensi'),
  p('P', 'Puncak'),
  kt('KT', 'K turun'),
  js('JS', 'Jebol support');

  const LabelTerkuat(this.kode, this.nama);

  final String kode;
  final String nama;
}

/// ST6. Pemicu BUY.
enum SebabBuy { volume, tembus, lanjut }

/// Hasil untuk satu saham. Semua deret sejajar [bar].
class HasilSahamTerkuat {
  const HasilSahamTerkuat({
    required this.bar,
    required this.dibuang,
    required this.aktif,
    required this.mulai,
    required this.buy,
    required this.sell,
    required this.trenPatah,
    required this.buka,
    required this.trenNaik,
    required this.terkuat,
    required this.peringkatAda,
  });

  final List<PriceBar> bar;
  final int dibuang;

  /// Label yang berlaku per hari.
  final Map<LabelTerkuat, List<bool>> aktif;

  /// ST4. Hari label muncul.
  final Map<LabelTerkuat, List<bool>> mulai;

  final List<({int indeks, SebabBuy sebab})> buy;
  final List<int> sell;

  /// Akhir tiap BUY (ST8).
  final List<int> trenPatah;

  /// Indeks BUY yang masih berjalan.
  final int? buka;

  /// ST7. Tutup > MA50 > MA200 dan MA50 naik.
  final List<bool> trenNaik;

  /// ST2. Null = tidak ada peringkat tanggal itu ("-").
  final List<bool?> terkuat;

  /// ST10. False: BUY menunggu peringkat dari server.
  final bool peringkatAda;
}

/// [peringkat] per tanggal (`kekuatan_harian`). Null bila bar setelah BT1
/// belum sampai 261 (ST1).
HasilSahamTerkuat? hitungSahamTerkuat(
  List<PriceBar> semua,
  Map<DateTime, double> peringkat,
) {
  final (:bar, :dibuang) = potongBarBuySell(semua);
  return terkuatDariBar(bar, peringkat, dibuang: dibuang);
}

/// Sama, untuk bar yang sudah dipotong (dipakai lapisan siang).
HasilSahamTerkuat? terkuatDariBar(
  List<PriceBar> bar,
  Map<DateTime, double> peringkat, {
  int dibuang = 0,
}) {
  final n = bar.length;
  if (n <= mulaiTerkuat) return null;
  final o = [for (final b in bar) b.open!];
  final h = [for (final b in bar) b.high!];
  final l = [for (final b in bar) b.low!];
  final c = [for (final b in bar) b.close!];
  final v = [for (final b in bar) b.volume];
  final rkHari = {for (final e in peringkat.entries) kunciHari(e.key): e.value};
  final rk = [for (final b in bar) rkHari[kunciHari(b.tradeDate)]];
  final (:k, :d) = stochBulat(c);
  final hist = macd(c).histogram;
  final m20 = sma(c, 20), m50 = sma(c, 50), m200 = sma(c, 200);

  double minimum(List<double> x, int a, int b) =>
      x.sublist(a, b).reduce(math.min);
  double maksimum(List<double> x, int a, int b) =>
      x.sublist(a, b).reduce(math.max);

  /// Rata-rata volume [p] bar sebelum indeks [akhir]; null bila ada yang
  /// kosong.
  double? rataVolume(int akhir, int p) {
    var jumlah = 0;
    for (var j = akhir - p; j < akhir; j++) {
      final x = v[j];
      if (x == null) return null;
      jumlah += x;
    }
    return jumlah / p;
  }

  final nilai = List<double?>.filled(n, null);
  for (var i = 19; i < n; i++) {
    var jumlah = 0.0;
    var lengkap = true;
    for (var j = i - 19; j <= i; j++) {
      final x = v[j];
      if (x == null) {
        lengkap = false;
        break;
      }
      jumlah += c[j] * x;
    }
    if (lengkap) nilai[i] = jumlah / 20;
  }
  bool ramai(int i) => nilai[i] != null && nilai[i]! >= _nilaiMinimal;

  final patah = List<bool>.filled(n, false);
  for (var i = 25; i < n; i++) {
    patah[i] = c[i] < minimum(l, i - 10, i);
  }

  bool ada(int i) =>
      k[i] != null && d[i] != null && k[i - 1] != null && d[i - 1] != null;
  List<double>? kJendela(int i, int banyak) {
    final x = [for (var j = i - banyak + 1; j <= i; j++) ?k[j]];
    return x.length == banyak ? x : null;
  }

  // ST5. %K memotong ke bawah dari atas.
  final potongTurun = List<bool>.filled(n, false);
  for (var i = 4; i < n; i++) {
    potongTurun[i] =
        ada(i) &&
        k[i]! < d[i]! &&
        k[i - 1]! >= d[i - 1]! &&
        (kJendela(i, 5)?.any((x) => x >= 80) ?? false);
  }

  // ST3, Jebol palsu.
  final jebolPalsu = List<bool>.filled(n, false);
  for (var b = mulaiTerkuat; b < n; b++) {
    final s = minimum(l, b - 25, b - 5);
    if (c[b] < s && c[b - 1] >= s) {
      for (var t = b + 1; t < math.min(n, b + 6); t++) {
        if (c[t] >= s && c[t] > o[t]) {
          jebolPalsu[t] = true;
          break;
        }
      }
    }
  }

  final aktif = {
    for (final x in LabelTerkuat.values) x: List<bool>.filled(n, false),
  };
  final jual = List<bool>.filled(n, false);
  final pemicuVolume = List<bool>.filled(n, false);
  final pemicuTembus = List<bool>.filled(n, false);
  final pemicuLanjut = List<bool>.filled(n, false);
  final layak = List<bool>.filled(n, false);
  final trenNaik = List<bool>.filled(n, false);
  final terkuat = List<bool?>.generate(
    n,
    (i) => rk[i] == null ? null : rk[i]! >= peringkatTerkuat,
  );

  for (var i = mulaiTerkuat; i < n; i++) {
    trenNaik[i] =
        c[i] > m50[i]! && m50[i]! > m200[i]! && m50[i]! > m50[i - 20]!;
    // ST1. Ada hari tanpa transaksi dalam 25 bar: semua kosong.
    var diam = false;
    for (var j = i - 24; j <= i; j++) {
      if (v[j] == null || v[j]! <= 0) diam = true;
    }
    if (diam) continue;
    final s20 = minimum(l, i - 20, i);
    final naik = ada(i) && k[i]! > d[i]! && k[i - 1]! <= d[i - 1]!;
    final turun = ada(i) && k[i]! < d[i]! && k[i - 1]! >= d[i - 1]!;
    final k3 = kJendela(i, 3);
    aktif[LabelTerkuat.s]![i] = s20 <= c[i] && c[i] <= 1.03 * s20;
    aktif[LabelTerkuat.j]![i] = k[i] != null && k[i]! < 20;
    aktif[LabelTerkuat.k]![i] = naik && (k3?.any((x) => x < 20) ?? false);
    aktif[LabelTerkuat.jp]![i] = jebolPalsu[i];
    var m = i - 30;
    for (var j = i - 29; j < i - 4; j++) {
      if (l[j] < l[m]) m = j;
    }
    aktif[LabelTerkuat.d]![i] =
        hist[i]! < 0 && l[i] < l[m] && hist[i]! > hist[m]!;
    bool jauh(double kali) {
      for (var j = i - 3; j <= i; j++) {
        if (h[j] >= kali * m20[j]!) return true;
      }
      return false;
    }

    aktif[LabelTerkuat.p]![i] =
        maksimum(h, i - 3, i + 1) >= maksimum(h, i - 19, i + 1) &&
        jauh(1.15) &&
        c[i] < l[i - 1];
    aktif[LabelTerkuat.kt]![i] = turun && (k3?.any((x) => x > 80) ?? false);
    aktif[LabelTerkuat.js]![i] =
        c[i] < s20 && c[i - 1] >= minimum(l, i - 21, i - 1);

    final r = h[i] - l[i];
    final lemah =
        c[i] < o[i] ||
        (r > 0 && c[i] - o[i] < 0.5 * r && h[i] - c[i] >= o[i] - l[i]);
    jual[i] =
        (potongTurun[i - 2] || potongTurun[i - 1] || potongTurun[i]) &&
        ada(i) &&
        k[i]! < d[i]! &&
        lemah &&
        jauh(1.10);

    final h20 = maksimum(h, i - 20, i);
    var volumeNaik = 0;
    var volume20 = 0;
    for (var j = i - 19; j <= i; j++) {
      volume20 += v[j]!;
      if (c[j] > c[j - 1]) volumeNaik += v[j]!;
    }
    final v5 = rataVolume(i + 1, 5), v60 = rataVolume(i + 1, 60);
    final sebelum20 = rataVolume(i, 20);
    pemicuVolume[i] =
        v5 != null &&
        v60 != null &&
        v5 >= 2 * v60 &&
        volumeNaik / volume20 >= 0.6 &&
        c[i] > h20;
    pemicuTembus[i] =
        sebelum20 != null &&
        c[i] > h20 &&
        v[i]! >= 1.5 * sebelum20 &&
        c[i] > m50[i]!;
    pemicuLanjut[i] =
        naik &&
        !patah.sublist(i - 9, i + 1).contains(true) &&
        c[i] > m20[i]! &&
        maksimum(h, i - 19, i + 1) >= 1.1 * m50[i]! &&
        c[i] > m50[i]!;
    layak[i] = trenNaik[i] && terkuat[i] == true;
  }

  // ST4. Muncul = aktif hari ini dan tidak aktif 5 bar sebelumnya.
  List<bool> muncul(List<bool> x) => [
    for (var i = 0; i < n; i++)
      x[i] && !x.sublist(math.max(0, i - 5), i).contains(true),
  ];
  final pemicuSaatMuncul = muncul([
    for (var i = 0; i < n; i++)
      (pemicuVolume[i] || pemicuTembus[i]) && layak[i],
  ]);
  final jualMuncul = muncul(jual);
  final sell = <int>{
    for (var i = 0; i < n; i++)
      if (jualMuncul[i] && ramai(i)) i,
  };
  final buy = <({int indeks, SebabBuy sebab})>[];
  final trenPatah = <int>[];
  int? buka;
  var sudahJual = false;
  for (var i = mulaiTerkuat; i < n; i++) {
    if (buka != null) {
      // ST5: SELL pertama sesudah BUY. ST8: BUY selesai di tren patah.
      if (jual[i] && !sudahJual) {
        sudahJual = true;
        sell.add(i);
      }
      if (patah[i]) {
        trenPatah.add(i);
        buka = null;
      }
    } else if ((pemicuSaatMuncul[i] || (pemicuLanjut[i] && layak[i])) &&
        ramai(i) &&
        c[i] >= 100 &&
        !patah[i]) {
      buy.add((
        indeks: i,
        sebab: pemicuVolume[i]
            ? SebabBuy.volume
            : pemicuTembus[i]
            ? SebabBuy.tembus
            : SebabBuy.lanjut,
      ));
      buka = i;
      sudahJual = false;
    }
  }

  return HasilSahamTerkuat(
    bar: bar,
    dibuang: dibuang,
    aktif: aktif,
    mulai: {for (final e in aktif.entries) e.key: muncul(e.value)},
    buy: buy,
    sell: sell.toList()..sort(),
    trenPatah: trenPatah,
    buka: buka,
    trenNaik: trenNaik,
    terkuat: terkuat,
    peringkatAda: rk.any((x) => x != null),
  );
}
