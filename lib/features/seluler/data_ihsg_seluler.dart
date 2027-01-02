/// Ringkasan IHSG untuk kartu HP: penutupan, perubahan, dan statusnya.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/berita/hari_bursa.dart';
import '../../core/format/perubahan.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart';
import '../../data/models/freshness_row.dart';
import '../../data/models/price_bar.dart';
import '../../data/seluler/lapisan_cache.dart';
import '../../data/seluler/providers_seluler.dart' show lapisanCacheProvider;
import '../../data/seluler/repositori_cache.dart' show KunciCache;
import '../utama/data_utama.dart';

/// Isi kartu IHSG.
class RingkasanIhsg {
  /// Membuat ringkasan.
  const RingkasanIhsg({
    required this.status,
    this.tanggal,
    this.tutup,
    this.selisih,
    this.persen,
    this.tertinggal = 0,
  });

  /// Status kesegaran.
  final FreshnessStatus status;

  /// Tanggal bar yang angkanya ditampilkan.
  final DateTime? tanggal;

  /// Harga tutup.
  final double? tutup;

  /// Selisih dari tutup sebelumnya.
  final double? selisih;

  /// Selisih dalam persen.
  final double? persen;

  /// Hari bursa tertinggal dari yang seharusnya sudah ada.
  final int tertinggal;
}

/// Menyusun ringkasan dari [bar] (terlama dulu) dan baris kesegaran.
///
/// Status dinilai terhadap tanggal bar yang DITAMPILKAN, dan IHSG selalu
/// dinilai dengan kalender bursa IDX walau view menandainya makro. Dengan itu
/// cache lama tidak pernah tampil "Segar".
///
/// [refDateTerpercaya]: `ref_date` baris kesegaran boleh jadi acuan (baru dari
/// server); bila tidak, jam HP yang dipakai (REV5).
RingkasanIhsg ringkasIhsg(
  List<PriceBar> bar,
  FreshnessRow? baris,
  DateTime sekarang, {
  bool refDateTerpercaya = false,
}) {
  if (bar.isEmpty) {
    return const RingkasanIhsg(status: FreshnessStatus.kosong);
  }
  final akhir = bar.last;
  final tutup = akhir.close;
  final sebelum = bar.length > 1 ? bar[bar.length - 2].close : null;
  // Acuan dari server (`ref_date`); jam HP hanya cadangan (REV5).
  final tertinggal = selisihHariBursa(
    akhir.tradeDate,
    acuanHariBursa(sekarang, baris?.refDate, terpercaya: refDateTerpercaya),
  );

  var status = baris == null
      ? FreshnessStatus.sebagian
      : statusHarga(
          statusView: baris.status,
          isMacro: baris.isMacro ?? false,
          lagDays: baris.lagDays,
          lastDate: akhir.tradeDate,
          refDate: baris.refDate,
          sekarang: sekarang,
        ).status;
  // Ada angka tetapi view tidak memberi status yang dikenal.
  if (status == FreshnessStatus.kosong) status = FreshnessStatus.sebagian;
  if (tertinggal > 0) status = FreshnessStatus.basi;
  if (tutup == null && status == FreshnessStatus.segar) {
    status = FreshnessStatus.sebagian;
  }

  return RingkasanIhsg(
    status: status,
    tanggal: akhir.tradeDate,
    tutup: tutup,
    selisih: tutup == null || sebelum == null ? null : tutup - sebelum,
    persen: hitungPerubahanPersen(tutup, sebelum),
    tertinggal: tertinggal,
  );
}

/// Ringkasan IHSG dari provider yang sama dengan desktop.
final ringkasanIhsgProvider = Provider<AsyncValue<RingkasanIhsg>>((ref) {
  final bar = ref.watch(barUtamaProvider(kodeIhsgYahoo));
  final segar = ref.watch(kesegaranProvider(kodeIhsgYahoo));
  final sekarang = ref.watch(waktuSekarangProvider);

  if (!bar.hasValue) {
    // Sedang mencoba lagi: tampilkan memuat, bukan galat lama.
    return bar.hasError && !bar.isLoading
        ? AsyncValue.error(bar.error!, bar.stackTrace!)
        : const AsyncValue.loading();
  }
  // Tunggu status pertama supaya tag tidak berkedip dari satu nilai ke lain.
  if (!segar.hasValue && segar.isLoading) return const AsyncValue.loading();
  return AsyncValue.data(
    ringkasIhsg(
      bar.value!,
      segar.value,
      sekarang,
      refDateTerpercaya: refDateServerTerpercaya(
        ref.watch(lapisanCacheProvider),
        sekarang,
        kodeIhsgYahoo,
      ),
    ),
  );
});

/// Apakah `ref_date` baris kesegaran [kode] baru diambil dari server hari ini.
/// Tanpa lapisan cache (mode sample) datanya langsung dari sumber, jadi
/// dipercaya.
bool refDateServerTerpercaya(
  LapisanCache? lapisan,
  DateTime sekarang,
  String kode,
) {
  if (lapisan == null) return true;
  final sajian = lapisan.sajian(KunciCache.kesegaran(kode));
  return refDateTerpercaya(
    sekarang: sekarang,
    diambil: sajian?.diambilPada,
    gagal: sajian?.gagal != null,
  );
}
