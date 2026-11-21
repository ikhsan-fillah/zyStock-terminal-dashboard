/// Bentuk data broker yang dibutuhkan UI.
///
/// Sumber live (Fase 2, 22 Nov 2026): `broker_capture_batch` dan
/// `broker_summary_row`. "Asing" = bacaan terminal dengan filter Foreign
/// (investor `foreign`), BUKAN klasifikasi broker. Net Volume diambil dari
/// kotak ringkasan terminal yang disimpan di `summary`; aplikasi hanya
/// menampilkan, tidak menghitung. Tabel lama `broker_daily` tidak dipakai lagi
/// (tetap ada untuk mode contoh dan uji).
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
    this.nilaiPerkiraan = false,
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

  /// Membaca baris `broker_summary_row` (Fase 2). [tanggal] berasal dari
  /// batch induknya (`range_start` batch Latest). `avg_price` per LEMBAR.
  /// Wajib: `broker_code`, `side`, `lot`, `value_idr`.
  factory BrokerRow.fromSummaryRow(Map<String, dynamic> json, DateTime tanggal) {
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
      lot: p.desimal('lot'),
      nilaiIdr: p.desimal('value_idr'),
      rataRataHarga: p.desimalOpsional('avg_price'),
      nilaiPerkiraan: p.boolOpsional('value_is_approx') ?? false,
    );
  }

  /// Nama tabel `broker_summary_row`.
  static const String tabelSummaryRow = 'broker_summary_row';

  /// Kolom `broker_summary_row` untuk `select(...)`, satu per satu.
  static const String kolomSelectSummaryRow =
      'batch_id, broker_code, side, rank_in_side, lot, value_idr, avg_price, '
      'value_is_approx';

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

  /// Apakah broker asing. Null = tidak diketahui (Q5). Data live tidak
  /// memakainya: asing = bacaan investor `foreign`.
  final bool? asing;

  /// Nilai berasal dari label pembulatan terminal (mis. "16.0 B"), jadi
  /// hanya perkiraan.
  final bool nilaiPerkiraan;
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
    this.mutu,
    this.catatanMutu,
  });

  /// Kualitas batch menurut server: `ok`, `perlu_cek`, atau `janggal`. Null =
  /// tidak diketahui (mode contoh).
  final String? mutu;

  /// Alasan bila [mutu] bukan `ok`.
  final String? catatanMutu;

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
  });

  /// Tanggal bursa.
  final DateTime tanggal;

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
    this.netSemuaLot,
    this.netAsingLot,
    this.kualitas = const KualitasBroker(),
    this.net10 = const [],
    this.beliAsing,
    this.jualAsing,
    this.sumber,
    this.dibacaPada,
  });

  /// Kode saham.
  final String ticker;

  /// Tanggal bursa.
  final DateTime tanggal;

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

  /// Sisi beli bacaan investor Foreign. Null = bacaan Foreign belum ada
  /// (bukan "tidak ada broker asing").
  final List<BrokerRow>? beliAsing;

  /// Sisi jual bacaan investor Foreign. Null = bacaan Foreign belum ada.
  final List<BrokerRow>? jualAsing;

  /// Sumber bacaan (mis. `stockbit_terminal`). Null = tidak diketahui.
  final String? sumber;

  /// Waktu bacaan diambil (`captured_at`). Null = tidak diketahui.
  final DateTime? dibacaPada;

  /// Net 10 hari bursa terakhir yang ADA datanya. Hari yang tidak ada di
  /// daftar ini = tidak ada data (bukan net 0).
  final List<NetHarianBroker> net10;
}
