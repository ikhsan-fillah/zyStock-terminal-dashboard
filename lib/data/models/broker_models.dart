/// Bentuk data broker yang dibutuhkan UI.
///
/// USULAN sampai Q5 dijawab (dari mana "net semua" dan "net asing", dan
/// definisi "asing"). Tabel `broker_daily`, `broker_range_snapshot`, dan
/// `foreign_panel_daily` kosong sejak 18 Nov 2026, jadi tidak ada `fromJson`
/// dan tidak ada pemetaan kolom di sini; hanya implementasi contoh yang
/// mengisinya. Rumus "net semua" dari fungsi Python milik pengguna: aplikasi
/// hanya menampilkan.
library;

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

  /// Kode broker (mis. dari `broker_master.broker_code`).
  final String kodeBroker;

  /// Beli atau jual.
  final SisiBroker sisi;

  /// Tanggal bursa.
  final DateTime tanggal;

  /// Volume dalam lot.
  final double? lot;

  /// Nilai dalam rupiah.
  final double? nilaiIdr;

  /// Harga rata-rata.
  final double? rataRataHarga;

  /// Apakah broker asing. Definisi "asing" belum diputuskan (Q5).
  final bool? asing;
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
}
