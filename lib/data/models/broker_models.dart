/// Bentuk data broker yang dibutuhkan UI.
///
/// USULAN sampai Q5 dijawab (dari mana "net semua" dan "net asing", dan
/// definisi "asing"). Tabel `broker_daily`, `broker_range_snapshot`, dan
/// `foreign_panel_daily` kosong sejak 18 Nov 2026. Satu-satunya pemetaan
/// kolom adalah `broker_daily` (Lampiran B.6). Rumus "net semua" dari fungsi
/// Python milik pengguna: aplikasi hanya menampilkan, tidak menghitung.
library;

import 'json_helper.dart';

/// Sisi transaksi broker.
enum SisiBroker {
  /// Beli.
  beli,

  /// Jual.
  jual,
}

/// Satu baris broker pada satu sisi (USULAN, Q5).
class BrokerRow {
  /// Membuat baris broker.
  const BrokerRow({
    required this.kodeBroker,
    required this.sisi,
    required this.tanggal,
    this.lot,
    this.nilaiIdr,
    this.rataRataHarga,
    this.asing,
  });

  /// Membaca baris `broker_daily` (Lampiran B.6): `broker_code`, `side`
  /// (`buy`|`sell`), `trade_date`, `lot`, `value_idr`, `avg_price`. Kolom
  /// `asing` TIDAK ada di tabel itu, jadi null (definisi "asing" belum
  /// diputuskan, Q5). Wajib: `broker_code`, `side`, `trade_date`.
  factory BrokerRow.fromBrokerDaily(Map<String, dynamic> json) {
    final p = PembacaJson(tabelBrokerDaily, json);
    final side = p.teks('side').trim();
    return BrokerRow(
      kodeBroker: p.teks('broker_code'),
      sisi: switch (side) {
        'buy' => SisiBroker.beli,
        'sell' => SisiBroker.jual,
        _ => throw const ParsingGalat(tabelBrokerDaily, 'side', 'nilai tidak dikenal'),
      },
      tanggal: p.tanggal('trade_date'),
      lot: p.desimalOpsional('lot'),
      nilaiIdr: p.desimalOpsional('value_idr'),
      rataRataHarga: p.desimalOpsional('avg_price'),
    );
  }

  /// Membaca baris `broker_summary_row` (skema baru, dicek SELECT baca-saja
  /// 22 Nov 2026): `broker_code`, `side` (`buy`|`sell`), `lot`, `value_idr`,
  /// `avg_price`. Tanggal tidak ada di baris; ia berasal dari `range_end`
  /// batas (`broker_capture_batch`), jadi dikirim lewat [tanggal]. Penanda
  /// asing tidak ada (Q5): null.
  ///
  /// [asing]: batch investor `foreign` hanya berisi broker asing, jadi
  /// pemanggil mengisi `true` untuk baris dari batch itu; batch `all` tidak
  /// membawa penanda (null, Q5).
  factory BrokerRow.fromSummaryRow(
    Map<String, dynamic> json, {
    required DateTime tanggal,
    bool? asing,
  }) {
    final p = PembacaJson(tabelSummaryRow, json);
    final side = p.teks('side').trim();
    return BrokerRow(
      kodeBroker: p.teks('broker_code'),
      sisi: switch (side) {
        'buy' => SisiBroker.beli,
        'sell' => SisiBroker.jual,
        _ => throw const ParsingGalat(tabelSummaryRow, 'side', 'nilai tidak dikenal'),
      },
      tanggal: tanggal,
      lot: p.desimalOpsional('lot'),
      nilaiIdr: p.desimalOpsional('value_idr'),
      rataRataHarga: p.desimalOpsional('avg_price'),
      asing: asing,
    );
  }

  /// Nama tabel `broker_summary_row`.
  static const String tabelSummaryRow = 'broker_summary_row';

  /// Kolom `broker_summary_row` untuk `select(...)`, satu per satu.
  static const String kolomSelectSummaryRow =
      'broker_code, side, rank_in_side, lot, value_idr, avg_price';

  /// Nama tabel `broker_daily`.
  static const String tabelBrokerDaily = 'broker_daily';

  /// Kolom `broker_daily` untuk `select(...)`, satu per satu (Lampiran B.6).
  static const String kolomSelectBrokerDaily =
      'ticker, trade_date, broker_code, side, rank_in_side, value_idr, lot, '
      'avg_price, captured_at';

  /// Kode broker.
  final String kodeBroker;

  /// Beli atau jual.
  final SisiBroker sisi;

  /// Tanggal bursa.
  final DateTime tanggal;

  /// Volume dalam lot. Null = broker belum terbaca (tampil "-", bukan 0).
  final double? lot;

  /// Nilai dalam rupiah.
  final double? nilaiIdr;

  /// Harga rata-rata.
  final double? rataRataHarga;

  /// Apakah broker asing. Null = tidak diketahui (Q5).
  final bool? asing;
}

/// Kualitas data broker. Tiga cek ini USULAN (belum diputuskan Ikhsan);
/// semua nilai boleh null bila datanya tidak ada.
class KualitasBroker {
  /// Membuat kualitas.
  const KualitasBroker({
    this.brokerTerbaca,
    this.brokerTotal,
    this.selisihBeliJualPersen,
    this.netAsingTerbaca,
  });

  /// Jumlah broker yang barisnya terbaca.
  final int? brokerTerbaca;

  /// Jumlah broker yang seharusnya ada.
  final int? brokerTotal;

  /// Selisih total beli dan total jual dalam persen (0 = sama).
  final double? selisihBeliJualPersen;

  /// Apakah net asing terbaca.
  final bool? netAsingTerbaca;
}

/// Net satu hari bursa pada seri 10 hari (nilai dari fungsi Python, bukan
/// hitungan aplikasi).
class NetHarianBroker {
  /// Membuat net harian.
  const NetHarianBroker({
    required this.tanggal,
    this.netSemuaLot,
    this.netAsingLot,
    this.lengkap = true,
    this.janggal = false,
    this.asingJanggal = false,
    this.netBigPct,
    this.netRitelPct,
    this.hurufBig,
    this.hurufRitel,
  });

  /// Tanggal bursa.
  final DateTime tanggal;

  /// Net kelompok BIG hari itu, persen dari total transaksi (server,
  /// `v_broker_net_harian.net_big_pct`; USULAN thread ML, belum divalidasi).
  /// Null = tidak ada data (bukan 0).
  final double? netBigPct;

  /// Net kelompok RITEL hari itu, persen (sama seperti [netBigPct]).
  final double? netRitelPct;

  /// Huruf BIG hari itu: `A` net beli, `D` net jual; null bila tidak ada.
  final String? hurufBig;

  /// Huruf RITEL hari itu: `A` atau `D`; null bila tidak ada.
  final String? hurufRitel;

  /// Salinan dengan net kelompok diisi.
  NetHarianBroker denganKelompok({
    double? netBigPct,
    double? netRitelPct,
    String? hurufBig,
    String? hurufRitel,
  }) => NetHarianBroker(
    tanggal: tanggal,
    netSemuaLot: netSemuaLot,
    netAsingLot: netAsingLot,
    lengkap: lengkap,
    janggal: janggal,
    asingJanggal: asingJanggal,
    netBigPct: netBigPct,
    netRitelPct: netRitelPct,
    hurufBig: hurufBig,
    hurufRitel: hurufRitel,
  );

  /// Batch net semua hari ini berkualitas `janggal`: tidak dihitung, jadi
  /// [netSemuaLot] null dan grafik menandainya ✕ (bukan ○ bolong).
  final bool janggal;

  /// Sama seperti [janggal] untuk batch net asing (investor `foreign`).
  final bool asingJanggal;

  /// Net semua broker (lot), null bila belum terbaca.
  final double? netSemuaLot;

  /// Net broker asing (lot), null bila belum terbaca.
  final double? netAsingLot;

  /// Apakah datanya lengkap. Hari tidak lengkap digambar batang outline,
  /// bukan net 0.
  final bool lengkap;
}

/// Ringkasan broker satu saham pada satu tanggal (USULAN, Q5).
class BrokerRingkasan {
  /// Membuat ringkasan.
  const BrokerRingkasan({
    required this.ticker,
    required this.tanggal,
    required this.beli,
    required this.jual,
    this.tanggalMulai,
    this.netSemuaLot,
    this.netAsingLot,
    this.kualitas = const KualitasBroker(),
    this.net10 = const [],
  });

  /// Kode saham.
  final String ticker;

  /// Tanggal bursa. Untuk rentang 7D, 1M, 3M ini adalah akhir rentang
  /// (`range_end`).
  final DateTime tanggal;

  /// Awal rentang (`range_start`). Null bila tidak diketahui; untuk Latest
  /// sama dengan [tanggal].
  final DateTime? tanggalMulai;

  /// Sisi beli.
  final List<BrokerRow> beli;

  /// Sisi jual.
  final List<BrokerRow> jual;

  /// Net semua broker (beli - jual), lot. Null bila belum terbaca.
  final double? netSemuaLot;

  /// Net broker asing, lot. Null = "Net asing belum ada".
  final double? netAsingLot;

  /// Tiga cek kualitas (USULAN).
  final KualitasBroker kualitas;

  /// Net 10 hari bursa terakhir yang ADA datanya. Hari yang tidak ada di
  /// daftar ini = tidak ada data (bukan net 0).
  final List<NetHarianBroker> net10;
}
