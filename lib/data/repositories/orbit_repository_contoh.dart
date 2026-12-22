import '../../core/broker/kategori_broker.dart';
import '../../core/broker/perhatian.dart';
import '../../core/indikator/indikator.dart';
import '../../core/orbit/orbit_model.dart';
import '../../core/pemindai/sinyal.dart';
import '../models/price_bar.dart';
import 'harga_repository_contoh.dart';
import 'harian_saham_repository_contoh.dart';
import 'orbit_repository.dart';
import 'universe_repository_contoh.dart';

/// Implementasi contoh: 11 hari dihitung dari bar contoh deterministik. Hanya
/// untuk mode sample dan uji; mode live membaca server (K3).
class OrbitRepositoryContoh implements OrbitRepository {
  /// Membuat repositori contoh.
  const OrbitRepositoryContoh();

  static const _harga = HargaRepositoryContoh();

  /// Sektor contoh (tiga dari 11 sektor IDX-IC), hanya untuk mode sample.
  static const List<OrbitSektor> sektorContoh = [
    OrbitSektor(id: 'A', nama: 'Energi', urut: 1),
    OrbitSektor(id: 'B', nama: 'Barang Baku', urut: 2),
    OrbitSektor(id: 'D', nama: 'Barang Konsumen Primer', urut: 4),
    OrbitSektor(id: 'G', nama: 'Keuangan', urut: 7),
    OrbitSektor(id: 'I', nama: 'Teknologi', urut: 9),
    OrbitSektor(id: 'J', nama: 'Infrastruktur', urut: 10),
  ];

  static const Map<String, String> _sektorKode = {
    'AALI': 'D',
    'ADRO': 'A',
    'ANTM': 'B',
    'ASII': 'D',
    'BBCA': 'G',
    'BBRI': 'G',
    'BMRI': 'G',
    'CUAN': 'A',
    'DOOH': 'J',
    'GOTO': 'I',
    'MMIX': 'J',
    'TLKM': 'J',
    'UNVR': 'D',
  };

  /// Jendela 11 hari untuk [kode] dari [bar] (terlama dulu). Hanya bar dengan
  /// OHLC lengkap dipakai. [kategoriHariIni] ikut jadi alasan broker pada
  /// hari ke-0 (seperti server, hanya hari terbaru).
  static OrbitSaham dariBar(
    String kode,
    List<PriceBar> bar, {
    required String? sektorId,
    bool adaB = false,
    HitungKategori? kategoriHariIni,
  }) {
    final lengkap = [
      for (final b in bar)
        if (b.lengkap) b,
    ];
    final hari = List<OrbitHari?>.filled(jumlahHariOrbit, null);
    if (lengkap.isNotEmpty) {
      final tutup = [for (final b in lengkap) b.close!];
      final volume = [for (final b in lengkap) (b.volume ?? 0).toDouble()];
      final ma20 = sma(tutup, 20);
      final ma50 = sma(tutup, 50);
      final st = stochRsi(tutup);
      final m = macd(tutup);
      final vr = volumeVsRataRata(volume);
      final n = tutup.length;
      for (var k = 0; k < jumlahHariOrbit; k++) {
        final i = n - 1 - k;
        if (i < 0) break;
        final ubah = i >= 1 && tutup[i - 1] != 0
            ? (tutup[i] - tutup[i - 1]) / tutup[i - 1] * 100
            : null;
        double? vs(double? ma) =>
            ma == null || ma == 0 ? null : (tutup[i] - ma) / ma * 100;
        final kat = k == 0 ? kategoriHariIni?.call() : null;
        hari[k] = OrbitHari(
          tanggal: lengkap[i].tradeDate,
          tutup: tutup[i],
          ubahPct: ubah,
          ma20: ma20[i],
          ma50: ma50[i],
          vsMa20Pct: vs(ma20[i]),
          vsMa50Pct: vs(ma50[i]),
          stochK: st.k[i],
          stochD: st.d[i],
          volRasio: vr[i],
          alasan: alasanPerhatian(
            kategori: kat,
            stochK: st.k[i],
            ubahPct: ubah,
          ),
          sinyal: hitungSinyalContoh(
            tutup: tutup[i],
            ma20: ma20[i],
            ma50: ma50[i],
            stochK: st.k[i],
            stochD: st.d[i],
            macd: m.garis[i],
            macdSinyal: m.sinyal[i],
            volumeRasio: vr[i],
            ubahPct: ubah,
          ),
        );
      }
    }
    return OrbitSaham(kode: kode, hari: hari, adaB: adaB, sektorId: sektorId);
  }

  @override
  Future<OrbitSnapshot> baca() async {
    final universe = await const UniverseRepositoryContoh().saham();
    final saham = <OrbitSaham>[];
    for (final u in universe) {
      final bar = await _harga.bar(u.ticker);
      final kat = HarianSahamRepositoryContoh.kategoriContoh[u.ticker];
      saham.add(
        dariBar(
          u.ticker,
          bar,
          sektorId: _sektorKode[u.ticker],
          kategoriHariIni: kat == null ? null : () => kat,
        ),
      );
    }
    final ihsg = await _harga.bar('^JKSE');
    return OrbitSnapshot(
      matahari: dariBar(kodeIhsgOrbit, ihsg, sektorId: null),
      saham: saham,
      sektor: sektorContoh,
    );
  }
}

/// Pemasok kategori broker hari ini untuk data contoh.
typedef HitungKategori = KategoriBroker? Function();
