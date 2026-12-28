/// Bentuk JSON model di cache. Memakai NAMA KOLOM database supaya dibaca ulang
/// oleh parser yang sama dengan data server (tidak ada nama baru).
library;

import '../models/freshness_row.dart';
import '../models/price_bar.dart';
import '../models/swing_analisa.dart';
import '../models/swing_status.dart';
import '../models/watchlist_item.dart';
import '../repositories/swing_repository_live.dart';

String? _tanggal(DateTime? t) => t?.toIso8601String().substring(0, 10);

String? _waktu(DateTime? t) => t?.toIso8601String();

/// Membaca larik objek dengan [satu].
List<T> daftarDariJson<T>(
  Object? data,
  T Function(Map<String, dynamic>) satu,
) => [for (final b in data! as List) satu(Map<String, dynamic>.from(b as Map))];

/// `price_history`.
Map<String, Object?> barKeJson(PriceBar b) => {
  'ticker': b.ticker,
  'trade_date': _tanggal(b.tradeDate),
  'open_price': b.open,
  'high_price': b.high,
  'low_price': b.low,
  'close_price': b.close,
  'volume': b.volume,
  'source': b.source,
  'fetched_at': _waktu(b.fetchedAt),
};

/// `v_price_freshness`.
Map<String, Object?> kesegaranKeJson(FreshnessRow r) => {
  'ticker': r.ticker,
  'is_macro': r.isMacro,
  'last_date': _tanggal(r.lastDate),
  'ref_date': _tanggal(r.refDate),
  'lag_days': r.lagDays,
  'n_bars': r.nBars,
  'status': r.status,
};

/// `watchlist` (tanpa `user_id`, sama seperti yang dibaca).
Map<String, Object?> watchlistKeJson(WatchlistItem w) => {
  'id': w.id,
  'ticker': w.ticker,
  'is_active': w.isActive,
  'note': w.note,
  'created_at': _waktu(w.createdAt),
  'broker_collect': w.brokerCollect,
  'pilihan': w.pilihan,
};

/// `swing_analisa`.
Map<String, Object?> swingKeJson(SwingAnalisa a) => {
  'id': a.id,
  'ticker': a.ticker,
  'tanggal': _tanggal(a.tanggal),
  'bias': switch (a.bias) {
    BiasSwing.naik => 'naik',
    BiasSwing.menungguKonfirmasi => 'menunggu_konfirmasi',
    null => null,
  },
  'arah': switch (a.arah) {
    ArahSwing.naik => 'naik',
    ArahSwing.sideways => 'sideways',
    ArahSwing.turun => 'turun',
    null => null,
  },
  'zona_bawah': a.zonaBawah,
  'zona_atas': a.zonaAtas,
  'sl': a.sl,
  'tp1': a.tp1,
  'tp2': a.tp2,
  'keyakinan': a.keyakinan,
  'argumen': [
    for (final g in a.argumen)
      {
        'sumber': switch (g.sumber) {
          SumberArgumen.teknikal => 'teknikal',
          SumberArgumen.ml => 'ml',
          SumberArgumen.broker => 'broker',
          SumberArgumen.konteks => 'konteks',
        },
        'teks': g.teks,
      },
  ],
  'syarat_batal': a.syaratBatal,
  'level_batal': a.levelBatal,
  'menggantikan_id': a.menggantikanId,
  'hasil': switch (a.hasil) {
    HasilSwing.berjalan => 'berjalan',
    HasilSwing.tp1 => 'tp1',
    HasilSwing.tp2 => 'tp2',
    HasilSwing.cutLoss => 'cut_loss',
    HasilSwing.sideways => 'sideways',
    null => null,
  },
  // Cache lama tidak punya kunci ini; pembaca memperlakukannya sebagai null.
  'rule_version': a.ruleVersion,
};

/// Pembaca `swing_analisa`, sama dengan repositori live.
SwingAnalisa swingDariJson(Map<String, dynamic> json) =>
    SwingRepositoryLive.dariSwingAnalisa(json);

/// `swing_status`.
Map<String, Object?> statusSwingKeJson(SwingStatus s) => {
  'swing_id': s.swingId,
  'ticker': s.ticker,
  'tanggal_acuan': _tanggal(s.tanggalAcuan),
  'status': s.status.teksDb,
  'entry_tanggal': _tanggal(s.entryTanggal),
  'tp1_tanggal': _tanggal(s.tp1Tanggal),
  'tp2_tanggal': _tanggal(s.tp2Tanggal),
  'sl_tanggal': _tanggal(s.slTanggal),
  'batal_tanggal': _tanggal(s.batalTanggal),
  'gap_tanggal': _tanggal(s.gapTanggal),
  'gap_keterangan': s.gapKeterangan,
  'mendekati_level': s.mendekatiLevel,
  'bar_terakhir': _tanggal(s.barTerakhir),
  'catatan': s.catatan,
  'dievaluasi_pada': _waktu(s.dievaluasiPada),
  SwingStatus.kunciKeputusan: switch (s.keputusan) {
    null => null,
    final k => {
      'keputusan': k.label.teksDb,
      'level': k.level,
      'tanggal': _tanggal(k.tanggal),
      'closing': k.closing,
      'persen': k.persen,
      'rasio_volume': k.rasioVolume,
      'selesai_tanggal': _tanggal(k.selesaiTanggal),
    },
  },
};
