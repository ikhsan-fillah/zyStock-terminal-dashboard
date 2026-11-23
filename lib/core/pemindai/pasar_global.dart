/// Daftar pasar global tab IHSG (N10). Tanpa Flutter.
///
/// Hanya simbol yang SUDAH di-ingest (docs/kontrak-data.md bagian 1, F4).
/// `^IXIC`, `^N225`, `^STI`, dan `CL=F` masuk setelah thread ML mengisinya
/// (kontrak PR #3, dicek di `v_price_freshness` 23 Nov 2026, S7 selesai);
/// tidak ada baris karangan.
///
/// Catatan data (thread ML, 23 Nov): bar `^STI` bertanggal 23 Nov adalah bar
/// berjalan (belum final) sampai ditimpa ingest berikutnya, dan `IDR=X` punya
/// sebagian tanggal riwayat mundur satu hari (belum diperbaiki), jadi grafik
/// kurs perlu hati-hati. Tanggal bar selalu tampil di baris.
library;

import '../../data/models/price_bar.dart';

/// Satu baris pasar global: simbol Yahoo dan nama tampilan.
typedef SimbolGlobal = ({String simbol, String nama});

/// Simbol makro yang sudah di-ingest, kecuali `^JKSE` (IHSG sudah jadi hero).
const List<SimbolGlobal> daftarPasarGlobal = [
  (simbol: '^GSPC', nama: 'S&P 500'),
  (simbol: '^IXIC', nama: 'Nasdaq'),
  (simbol: '^N225', nama: 'Nikkei 225'),
  (simbol: '^STI', nama: 'Straits Times'),
  (simbol: '^HSI', nama: 'Hang Seng'),
  (simbol: 'EIDO', nama: 'ETF Indonesia (EIDO)'),
  (simbol: 'EEM', nama: 'ETF negara berkembang (EEM)'),
  (simbol: '^VIX', nama: 'VIX'),
  (simbol: '^TNX', nama: 'Imbal hasil UST 10T (^TNX)'),
  (simbol: 'DX-Y.NYB', nama: 'Indeks dolar'),
  (simbol: 'IDR=X', nama: 'USD/IDR'),
  (simbol: 'GC=F', nama: 'Emas (GC=F)'),
  // VERIFIKASI (F4): BZ=F pada Yahoo umumnya kontrak Brent; CL=F WTI.
  (simbol: 'BZ=F', nama: 'Minyak (BZ=F)'),
  (simbol: 'CL=F', nama: 'Minyak WTI (CL=F)'),
];

/// Banyak bar yang dibaca per simbol untuk sparkline (sekitar sebulan).
const int jumlahBarSparkline = 30;

/// Hasil satu baris pasar global. Nilai null = tidak ada data (ditulis "-").
class BarisGlobal {
  /// Membuat baris.
  const BarisGlobal({
    required this.simbol,
    this.tutup,
    this.ubahPct,
    this.tanggal,
    this.deret = const [],
  });

  /// Close wajar bar terakhir (terlama dulu, paling banyak
  /// [jumlahBarSparkline]) untuk sparkline. Kosong = tidak ada deret ("-").
  final List<double> deret;

  /// Simbol dan nama.
  final SimbolGlobal simbol;

  /// Tutup terakhir.
  final double? tutup;

  /// Ubah terhadap bar sebelumnya, persen. Null bila bar sebelumnya tidak ada
  /// atau nol (tidak bisa dibagi).
  final double? ubahPct;

  /// Tanggal bar terakhir.
  final DateTime? tanggal;
}

/// Close [bar] bila masuk akal, selain itu null ("-"). Close Yahoo kadang
/// salah, mis. `IDR=X` (20 bar di 2026, temuan thread ML 23 Nov): close di
/// luar rentang low sampai high tidak dipakai tanpa pemeriksaan. Bila high
/// atau low tidak ada, pemeriksaan tidak bisa dilakukan dan close dipakai.
double? closeWajar(PriceBar bar) {
  final c = bar.close;
  if (c == null) return null;
  final tinggi = bar.high;
  final rendah = bar.low;
  if (tinggi == null || rendah == null) return c;
  final toleransi = 1e-9 * (tinggi.abs() + rendah.abs());
  return c > tinggi + toleransi || c < rendah - toleransi ? null : c;
}

/// Membentuk [BarisGlobal] dari bar [bar] (urut naik, terlama dulu).
BarisGlobal barisGlobalDariBar(SimbolGlobal simbol, List<PriceBar> bar) {
  if (bar.isEmpty) return BarisGlobal(simbol: simbol);
  final akhir = bar.last;
  final tutup = closeWajar(akhir);
  double? ubah;
  if (bar.length >= 2 && tutup != null) {
    final sebelum = closeWajar(bar[bar.length - 2]);
    if (sebelum != null && sebelum != 0) {
      ubah = (tutup - sebelum) / sebelum * 100;
    }
  }
  final deret = <double>[for (final b in bar) ?closeWajar(b)];
  return BarisGlobal(
    simbol: simbol,
    tutup: tutup,
    ubahPct: ubah,
    tanggal: akhir.tradeDate,
    deret: deret.length > jumlahBarSparkline
        ? deret.sublist(deret.length - jumlahBarSparkline)
        : deret,
  );
}
