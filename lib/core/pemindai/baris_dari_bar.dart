/// Baris Pemindai dari bar harga (hanya untuk data contoh dan uji). Tanpa
/// Flutter.
///
/// Per K3 angka harian saham di mode live dihitung di server dan hanya
/// dibaca app; fungsi ini hanya dipakai repositori contoh (mode sample) dan
/// uji, memakai fungsi indikator yang sama dengan chart.
library;

import '../../data/models/price_bar.dart';
import '../broker/kategori_broker.dart';
import '../format/perubahan.dart';
import '../indikator/indikator.dart';
import '../teknikal/ringkasan_teknikal.dart';
import 'pemindai.dart';
import 'sinyal.dart';

/// Menyusun [BarisPemindai] untuk [kode] dari [bar] (terlama dulu). Bar tanpa
/// OHLC lengkap dibuang. Tanpa bar lengkap: baris hanya berisi kode (semua
/// angka null, ditulis "-"). [kategori] diteruskan apa adanya.
BarisPemindai barisPemindaiDariBar(
  String kode,
  List<PriceBar> bar, {
  KategoriBroker? kategori,
}) {
  final lengkap = [
    for (final b in bar)
      if (b.lengkap) b,
  ];
  if (lengkap.isEmpty) return BarisPemindai(kode: kode, kategori: kategori);
  final tutup = [for (final b in lengkap) b.close!];
  final r = hitungTeknikal(
    tutup: tutup,
    tinggi: [for (final b in lengkap) b.high!],
    rendah: [for (final b in lengkap) b.low!],
    volume: [for (final b in lengkap) volumeBermakna(kode, b.volume)],
  );
  final n = tutup.length;
  double? ubah;
  if (n >= 2 && tutup[n - 2] != 0) {
    ubah = (tutup[n - 1] - tutup[n - 2]) / tutup[n - 2] * 100;
  }
  double? vs(double? ma) => (r.tutup == null || ma == null || ma == 0)
      ? null
      : (r.tutup! - ma) / ma * 100;
  final st = stochRsi(tutup);
  final m = macd(tutup);
  return BarisPemindai(
    kode: kode,
    tanggal: lengkap.last.tradeDate,
    tutup: r.tutup,
    ubahPct: ubah,
    vsMa20Pct: vs(r.ma20),
    vsMa50Pct: vs(r.ma50),
    stochK: st.k.last,
    volumeRasio: r.volumeRasio,
    kategori: kategori,
    sinyal: hitungSinyalContoh(
      tutup: r.tutup,
      ma20: r.ma20,
      ma50: r.ma50,
      stochK: st.k.last,
      stochD: st.d.last,
      macd: m.garis.last,
      macdSinyal: m.sinyal.last,
      volumeRasio: r.volumeRasio,
      ubahPct: ubah,
    ),
  );
}
