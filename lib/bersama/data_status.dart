import '../core/buy_sell/teks_siang.dart';
import 'data_siang.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/broker/keadaan_broker.dart';
import '../core/idx/kode_saham.dart';
import '../core/status/freshness_status.dart';
import '../core/status/sumber_status.dart';
import '../features/berita/data_berita.dart';
import '../features/berita/logika_berita.dart';
import '../features/detail/broker/data_broker.dart';
import '../features/swing/data_swing.dart';
import '../features/utama/data_utama.dart';
import '../features/utama/ml/data_ml.dart';
import 'data_run_harian.dart';
import 'jam.dart';
import 'saham_terpilih.dart';

export 'jam.dart';

/// Status sumber sebagai nilai yang bisa dimuat: loading dan galat tetap
/// terlihat di bar (bukan disembunyikan atau dianggap segar).
typedef StatusSumberAsync = AsyncValue<SumberStatus>;

/// Status Harga untuk saham terpilih (USULAN, pemetaan `v_price_freshness`).
final statusHargaProvider = Provider<StatusSumberAsync>((ref) {
  final kode = ref.watch(sahamTerpilihProvider);
  final sekarang = ref.watch(waktuSekarangProvider);
  final bar = ref.watch(barUtamaProvider(kode)).value;
  final runHarian = ref.watch(keadaanRunHarianProvider).value;
  return ref.watch(kesegaranProvider(kode)).whenData((baris) {
    if (baris == null) {
      return const SumberStatus(
        status: FreshnessStatus.kosong,
        keterangan: 'kosong',
      );
    }
    return tambahKeteranganRunHarian(
      statusHarga(
        statusView: baris.status,
        isMacro: baris.isMacro ?? false,
        lagDays: baris.lagDays,
        lastDate: baris.lastDate,
        refDate: baris.refDate,
        sekarang: sekarang,
        sumber: (bar == null || bar.isEmpty) ? null : bar.last.source,
      ),
      runHarian,
    );
  });
});

/// Status ML untuk saham terpilih. IHSG memakai `market_signal` terbaru
/// (tidak punya prediksi per saham).
final statusMlProvider = Provider<StatusSumberAsync>((ref) {
  final kode = ref.watch(sahamTerpilihProvider);
  final acuan =
      ref.watch(tanggalAcuanProvider) ??
      ref.watch(kesegaranProvider(kode)).value?.refDate;
  if (isIndeks(kode)) {
    return ref.watch(sinyalPasarProvider).whenData((daftar) {
      final s = daftar.firstOrNull;
      return statusMl(
        tanggalPrediksi: s?.tradeDate,
        dibuatPada: s?.createdAt,
        refDate: acuan,
      );
    });
  }
  return ref.watch(prediksiMlProvider(kode)).whenData((daftar) {
    final p = daftar.firstOrNull;
    return statusMl(
      tanggalPrediksi: p?.tradeDate,
      dibuatPada: p?.createdAt,
      refDate: acuan,
    );
  });
});

/// Status Broker untuk saham terpilih (dari keadaan panel broker, P11).
final statusBrokerProvider = Provider<StatusSumberAsync>((ref) {
  final kode = ref.watch(sahamTerpilihProvider);
  return ref.watch(infoBrokerProvider(kode)).whenData((info) {
    final status = info.keadaan.status;
    return statusDenganKata(
      status: status,
      tanggal: info.data?.tanggal,
      hariTertinggal: info.hariTertinggal,
      kata: info.keadaan == KeadaanBroker.bukanWatchlist
          ? (info.indeks ? 'tidak berlaku' : 'bukan watchlist broker')
          : null,
    );
  });
});

/// Status Berita (konfigurasi fitur, P13): dimatikan selama
/// `beritaDinyalakan` false di mode live.
final statusSumberBeritaProvider = Provider<StatusSumberAsync>((ref) {
  final status = ref.watch(statusBeritaProvider);
  final semua = ref.watch(beritaSemuaProvider).value ?? const [];
  return status.whenData(
    (s) => statusSumberBerita(
      status: s,
      diambilTerakhir: waktuAmbilTerakhir(semua),
    ),
  );
});

/// Status "Harga siang" (LB1, acuan 03).
final statusSiangBarProvider = Provider<StatusSumberAsync>((ref) {
  final s = ref.watch(siangProvider);
  final terbaru = waktuHargaTerbaru(s.harga.values, s.hariIni);
  final status = s.status;
  final tanpaJam =
      terbaru == null ||
      status == FreshnessStatus.kosong ||
      status == FreshnessStatus.dimatikan;
  return AsyncData(
    SumberStatus(status: status, keterangan: tanpaJam ? '-' : jamWib(terbaru)),
  );
});

/// Status Analisa Claude: analisa swing terbaru dari semua saham (live: kosong
/// sampai skemanya ada, Q6).
final statusAnalisaProvider = Provider<StatusSumberAsync>((ref) {
  final kode = ref.watch(sahamTerpilihProvider);
  final acuan =
      ref.watch(tanggalAcuanProvider) ??
      ref.watch(kesegaranProvider(kode)).value?.refDate;
  return ref
      .watch(swingSemuaProvider)
      .whenData(
        (semua) => statusAnalisa(
          terakhir: semua.isEmpty ? null : semua.first.tanggal,
          acuan: acuan,
        ),
      );
});

/// Status "Status swing": evaluasi sentuhan terbaru dari `swing_status`
/// (diisi tiap hari bursa oleh fungsi di database).
final statusSwingProvider = Provider<StatusSumberAsync>((ref) {
  final kode = ref.watch(sahamTerpilihProvider);
  final acuan =
      ref.watch(tanggalAcuanProvider) ??
      ref.watch(kesegaranProvider(kode)).value?.refDate;
  return ref.watch(swingStatusDasarProvider).whenData((daftar) {
    DateTime? terbaru;
    for (final s in daftar) {
      final d = s.dievaluasiPada;
      if (d != null && (terbaru == null || d.isAfter(terbaru))) terbaru = d;
    }
    return statusSwing(
      adaBaris: daftar.isNotEmpty,
      dievaluasiTerakhir: terbaru,
      acuan: acuan,
    );
  });
});
