/// Daftar pasar global tab IHSG (N10). Tanpa Flutter.
///
/// Hanya simbol yang SUDAH di-ingest (docs/kontrak-data.md bagian 1, F4).
/// Nasdaq, Nikkei, Straits Times, dan WTI belum ada (S7), jadi tidak
/// ditampilkan; tidak ada baris karangan.
library;

import '../../data/models/price_bar.dart';

/// Satu baris pasar global: simbol Yahoo dan nama tampilan.
typedef SimbolGlobal = ({String simbol, String nama});

/// Simbol makro yang sudah di-ingest, kecuali `^JKSE` (IHSG sudah jadi hero).
const List<SimbolGlobal> daftarPasarGlobal = [
  (simbol: '^GSPC', nama: 'S&P 500'),
  (simbol: '^HSI', nama: 'Hang Seng'),
  (simbol: 'EIDO', nama: 'ETF Indonesia (EIDO)'),
  (simbol: 'EEM', nama: 'ETF negara berkembang (EEM)'),
  (simbol: '^VIX', nama: 'VIX'),
  (simbol: '^TNX', nama: 'Imbal hasil UST 10T (^TNX)'),
  (simbol: 'DX-Y.NYB', nama: 'Indeks dolar'),
  (simbol: 'IDR=X', nama: 'USD/IDR'),
  (simbol: 'GC=F', nama: 'Emas (GC=F)'),
  // VERIFIKASI (F4): BZ=F pada Yahoo umumnya kontrak Brent.
  (simbol: 'BZ=F', nama: 'Minyak (BZ=F)'),
];

/// Hasil satu baris pasar global. Nilai null = tidak ada data (ditulis "-").
class BarisGlobal {
  /// Membuat baris.
  const BarisGlobal({
    required this.simbol,
    this.tutup,
    this.ubahPct,
    this.tanggal,
  });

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

/// Membentuk [BarisGlobal] dari bar [bar] (urut naik, terlama dulu).
BarisGlobal barisGlobalDariBar(SimbolGlobal simbol, List<PriceBar> bar) {
  if (bar.isEmpty) return BarisGlobal(simbol: simbol);
  final akhir = bar.last;
  final tutup = akhir.close;
  double? ubah;
  if (bar.length >= 2 && tutup != null) {
    final sebelum = bar[bar.length - 2].close;
    if (sebelum != null && sebelum != 0) {
      ubah = (tutup - sebelum) / sebelum * 100;
    }
  }
  return BarisGlobal(
    simbol: simbol,
    tutup: tutup,
    ubahPct: ubah,
    tanggal: akhir.tradeDate,
  );
}
