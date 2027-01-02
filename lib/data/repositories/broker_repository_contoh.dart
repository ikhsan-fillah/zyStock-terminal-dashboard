import '../../core/broker/flow/seri_flow.dart';
import '../../core/broker/keadaan_broker.dart';
import '../../core/data_contoh/bar_contoh.dart';
import '../../core/idx/kode_saham.dart';
import '../models/broker_models.dart';
import 'broker_repository.dart';
import 'harga_repository_contoh.dart';

/// Jumlah broker per sisi pada data contoh.
const int jumlahBrokerContoh = 10;

/// Jumlah hari seri net pada data contoh.
const int jumlahHariNetContoh = 10;

/// Kode broker untuk data contoh (BUKAN data nyata; hanya kode pengisi).
const List<String> kodeBrokerContoh = [
  'YP', 'PD', 'CC', 'NI', 'OD', 'KZ', 'AK', 'BK', 'CS', 'DB', //
];

/// Subset kode contoh yang ditandai asing (hanya untuk tampilan contoh;
/// definisi "asing" yang sebenarnya belum diputuskan, Q5).
const Set<String> brokerAsingContoh = {'KZ', 'AK', 'BK', 'CS', 'DB'};

/// Implementasi contoh [BrokerRepository]: data deterministik tanpa jaringan,
/// BUKAN data pasar. [keadaan] memilih bentuk data (untuk pemilih keadaan
/// debug): lengkap, sebagian (7 dari 10 broker, satu hari hilang, dua hari
/// tidak lengkap), basi (tertinggal 3 hari bursa), kosong dan bukan
/// watchlist (tidak ada data, null).
///
/// "Net semua" dan "net asing" di sini dibuat oleh generator ini sebagai
/// pengganti fungsi Python milik Ikhsan (Q5); angkanya BUKAN hasil rumus
/// nyata. Rekonsiliasi beli = jual mengacu pada total seluruh pasar sebelum
/// dipotong 10 besar, jadi tidak harus sama dengan net 10 besar yang tampil.
class BrokerRepositoryContoh implements BrokerRepository {
  /// Membuat repositori contoh dengan [keadaan] data.
  const BrokerRepositoryContoh({this.keadaan = KeadaanBroker.lengkap});

  /// Bentuk data yang dihasilkan.
  final KeadaanBroker keadaan;

  static bool _punyaData(String ticker) =>
      !isIndeks(ticker) &&
      ticker != kodeTanpaDataContoh &&
      ticker != kodeBaruContoh;

  static double _u(int seed, int i, int garam) =>
      ((seed + i * 7919 + garam * 104729) % 1000) / 1000;

  /// Net harian per broker contoh, deterministik per kode. Keadaan sebagian:
  /// satu hari tidak tertangkap dan satu hari barisnya kurang. Basi: tiga
  /// hari terbaru tidak tertangkap.
  @override
  Future<List<HariFlow>?> seriFlow(
    String ticker, {
    int jumlahHari = 15,
  }) async {
    if (!_punyaData(ticker) ||
        keadaan == KeadaanBroker.kosong ||
        keadaan == KeadaanBroker.bukanWatchlist) {
      return null;
    }
    final bar = buatBarContoh(ticker, jumlah: jumlahHari);
    final seed = seedDariKode(ticker);
    final n = bar.length;
    final sebagian = keadaan == KeadaanBroker.sebagian;
    final akhir = keadaan == KeadaanBroker.basi ? n - 3 : n;
    final hasil = <HariFlow>[];
    for (var i = 0; i < akhir; i++) {
      if (sebagian && i == n - 6) continue;
      final kurang = sebagian && i == n - 3;
      hasil.add(
        HariFlow(
          tanggal: bar[i].tanggal,
          lengkap: !kurang,
          net: {
            for (var b = 0; b < kodeBrokerContoh.length; b++)
              if (!kurang || b < 7)
                kodeBrokerContoh[b]:
                    ((_u(seed, i, b + 11) - 0.5) * 3000 +
                            (_u(seed, b, 31) - 0.5) * 2000)
                        .roundToDouble(),
          },
        ),
      );
    }
    return hasil;
  }

  @override
  Future<BrokerRingkasan?> ringkasan(
    String ticker, {
    DateTime? tanggal,
    String rentang = 'Latest',
    String investor = 'all',
  }) async {
    // Data contoh hanya punya satu hari; rentang lain kosong ("-"). Investor
    // Foreign memakai data yang sama (baris contoh sudah bertanda asing).
    if (rentang != 'Latest') return null;
    if (!_punyaData(ticker)) return null;
    if (keadaan == KeadaanBroker.kosong ||
        keadaan == KeadaanBroker.bukanWatchlist) {
      return null;
    }
    final bar = buatBarContoh(ticker, jumlah: 20);
    final tertinggal = keadaan == KeadaanBroker.basi ? 3 : 0;
    final akhir = bar.length - 1 - tertinggal;
    final tgl = tanggal ?? bar[akhir].tanggal;
    final harga = bar[akhir].close;
    final seed = seedDariKode(ticker);
    final sebagian = keadaan == KeadaanBroker.sebagian;

    BrokerRow baris(int i, SisiBroker sisi) {
      final kode = sisi == SisiBroker.beli
          ? kodeBrokerContoh[i]
          : kodeBrokerContoh[jumlahBrokerContoh - 1 - i];
      final terbaca = !sebagian || i < 7;
      final salt = sisi == SisiBroker.beli ? 1 : 2;
      final lot = terbaca ? (500 + 4000 * _u(seed, i, salt)).roundToDouble() : null;
      final rata = terbaca
          ? (harga * (1 + (_u(seed, i, salt + 5) - 0.5) * 0.01)).roundToDouble()
          : null;
      return BrokerRow(
        kodeBroker: kode,
        sisi: sisi,
        tanggal: tgl,
        lot: lot,
        // Data contoh: nilai = lot x 100 lembar x rata-rata (hanya untuk mode sample).
        nilaiIdr: lot == null || rata == null ? null : lot * 100 * rata,
        rataRataHarga: rata,
        asing: brokerAsingContoh.contains(kode),
      );
    }

    final beli = [for (var i = 0; i < jumlahBrokerContoh; i++) baris(i, SisiBroker.beli)];
    final jual = [for (var i = 0; i < jumlahBrokerContoh; i++) baris(i, SisiBroker.jual)];

    double jumlah(List<BrokerRow> r, {bool hanyaAsing = false}) => r
        .where((e) => !hanyaAsing || e.asing == true)
        .fold(0.0, (a, e) => a + (e.lot ?? 0));

    final netSemua = jumlah(beli) - jumlah(jual);
    final netAsing = jumlah(beli, hanyaAsing: true) - jumlah(jual, hanyaAsing: true);

    // Seri net: sepuluh hari bursa yang berakhir di tanggal data.
    final tanggalSeri = [
      for (var k = akhir - jumlahHariNetContoh + 1; k <= akhir; k++) bar[k].tanggal,
    ];
    final net10 = <NetHarianBroker>[];
    for (var k = 0; k < tanggalSeri.length; k++) {
      final terakhir = k == tanggalSeri.length - 1;
      if (sebagian && k == 4) continue; // hari tanpa data (bukan net 0)
      net10.add(NetHarianBroker(
        tanggal: tanggalSeri[k],
        netSemuaLot: terakhir ? netSemua : ((_u(seed, k, 3) - 0.45) * 8000).roundToDouble(),
        netAsingLot: terakhir ? netAsing : ((_u(seed, k, 4) - 0.5) * 3000).roundToDouble(),
        lengkap: !(sebagian && (k == 7 || k == 8)),
      ));
    }

    return BrokerRingkasan(
      ticker: ticker,
      tanggal: tgl,
      beli: beli,
      jual: jual,
      netSemuaLot: netSemua,
      netAsingLot: netAsing,
      kualitas: KualitasBroker(
        brokerTerbaca: sebagian ? 7 : jumlahBrokerContoh,
        brokerTotal: jumlahBrokerContoh,
        selisihBeliJualPersen: switch (keadaan) {
          KeadaanBroker.lengkap => 0.0,
          KeadaanBroker.basi => 2.1,
          _ => null,
        },
        netAsingTerbaca: true,
      ),
      net10: net10,
    );
  }
}
