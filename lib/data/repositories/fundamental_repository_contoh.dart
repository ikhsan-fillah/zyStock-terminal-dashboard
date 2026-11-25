import '../../core/data_contoh/bar_contoh.dart';
import '../models/fundamental_models.dart';
import 'fundamental_repository.dart';

/// Saham yang punya data fundamental contoh. Selain ini kosong (mis. BBRI).
const Set<String> kodeFundamentalContoh = {'BBCA', 'CUAN', 'MMIX'};

/// CONTOH: data fundamental karangan, deterministik per kode, untuk mode
/// sample dan uji. BUKAN data perusahaan mana pun.
///
/// BBCA lengkap dengan 9 pemegang (daftar perlu digulir), CUAN 3 pemegang
/// dengan dividen nol, MMIX berkualitas sebagian dengan laba negatif dan tanpa
/// dividen.
class FundamentalRepositoryContoh implements FundamentalRepository {
  /// Membuat repositori contoh.
  const FundamentalRepositoryContoh();

  static const _periode = [
    '2024-Q4',
    '2025-Q1',
    '2025-Q2',
    '2025-Q3',
    '2025-Q4',
    '2026-Q1',
    '2026-Q2',
    '2026-Q3',
  ];

  @override
  Future<DataFundamental> baca(String ticker) async {
    if (!kodeFundamentalContoh.contains(ticker)) return DataFundamental.kosong;
    final seed = seedDariKode(ticker);
    double u(int garam) => ((seed + garam * 104729) % 1000) / 1000;

    final rugi = ticker == 'MMIX';
    final sebagian = rugi;
    final kualitas = sebagian ? 'sebagian' : 'lengkap';
    final saham = ((1 + 40 * u(1)) * 1e9).roundToDouble();
    final eps = rugi ? -(1 + 9 * u(2)) : 20 + 200 * u(2);
    final keystats = tanggalAkhirContoh.subtract(const Duration(days: 3));
    final profile = tanggalAkhirContoh.subtract(const Duration(days: 18));
    final bulan = DateTime.utc(2026, 10);

    final kuartal = [
      for (var i = 0; i < _periode.length; i++)
        KuartalLaba(
          periodeKode: _periode[i],
          pendapatan: ((200 + 800 * u(10 + i)) * 1e9).roundToDouble(),
          labaBersih: ((rugi && i.isOdd ? -1 : 1) *
                  (20 + 200 * u(30 + i)) *
                  1e9)
              .roundToDouble(),
          kualitas: kualitas,
          capturedAt: keystats,
        ),
    ];

    final banyak = ticker == 'BBCA' ? 9 : (ticker == 'CUAN' ? 3 : 2);
    final pemegang = [
      for (var i = 0; i < banyak; i++)
        Pemegang(
          nama: 'Contoh ${String.fromCharCode(65 + i)}',
          // Menurun, jumlahnya di bawah 1.
          persen: 0.4 / (i + 1) / (i == 0 ? 1 : 1.5),
          jumlahSaham: (saham * 0.4 / (i + 1)).round(),
          perubahanMom: i == 0 ? 0 : ((u(50 + i) - 0.5) / 100),
          kualitas: kualitas,
        ),
    ];

    return DataFundamental(
      snapshot: FundamentalSnapshot(
        ticker: ticker,
        periodeKode: _periode.last,
        periodeLabel: 'Q3 2026',
        epsTtm: eps,
        nilaiBukuPerSaham: 100 + 900 * u(3),
        dividenTtm: ticker == 'BBCA' ? 5 + 40 * u(4) : (rugi ? null : 0),
        sahamBeredar: saham,
        roeTtm: rugi ? -0.04 : 0.05 + 0.2 * u(5),
        freeFloat: sebagian ? null : 0.2 + 0.4 * u(6),
        der: 0.1 + 1.5 * u(7),
        dividenExDate: ticker == 'BBCA' ? DateTime.utc(2026, 6, 15) : null,
        kualitas: kualitas,
        source: 'contoh',
        capturedAt: keystats,
      ),
      kuartal: kuartal,
      kepemilikan: Kepemilikan(
        ticker: ticker,
        periodeBulan: bulan,
        persenPublik: 0.2 + 0.4 * u(8),
        jumlahPemegang: 1000 + (u(9) * 90000).round(),
        jumlahPemegangPerubahan: ((u(60) - 0.5) * 2000).round(),
        tanggalUpdate: profile,
        kualitas: kualitas,
        source: 'contoh',
        capturedAt: profile,
      ),
      pemegang: pemegang,
    );
  }
}
