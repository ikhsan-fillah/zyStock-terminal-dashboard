/// Generator data harga contoh yang DETERMINISTIK per kode saham, untuk mode
/// sample dan uji. Bukan data pasar: tidak ada hubungannya dengan harga
/// sebenarnya.
///
/// Berita, analisa swing, dan broker contoh dibuat di tahap masing-masing.
library;

import 'dart:math' as math;

import '../idx/kode_saham.dart';
import '../idx/tick_size.dart';

/// Satu bar harian contoh. `volume` dalam LEMBAR (1 lot = 100 lembar), sama
/// dengan `price_history.volume`.
class BarContoh {
  /// Membuat bar.
  const BarContoh({
    required this.tanggal,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    required this.volume,
  });

  /// Tanggal kalender bar (UTC, tanpa jam).
  final DateTime tanggal;

  /// Harga buka.
  final double open;

  /// Harga tertinggi.
  final double high;

  /// Harga terendah.
  final double low;

  /// Harga tutup.
  final double close;

  /// Volume dalam lembar.
  final int volume;
}

/// Tanggal akhir tetap untuk data contoh (Selasa 17 Nov 2026), BUKAN jam
/// komputer, supaya hasil sama di mana pun dan kapan pun.
final DateTime tanggalAkhirContoh = DateTime.utc(2026, 11, 17);

/// Jumlah bar bawaan (kira-kira 5 tahun hari bursa).
const int jumlahBarContoh = 1300;

/// Benih 32-bit dari [kode] memakai FNV-1a. Sengaja bukan `String.hashCode`
/// karena nilainya tidak dijamin sama antarversi Dart.
int seedDariKode(String kode) {
  var h = 0x811C9DC5;
  for (final unit in kode.trim().toUpperCase().codeUnits) {
    h ^= unit;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

/// Pembangkit acak mulberry32 buatan sendiri (deterministik lintas versi
/// Dart, tidak seperti `Random(seed)`). Mengandalkan int 64-bit (VM desktop).
class _Acak {
  _Acak(int seed) : _s = seed & 0xFFFFFFFF;

  int _s;

  int _next32() {
    _s = (_s + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _s;
    t = ((t ^ (t >> 15)) * (t | 1)) & 0xFFFFFFFF;
    t = (t ^ ((t + (((t ^ (t >> 7)) * (t | 61)) & 0xFFFFFFFF)) & 0xFFFFFFFF)) &
        0xFFFFFFFF;
    return (t ^ (t >> 14)) & 0xFFFFFFFF;
  }

  /// Seragam di [0, 1).
  double seragam() => _next32() / 4294967296.0;

  /// Mendekati normal baku (jumlah 4 seragam, dinormalkan).
  double normal() {
    final jumlah = seragam() + seragam() + seragam() + seragam();
    return (jumlah - 2) / math.sqrt(4 / 12);
  }
}

/// Membuat [jumlah] bar harian contoh untuk [kode], berurutan dari TERLAMA ke
/// TERBARU. Bar terakhir bertanggal [akhir] (bawaan [tanggalAkhirContoh]);
/// tanggal mundur melewati hari kerja saja. Kalender libur bursa tidak
/// dimodelkan. Kode yang sama menghasilkan deret yang sama persis.
///
/// Saham: semua harga kelipatan tick ([bulatkanKeTick]), minimal 50, dan
/// `low <= open, close <= high`. Indeks (kode berawalan "^"): 2 desimal.
List<BarContoh> buatBarContoh(
  String kode, {
  int jumlah = jumlahBarContoh,
  DateTime? akhir,
}) {
  final acak = _Acak(seedDariKode(kode));
  final indeks = isIndeks(kode);

  final sigma = 0.012 + 0.014 * acak.seragam();
  final drift = 0.0003 * (acak.seragam() - 0.4);
  final dasarVolume = 1e6 * (1 + 199 * acak.seragam());
  var tutupLaten =
      indeks ? 3000 + 5000 * acak.seragam() : 100 + 8900 * acak.seragam();

  double bulatkan(double x) {
    if (indeks) return (x * 100).round() / 100;
    return (bulatkanKeTick(math.max(x, 50)) ?? 50).toDouble();
  }

  final tanggal = _hariKerjaMundur(akhir ?? tanggalAkhirContoh, jumlah);
  final hasil = <BarContoh>[];
  for (var i = 0; i < jumlah; i++) {
    final bukaLaten = tutupLaten * math.exp(0.003 * acak.normal());
    final ret = drift + sigma * acak.normal();
    final baru = math.max(bukaLaten * math.exp(ret), indeks ? 1.0 : 50.0);
    final atasLaten =
        math.max(bukaLaten, baru) * (1 + 0.5 * sigma * acak.normal().abs());
    final bawahLaten =
        math.min(bukaLaten, baru) * (1 - 0.5 * sigma * acak.normal().abs());

    final open = bulatkan(bukaLaten);
    final close = bulatkan(baru);
    final high = math.max(bulatkan(atasLaten), math.max(open, close));
    final low = math.min(bulatkan(bawahLaten), math.min(open, close));

    final lonjakan = 1 + 20 * ret.abs();
    final lembar = dasarVolume * math.exp(0.5 * acak.normal()) * lonjakan;
    final volume = math.max(100, (lembar / 100).round() * 100);

    hasil.add(BarContoh(
      tanggal: tanggal[i],
      open: open,
      high: high,
      low: low,
      close: close,
      volume: volume,
    ));
    tutupLaten = baru;
  }
  return hasil;
}

/// [jumlah] hari kerja berakhir di [akhir] (atau Jumat sebelumnya bila
/// [akhir] akhir pekan), urut menaik.
List<DateTime> _hariKerjaMundur(DateTime akhir, int jumlah) {
  var t = DateTime.utc(akhir.year, akhir.month, akhir.day);
  final hasil = <DateTime>[];
  while (hasil.length < jumlah) {
    if (t.weekday <= DateTime.friday) hasil.add(t);
    t = t.subtract(const Duration(days: 1));
  }
  return hasil.reversed.toList();
}
