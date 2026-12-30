/// Baris indikator BUY SELL: StochRSI dibulatkan (BT3), baris MACD (BS8),
/// Dimainkan (BS9), dan keterangan calon (BS7). Murni Dart. Rumus acuannya
/// `docs/2026-12-29/buy-sell/skrip/acuan.py`.
///
/// Semua masukan bar lengkap (OHLC ada), terlama dulu; semua hasil sejajar.
library;

import '../../data/models/price_bar.dart';
import '../indikator/indikator.dart';
import 'tabel_peluang.dart';

/// Tanggal kalender sebagai angka, supaya zona waktu tidak menggeser hari.
int kunciHari(DateTime t) => t.year * 10000 + t.month * 100 + t.day;

/// %K dan %D yang sudah dibulatkan.
typedef Stoch = ({List<double?> k, List<double?> d});

double? _bulat(double? x) =>
    x == null ? null : double.parse(x.toStringAsFixed(6));

/// BT3. %K dan %D dibulatkan 6 desimal; %D rata-rata 3 bar %K yang sudah
/// dibulatkan.
Stoch stochBulat(List<double> tutup) {
  final k = [for (final x in stochRsi(tutup).k) _bulat(x)];
  return (
    k: k,
    d: [
      for (var i = 0; i < k.length; i++)
        if (i < 2 || k[i] == null || k[i - 1] == null || k[i - 2] == null)
          null
        else
          _bulat((k[i - 2]! + k[i - 1]! + k[i]!) / 3),
    ],
  );
}

double _persentil(List<double> nilai, double p) {
  final x = [...nilai]..sort();
  final q = p * (x.length - 1);
  final a = q.floor();
  final b = a + 1 < x.length ? a + 1 : a;
  return x[a] + (x[b] - x[a]) * (q - a);
}

/// Arti angka hasil [statusMacd].
abstract final class StatusMacd {
  static const int biasa = 0;
  static const int jenuh = 1;
  static const int memudar = 2;
  static const int sideways = 3;
}

/// BS8. Status MACD per bar; urutan menang 2, 1, 3.
List<int> statusMacd(List<double> tutup) {
  final n = tutup.length;
  final h = macd(tutup).histogram;
  final k = stochBulat(tutup).k;
  final hp = [
    for (var i = 0; i < n; i++) h[i] == null ? null : h[i]! / tutup[i],
  ];
  final hasil = List<int>.filled(n, StatusMacd.biasa);
  for (var i = 10; i < n; i++) {
    var terendah = double.infinity;
    var lengkap = true;
    for (var j = i - 9; j <= i; j++) {
      final x = hp[j];
      if (x == null) {
        lengkap = false;
        break;
      }
      if (x < terendah) terendah = x;
    }
    if (!lengkap) continue;
    final sebelum = [
      for (var j = i - 250 < 0 ? 0 : i - 250; j < i; j++) ?hp[j],
    ];
    final dalam = sebelum.length >= 200 && terendah <= _persentil(sebelum, 0.1);
    final negatif = [
      for (final x in sebelum)
        if (x < 0) x,
    ];
    final dangkal = negatif.length >= 60 && terendah > _persentil(negatif, 0.5);
    if (k[i] != null && k[i]! < 20 && dangkal) hasil[i] = StatusMacd.sideways;
    if (dalam && h[i]! < 0) {
      hasil[i] = h[i]! > h[i - 1]! ? StatusMacd.memudar : StatusMacd.jenuh;
    }
  }
  return hasil;
}

/// BS9 (U). Per bar: apakah salah satu dari 20 bar sampai bar itu ramai.
/// Volume yang tidak ada membuat bar itu tidak memenuhi syarat.
List<bool> dimainkan(List<PriceBar> bar) {
  final n = bar.length;
  final tutup = [for (final b in bar) b.close!];
  final atr = atrWilder(
    [for (final b in bar) b.high!],
    [for (final b in bar) b.low!],
    tutup,
  );
  final ramai = List<bool>.filled(n, false);
  for (var i = 65; i < n; i++) {
    var lengkap = true;
    for (var j = i - 64; j <= i; j++) {
      if (bar[j].volume == null) {
        lengkap = false;
        break;
      }
    }
    if (!lengkap) continue;
    var nilai = 0.0;
    for (var j = i - 19; j <= i; j++) {
      nilai += tutup[j] * bar[j].volume!;
    }
    var lama = 0;
    for (var j = i - 64; j <= i - 5; j++) {
      lama += bar[j].volume!;
    }
    var baru = 0;
    for (var j = i - 4; j <= i; j++) {
      baru += bar[j].volume!;
    }
    ramai[i] =
        tutup[i] >= 100 &&
        nilai / 20 >= 20e9 &&
        atr[i]! >= 0.04 * tutup[i] &&
        lama > 0 &&
        baru / 5 >= 1.5 * (lama / 60);
  }
  var terakhir = -20;
  return [
    for (var i = 0; i < n; i++) i - (ramai[i] ? terakhir = i : terakhir) < 20,
  ];
}

/// BS7. Centang keterangan calon. [candle] null untuk SELL (dua centang).
class CekCalon {
  const CekCalon({required this.stoch, required this.macd, this.candle});

  final bool stoch;
  final bool? candle;
  final bool macd;
}

/// BS7. Dihitung dari bar calon [mulai] sampai bar terakhir.
CekCalon cekCalon(List<PriceBar> bar, int mulai, SisiTitik sisi) {
  final n = bar.length;
  final tutup = [for (final b in bar) b.close!];
  final s = stochBulat(tutup);
  final h = macd(tutup).histogram;
  bool ada(int i) =>
      i > 0 &&
      s.k[i] != null &&
      s.d[i] != null &&
      s.k[i - 1] != null &&
      s.d[i - 1] != null;
  Iterable<double> kSampai(int i, int banyak) => [
    for (var j = i - banyak + 1 < 0 ? 0 : i - banyak + 1; j <= i; j++) ?s.k[j],
  ];
  var stoch = false;
  if (sisi == SisiTitik.buy) {
    var candle = false;
    for (var i = mulai; i < n; i++) {
      if (ada(i) &&
          s.k[i]! > s.d[i]! &&
          s.k[i - 1]! <= s.d[i - 1]! &&
          kSampai(i, 4).any((k) => k < 20)) {
        stoch = true;
      }
      final b = bar[i];
      final rentang = b.high! - b.low!;
      if (b.close! > b.open! &&
          rentang > 0 &&
          ((b.close! - b.open!) / rentang >= 0.75 ||
              (b.high! - b.close!) / rentang <= 0.1)) {
        candle = true;
      }
    }
    return CekCalon(
      stoch: stoch,
      candle: candle,
      macd: statusMacd(tutup).skip(mulai).contains(StatusMacd.memudar),
    );
  }
  for (var i = mulai < 1 ? 1 : mulai; i < n; i++) {
    if (ada(i) &&
        s.k[i]! < s.d[i]! &&
        s.k[i - 1]! >= s.d[i - 1]! &&
        kSampai(i, 5).any((k) => k >= 80)) {
      stoch = true;
    }
  }
  final akhir = h.isEmpty ? null : h.last;
  final kemarin = h.length < 2 ? null : h[n - 2];
  return CekCalon(
    stoch: stoch,
    macd: akhir != null && kemarin != null && akhir > 0 && akhir < kemarin,
  );
}
