/// Indikator teknikal murni di atas deret harga.
///
/// Setiap fungsi mengembalikan daftar SEJAJAR dengan masukan (panjang sama).
/// Bar yang belum cukup data bernilai null, bukan 0 (CLAUDE.md aturan d).
/// Indeks 0 adalah bar TERLAMA; indeks terakhir adalah bar terbaru.
library;

import 'dart:math' as math;

/// Rata-rata bergerak sederhana periode [n]. Nilai pertama ada di indeks
/// n - 1 (rata-rata n bar pertama).
List<double?> sma(List<double> nilai, int n) {
  _wajibPositif(n, 'n');
  final hasil = List<double?>.filled(nilai.length, null);
  // Jumlah jendela dihitung ulang (bukan tambah-kurang bergulir) agar galat
  // pembulatan tidak menumpuk pada deret panjang.
  for (var i = n - 1; i < nilai.length; i++) {
    var jumlah = 0.0;
    for (var j = i - n + 1; j <= i; j++) {
      jumlah += nilai[j];
    }
    hasil[i] = jumlah / n;
  }
  return hasil;
}

/// Rata-rata bergerak eksponensial periode [n], k = 2 / (n + 1).
///
/// BENIH = SMA [n] bar pertama (gaya TA-Lib), ditaruh di indeks n - 1;
/// selanjutnya `ema = nilai * k + emaSebelumnya * (1 - k)`. Sengaja BUKAN
/// "nilai pertama sebagai benih" seperti mockup, karena benih itu membuat
/// bar-bar awal tergantung satu harga acak.
List<double?> ema(List<double> nilai, int n) =>
    _emaDariDeret(List<double?>.of(nilai), n);

/// EMA atas deret yang boleh diawali null (mis. garis MACD). Benih adalah
/// SMA n nilai non-null pertama.
List<double?> _emaDariDeret(List<double?> nilai, int n) {
  _wajibPositif(n, 'n');
  final hasil = List<double?>.filled(nilai.length, null);
  final awal = nilai.indexWhere((e) => e != null);
  if (awal < 0 || nilai.length - awal < n) return hasil;
  final k = 2 / (n + 1);
  var jumlah = 0.0;
  for (var i = awal; i < awal + n; i++) {
    jumlah += nilai[i]!;
  }
  var sebelumnya = jumlah / n;
  hasil[awal + n - 1] = sebelumnya;
  for (var i = awal + n; i < nilai.length; i++) {
    sebelumnya = nilai[i]! * k + sebelumnya * (1 - k);
    hasil[i] = sebelumnya;
  }
  return hasil;
}

/// RSI Wilder periode [n] (bawaan 14).
///
/// Rata-rata awal untung dan rugi = rata-rata SEDERHANA dari [n] perubahan
/// pertama (hasil pertama di indeks n). Selanjutnya penghalusan Wilder:
/// `rata = (rataSebelumnya * (n - 1) + sekarang) / n`.
///
/// Bila rata-rata untung DAN rugi sama-sama 0 (harga datar) hasilnya null,
/// BUKAN 100: RSI tidak terdefinisi. Bila hanya rugi yang 0, hasilnya 100.
List<double?> rsiWilder(List<double> nilai, [int n = 14]) {
  _wajibPositif(n, 'n');
  final hasil = List<double?>.filled(nilai.length, null);
  if (nilai.length <= n) return hasil;

  var untung = 0.0;
  var rugi = 0.0;
  for (var i = 1; i <= n; i++) {
    final d = nilai[i] - nilai[i - 1];
    if (d > 0) {
      untung += d;
    } else {
      rugi -= d;
    }
  }
  untung /= n;
  rugi /= n;
  hasil[n] = _rsi(untung, rugi);

  for (var i = n + 1; i < nilai.length; i++) {
    final d = nilai[i] - nilai[i - 1];
    untung = (untung * (n - 1) + (d > 0 ? d : 0)) / n;
    rugi = (rugi * (n - 1) + (d < 0 ? -d : 0)) / n;
    hasil[i] = _rsi(untung, rugi);
  }
  return hasil;
}

double? _rsi(double untung, double rugi) {
  if (untung == 0 && rugi == 0) return null;
  if (rugi == 0) return 100;
  return 100 - 100 / (1 + untung / rugi);
}

/// Hasil Stochastic RSI: dua deret sejajar masukan, skala 0 sampai 100.
class StochRsiHasil {
  /// Membuat hasil Stochastic RSI.
  const StochRsiHasil({required this.k, required this.d});

  /// %K: rata-rata sederhana smoothK bar dari StochRSI mentah.
  final List<double?> k;

  /// %D: rata-rata sederhana smoothD bar dari [k].
  final List<double?> d;
}

/// Stochastic RSI ([panjangRsi], [panjangStoch], [smoothK], [smoothD]) =
/// (14, 14, 3, 3), mengikuti indikator bawaan TradingView.
///
/// mentah = 100 * (rsi - rsiTerendah) / (rsiTertinggi - rsiTerendah) atas
/// [panjangStoch] bar RSI terakhir (termasuk bar itu). [StochRsiHasil.k] = SMA
/// [smoothK] dari mentah, [StochRsiHasil.d] = SMA [smoothD] dari k. RSI memakai
/// [rsiWilder].
///
/// Bar yang jendelanya belum penuh, atau jendelanya datar (tertinggi =
/// terendah, pembagian nol), bernilai null, bukan 0; null ikut merambat ke k
/// dan d pada bar yang jendela rata-ratanya memuat null itu.
StochRsiHasil stochRsi(
  List<double> nilai, {
  int panjangRsi = 14,
  int panjangStoch = 14,
  int smoothK = 3,
  int smoothD = 3,
}) {
  _wajibPositif(panjangStoch, 'panjangStoch');
  final rsi = rsiWilder(nilai, panjangRsi);
  final mentah = List<double?>.filled(nilai.length, null);
  for (var i = panjangStoch - 1; i < nilai.length; i++) {
    double? tinggi;
    double? rendah;
    var lengkap = true;
    for (var j = i - panjangStoch + 1; j <= i; j++) {
      final r = rsi[j];
      if (r == null) {
        lengkap = false;
        break;
      }
      tinggi = tinggi == null ? r : math.max(tinggi, r);
      rendah = rendah == null ? r : math.min(rendah, r);
    }
    if (!lengkap || tinggi == null || rendah == null || tinggi == rendah) {
      continue;
    }
    mentah[i] = 100 * (rsi[i]! - rendah) / (tinggi - rendah);
  }
  final k = _smaDariDeret(mentah, smoothK);
  return StochRsiHasil(k: k, d: _smaDariDeret(k, smoothD));
}

/// SMA atas deret yang boleh berisi null; hasil null bila jendela memuat null.
List<double?> _smaDariDeret(List<double?> nilai, int n) {
  _wajibPositif(n, 'n');
  final hasil = List<double?>.filled(nilai.length, null);
  for (var i = n - 1; i < nilai.length; i++) {
    var jumlah = 0.0;
    var lengkap = true;
    for (var j = i - n + 1; j <= i; j++) {
      final v = nilai[j];
      if (v == null) {
        lengkap = false;
        break;
      }
      jumlah += v;
    }
    if (lengkap) hasil[i] = jumlah / n;
  }
  return hasil;
}

/// Hasil MACD: tiga deret sejajar masukan.
class MacdHasil {
  /// Membuat hasil MACD.
  const MacdHasil({
    required this.garis,
    required this.sinyal,
    required this.histogram,
  });

  /// EMA cepat dikurangi EMA lambat.
  final List<double?> garis;

  /// EMA dari [garis].
  final List<double?> sinyal;

  /// [garis] dikurangi [sinyal].
  final List<double?> histogram;
}

/// MACD ([cepat], [lambat], [sinyal]) = (12, 26, 9).
///
/// garis = EMA cepat - EMA lambat (mulai di indeks lambat - 1); sinyal = EMA
/// [sinyal] dari garis, mulai saat garis ada (benih = SMA sinyal nilai garis
/// pertama, jadi hasil pertama di indeks lambat + sinyal - 2); histogram =
/// garis - sinyal.
MacdHasil macd(
  List<double> nilai, {
  int cepat = 12,
  int lambat = 26,
  int sinyal = 9,
}) {
  final emaCepat = ema(nilai, cepat);
  final emaLambat = ema(nilai, lambat);
  final garis = List<double?>.generate(nilai.length, (i) {
    final c = emaCepat[i];
    final l = emaLambat[i];
    return (c == null || l == null) ? null : c - l;
  });
  final garisSinyal = _emaDariDeret(garis, sinyal);
  final histogram = List<double?>.generate(nilai.length, (i) {
    final g = garis[i];
    final s = garisSinyal[i];
    return (g == null || s == null) ? null : g - s;
  });
  return MacdHasil(garis: garis, sinyal: garisSinyal, histogram: histogram);
}

/// ATR Wilder periode [n] (bawaan 14) dari [tinggi], [rendah], [tutup].
/// PUTUSAN Ikhsan 23 Nov 2026 (ATR 14 Wilder); cocok dengan acuan Python di
/// `tool/`. Perbandingan dengan TradingView untuk `^JKSE` belum dilakukan.
///
/// True range bar i (i >= 1) = max(tinggi - rendah, |tinggi - tutupSebelumnya|,
/// |rendah - tutupSebelumnya|). Bar 0 tidak punya tutup sebelumnya, jadi tidak
/// dipakai (gaya TA-Lib). ATR pertama = rata-rata TR bar 1..n, di indeks n;
/// selanjutnya `atr = (atrSebelumnya * (n - 1) + tr) / n`.
List<double?> atrWilder(
  List<double> tinggi,
  List<double> rendah,
  List<double> tutup, [
  int n = 14,
]) {
  _wajibPositif(n, 'n');
  if (tinggi.length != rendah.length || tinggi.length != tutup.length) {
    throw ArgumentError('tinggi, rendah, tutup harus sama panjang');
  }
  final hasil = List<double?>.filled(tutup.length, null);
  if (tutup.length <= n) return hasil;

  double tr(int i) => math.max(
        tinggi[i] - rendah[i],
        math.max(
          (tinggi[i] - tutup[i - 1]).abs(),
          (rendah[i] - tutup[i - 1]).abs(),
        ),
      );

  var jumlah = 0.0;
  for (var i = 1; i <= n; i++) {
    jumlah += tr(i);
  }
  var atr = jumlah / n;
  hasil[n] = atr;
  for (var i = n + 1; i < tutup.length; i++) {
    atr = (atr * (n - 1) + tr(i)) / n;
    hasil[i] = atr;
  }
  return hasil;
}

/// Hasil Bollinger Bands: tiga deret sejajar masukan.
class BollingerHasil {
  /// Membuat hasil Bollinger.
  const BollingerHasil({
    required this.tengah,
    required this.atas,
    required this.bawah,
  });

  /// SMA periode n.
  final List<double?> tengah;

  /// Tengah + k * simpangan baku.
  final List<double?> atas;

  /// Tengah - k * simpangan baku.
  final List<double?> bawah;
}

/// Bollinger Bands ([n], [k]) = (20, 2).
///
/// Simpangan baku yang dipakai adalah simpangan baku POPULASI (dibagi n,
/// bukan n - 1), sesuai definisi asli Bollinger dan TA-Lib. Pilihan ini
/// memberi pita sedikit lebih sempit daripada simpangan baku sampel.
BollingerHasil bollinger(List<double> nilai, {int n = 20, double k = 2}) {
  _wajibPositif(n, 'n');
  final tengah = sma(nilai, n);
  final atas = List<double?>.filled(nilai.length, null);
  final bawah = List<double?>.filled(nilai.length, null);
  for (var i = n - 1; i < nilai.length; i++) {
    final rata = tengah[i]!;
    var jumlahKuadrat = 0.0;
    for (var j = i - n + 1; j <= i; j++) {
      final d = nilai[j] - rata;
      jumlahKuadrat += d * d;
    }
    final sd = math.sqrt(jumlahKuadrat / n);
    atas[i] = rata + k * sd;
    bawah[i] = rata - k * sd;
  }
  return BollingerHasil(tengah: tengah, atas: atas, bawah: bawah);
}

/// Support dan resistance.
typedef SupportResist = ({double? support, double? resist});

/// Support = harga terendah, resist = harga tertinggi dari [n] bar TERAKHIR
/// (bawaan 20, termasuk bar terbaru). Keduanya null bila bar kurang dari [n].
SupportResist supportResist(
  List<double> rendah,
  List<double> tinggi, [
  int n = 20,
]) {
  _wajibPositif(n, 'n');
  if (rendah.length != tinggi.length) {
    throw ArgumentError('rendah dan tinggi harus sama panjang');
  }
  if (rendah.length < n) return (support: null, resist: null);
  final mulai = rendah.length - n;
  return (
    support: rendah.sublist(mulai).reduce(math.min),
    resist: tinggi.sublist(mulai).reduce(math.max),
  );
}

/// Volume tiap bar dibagi rata-rata volume [n] bar terakhir yang BERAKHIR di
/// bar itu (termasuk bar itu sendiri, konsisten dengan [sma]). Mis. 1,32
/// berarti 1,32 kali rata-rata. Null bila bar kurang dari [n] atau rata-ratanya
/// 0 (pembagian tidak bermakna).
///
/// Pilihan "termasuk bar itu sendiri" adalah USULAN; tinjau bila Ikhsan
/// menginginkan rata-rata 20 hari SEBELUMNYA.
List<double?> volumeVsRataRata(List<double> volume, [int n = 20]) {
  final rata = sma(volume, n);
  return List<double?>.generate(volume.length, (i) {
    final r = rata[i];
    return (r == null || r == 0) ? null : volume[i] / r;
  });
}

void _wajibPositif(int n, String nama) {
  if (n < 1) throw ArgumentError.value(n, nama, 'harus >= 1');
}
