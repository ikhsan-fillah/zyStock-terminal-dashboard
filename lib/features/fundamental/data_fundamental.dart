/// Penyedia data halaman Fundamental (D6). Hanya membaca.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/pemindai/pemindai_siang.dart' show pakaiHargaSiang;

import '../../bersama/jam.dart';
import '../../core/config/app_config.dart';
import '../../core/config/fitur.dart';
import '../../core/data_contoh/bar_contoh.dart';
import '../../core/fundamental/fundamental_status.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/fundamental_models.dart';
import '../../data/repositories/providers.dart';
import '../utama/data_utama.dart';

/// Kode saham ber-B (watchlist aktif dengan `broker_collect`), urut abjad.
final kodeFundamentalProvider = Provider<AsyncValue<List<String>>>(
  (ref) => ref
      .watch(watchlistProvider)
      .whenData(
        (daftar) => [
          for (final w in daftar)
            if (w.aktif && w.brokerCollect == true) w.ticker,
        ]..sort(),
      ),
);

/// Data fundamental satu saham. Tanpa pengulangan otomatis.
final fundamentalProvider = FutureProvider.family<DataFundamental, String>(
  (ref, kode) => ref.watch(fundamentalRepositoryProvider).baca(kode),
  retry: (_, _) => null,
);

/// Harga acuan rasio: penutupan terbaru, atau null bila belum ada.
final hargaAcuanProvider = Provider.family<HargaAcuan?, String>(
  (ref, kode) => HargaAcuan.dari(
    ref.watch(barUtamaProvider(kode)).value ?? const [],
    ref.watch(kesegaranProvider(kode)).value,
  ),
);

/// FS1, FS2. Harga rasio halaman Fundamental dan sub tab Detail: harga siang
/// bila ada, selain itu penutupan.
final hargaFundamentalProvider = Provider.family<HargaAcuan?, String>((
  ref,
  kode,
) {
  final tutup = ref.watch(hargaAcuanProvider(kode));
  if (tutup == null) return null;
  final siang = ref.watch(siangProvider);
  if (!pakaiHargaSiang(
    refDate: ref.watch(tanggalAcuanProvider),
    hariIni: siang.hariIni,
    status: siang.status,
  )) {
    return tutup;
  }
  final h = siang.harga[kode];
  final adaHariIni =
      h != null && kunciHari(h.tanggal) == kunciHari(siang.hariIni);
  if (adaHariIni && !h.janggal) {
    return HargaAcuan(
      close: h.harga,
      tanggal: tutup.tanggal,
      basi: siang.status == FreshnessStatus.basi,
      waktuSiang: h.waktuHarga,
      penutupan: tutup.close,
    );
  }
  // FS4.
  return HargaAcuan(
    close: tutup.close,
    tanggal: tutup.tanggal,
    basi: tutup.basi,
    catatan: adaHariIni
        ? 'harga siang janggal'
        : 'belum ada transaksi hari ini',
  );
});

/// Waktu acuan umur data. Live memakai jam komputer (umur pengambilan, bukan
/// tanggal bursa); sample memakai tanggal data contoh supaya hasilnya tetap.
final sekarangFundamentalProvider = Provider<DateTime>(
  (ref) => ref.watch(appConfigProvider).mode == ModeData.sample
      ? tanggalAkhirContoh.add(const Duration(hours: 12))
      : ref.watch(waktuSekarangProvider).toUtc(),
);

/// Apakah fitur menyala ([fundamentalDinyalakan]).
final fundamentalAktifProvider = Provider<bool>((_) => fundamentalDinyalakan);

/// Status yang dipaksakan pemilih debug (mode sample), null = dari data.
class PaksaStatusNotifier extends Notifier<FreshnessStatus?> {
  @override
  FreshnessStatus? build() => null;

  /// Memaksa [status].
  void paksa(FreshnessStatus? status) => state = status;
}

/// Status simulasi halaman Fundamental.
final paksaFundamentalProvider =
    NotifierProvider<PaksaStatusNotifier, FreshnessStatus?>(
      PaksaStatusNotifier.new,
    );

/// Data satu saham beserta status tiap kelompok panel.
class TampilanFundamental {
  /// Membuat tampilan.
  const TampilanFundamental({
    required this.data,
    required this.keystats,
    required this.kuartal,
    required this.profile,
  });

  /// Menurunkan status dari [data]. [paksa] (simulasi debug) mengganti data
  /// dan status semua panel.
  factory TampilanFundamental.dari(
    DataFundamental data, {
    required DateTime sekarang,
    bool aktif = true,
    FreshnessStatus? paksa,
  }) {
    if (paksa != null) {
      final isi = switch (paksa) {
        FreshnessStatus.kosong ||
        FreshnessStatus.dimatikan => DataFundamental.kosong,
        _ => data,
      };
      final ada = isi.snapshot != null || isi.kepemilikan != null;
      final status = ada || paksa == FreshnessStatus.dimatikan
          ? paksa
          : FreshnessStatus.kosong;
      return TampilanFundamental(
        data: isi,
        keystats: status,
        kuartal: status,
        profile: status,
      );
    }
    final s = data.snapshot;
    final k = data.kepemilikan;
    final sebagianKuartal = data.kuartal.any((q) => q.kualitas == 'sebagian');
    final sebagianPemegang = data.pemegang.any((p) => p.kualitas == 'sebagian');
    return TampilanFundamental(
      data: aktif ? data : DataFundamental.kosong,
      keystats: statusKeystats(
        aktif: aktif,
        adaBaris: s != null,
        kualitas: s?.kualitas,
        // Yahoo tidak punya free float, dan EPS laporan USD sengaja kosong:
        // kelengkapan baris Yahoo mengikuti `kualitas` dari server.
        kolomInti: s?.perkiraan ?? false
            ? const []
            : [
                s?.epsTtm,
                s?.nilaiBukuPerSaham,
                s?.sahamBeredar,
                s?.freeFloat,
                s?.roeTtm,
              ],
        diambil: s?.capturedAt,
        sekarang: sekarang,
      ),
      kuartal: statusKeystats(
        aktif: aktif,
        adaBaris: data.kuartal.isNotEmpty,
        kualitas: sebagianKuartal ? 'sebagian' : null,
        diambil: data.kuartal.isEmpty ? null : data.kuartal.last.capturedAt,
        sekarang: sekarang,
      ),
      profile: statusProfile(
        aktif: aktif,
        adaBaris: k != null,
        kualitas: sebagianPemegang ? 'sebagian' : k?.kualitas,
        diambil: k?.capturedAt,
        sekarang: sekarang,
      ),
    );
  }

  /// Data yang ditampilkan.
  final DataFundamental data;

  /// Status KPI dan skala.
  final FreshnessStatus keystats;

  /// Status grafik kuartal.
  final FreshnessStatus kuartal;

  /// Status kepemilikan dan pemegang.
  final FreshnessStatus profile;

  /// Tidak ada baris apa pun.
  bool get tanpaData =>
      data.snapshot == null && data.kuartal.isEmpty && data.kepemilikan == null;
}
