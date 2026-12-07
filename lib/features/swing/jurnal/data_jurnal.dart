/// Provider sub tab "Jurnal dan evaluasi". HANYA BACA: data analisa dan status
/// yang sudah dipakai halaman Analisa swing digabung menjadi baris jurnal.
/// Tidak ada status yang dihitung dari harga.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/berita/hari_bursa.dart';
import '../../../core/config/app_config.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/status/sumber_status.dart';
import '../../../core/swing/jurnal/baris_jurnal.dart';
import '../../../core/swing/jurnal/saring_jurnal.dart';
import '../../../core/swing/jurnal/status_jurnal.dart';
import '../../../data/models/swing_analisa.dart';
import '../../../data/models/swing_status.dart';
import '../../../data/repositories/providers.dart';
import '../../../data/repositories/swing_repository_contoh.dart';
import '../../../bersama/data_status.dart';
import '../../utama/data_utama.dart';
import '../data_swing.dart';

/// Sumber data jurnal.
enum SumberJurnal {
  /// Repositori live (`swing_analisa` dan `swing_status`).
  nyata,

  /// Data contoh lokal.
  contoh,
}

/// Batas baca repositori swing; bila jumlah analisa mencapainya, jurnal belum
/// tentu memuat semua analisa.
const int batasBacaJurnal = 200;

/// Pilihan sumber. USULAN D6: bisa diganti saat aplikasi berjalan (dipilih
/// Ikhsan 4 Des 2026). Mode sample tidak punya data nyata.
class SumberJurnalNotifier extends Notifier<SumberJurnal> {
  @override
  SumberJurnal build() => ref.watch(appConfigProvider).mode == ModeData.sample
      ? SumberJurnal.contoh
      : SumberJurnal.nyata;

  /// Memilih sumber. "Data nyata" diabaikan di mode sample.
  void pilih(SumberJurnal sumber) {
    if (sumber == SumberJurnal.nyata &&
        ref.read(appConfigProvider).mode == ModeData.sample) {
      return;
    }
    state = sumber;
  }
}

/// Sumber jurnal terpilih.
final sumberJurnalProvider =
    NotifierProvider<SumberJurnalNotifier, SumberJurnal>(
      SumberJurnalNotifier.new,
    );

/// Apakah sumber "Data nyata" tersedia (mode live).
final adaDataNyataProvider = Provider<bool>(
  (ref) => ref.watch(appConfigProvider).mode != ModeData.sample,
);

/// Saringan riwayat (bertahan saat pindah sub tab).
class SaringJurnalNotifier extends Notifier<SaringJurnal> {
  @override
  SaringJurnal build() => const SaringJurnal();

  /// Mengganti saringan.
  void atur(SaringJurnal saring) => state = saring;
}

/// Saringan riwayat aktif.
final saringJurnalProvider =
    NotifierProvider<SaringJurnalNotifier, SaringJurnal>(
      SaringJurnalNotifier.new,
    );

/// Urutan riwayat.
class UrutJurnalNotifier extends Notifier<UrutJurnal> {
  @override
  UrutJurnal build() => const UrutJurnal();

  /// Judul kolom [kolom] diklik.
  void klik(KolomUrutJurnal kolom) => state = state.klik(kolom);
}

/// Urutan riwayat aktif.
final urutJurnalProvider = NotifierProvider<UrutJurnalNotifier, UrutJurnal>(
  UrutJurnalNotifier.new,
);

/// Panel Jurnal dimatikan. Saat ini tidak ada pemicu live (rangkuman); hanya
/// uji yang menimpanya.
final jurnalDimatikanProvider = Provider<bool>((ref) => false);

/// Data siap tampil.
class DataJurnal {
  /// Membuat data.
  const DataJurnal({
    required this.baris,
    required this.hariAcuan,
    required this.contoh,
    this.evaluasiTerakhir,
    this.evaluasiBasi = false,
    this.terpotong = false,
    this.statusPerId = const {},
  });

  /// Baris `swing_status` per `swing_id`, untuk tag status (sebab BATAL).
  final Map<String, SwingStatus> statusPerId;

  /// Evaluasi terakhir tertinggal lebih dari satu hari bursa.
  final bool evaluasiBasi;

  /// Status panel (aturan e); dimatikan ditangani layar.
  FreshnessStatus get status =>
      statusPanelJurnal(baris: baris, evaluasiBasi: evaluasiBasi);

  /// Satu baris per analisa, terbaru dulu.
  final List<BarisJurnal> baris;

  /// Hari bursa terakhir untuk kolom "Hari" dan filter "Umur".
  final DateTime hariAcuan;

  /// Waktu evaluasi terbaru (instan) dari baris status; null bila tidak ada.
  final DateTime? evaluasiTerakhir;

  /// Dari data contoh.
  final bool contoh;

  /// Jumlah analisa mencapai [batasBacaJurnal].
  final bool terpotong;
}

/// Menggabungkan analisa dan status menjadi baris jurnal. Analisa tanpa `id`
/// atau tanpa baris status menjadi "belum dievaluasi" (status null). Level
/// yang dipakai adalah level TERSIMPAN, bukan yang disesuaikan di aplikasi.
List<BarisJurnal> susunBarisJurnal(
  Iterable<SwingAnalisa> analisa,
  Map<String, SwingStatus> statusPerId,
  DateTime hariAcuan,
) => [
  for (final a in analisa) _baris(a, statusPerId[a.id], hariAcuan),
];

BarisJurnal _baris(SwingAnalisa a, SwingStatus? s, DateTime hariAcuan) =>
    BarisJurnal.susun(
      ticker: a.ticker,
      tanggal: a.tanggal,
      hariAcuan: hariAcuan,
      id: a.id,
      arah: a.arah,
      keyakinan: a.keyakinan,
      zonaBawah: a.zonaBawah,
      zonaAtas: a.zonaAtas,
      sl: a.sl,
      tp1: a.tp1,
      tp2: a.tp2,
      levelBatal: a.levelBatal,
      menggantikanId: a.menggantikanId,
      status: s?.status,
      entryTanggal: s?.entryTanggal,
      tp1Tanggal: s?.tp1Tanggal,
      tp2Tanggal: s?.tp2Tanggal,
      slTanggal: s?.slTanggal,
      batalTanggal: s?.batalTanggal,
      barTerakhir: s?.barTerakhir,
    );

DateTime? _evaluasiTerbaru(Iterable<SwingStatus> daftar) {
  DateTime? terbaru;
  for (final s in daftar) {
    final d = s.dievaluasiPada;
    if (d != null && (terbaru == null || d.isAfter(terbaru))) terbaru = d;
  }
  return terbaru;
}

/// Data contoh jurnal, berjangkar di jam aplikasi.
final _contohJurnalProvider = Provider<DataJurnal>((ref) {
  final hari = hariKerjaTerakhir(tanggalWib(ref.watch(waktuSekarangProvider)));
  final c = SwingRepositoryContoh.jurnal(hari);
  final peta = petaStatusPerId(c.status);
  return DataJurnal(
    baris: susunBarisJurnal(c.analisa, peta, hari),
    statusPerId: peta,
    hariAcuan: hari,
    evaluasiTerakhir: _evaluasiTerbaru(c.status),
    contoh: true,
  );
});

/// Data nyata: analisa dan status yang sama dengan halaman Analisa swing.
/// Galat salah satu pembacaan menjadi galat (BUKAN "tidak ada data").
final _nyataJurnalProvider = Provider<AsyncValue<DataJurnal>>((ref) {
  final analisa = ref.watch(swingSemuaProvider);
  final status = ref.watch(swingStatusDasarProvider);
  if (analisa.hasError) {
    return AsyncError(analisa.error!, analisa.stackTrace!);
  }
  if (status.hasError) {
    return AsyncError(status.error!, status.stackTrace!);
  }
  final a = analisa.value;
  final s = status.value;
  if (a == null || s == null) return const AsyncLoading();
  final hari = hariKerjaTerakhir(
    ref.watch(tanggalAcuanProvider) ??
        tanggalWib(ref.watch(waktuSekarangProvider)),
  );
  final terbaru = _evaluasiTerbaru(s);
  final peta = petaStatusPerId(s);
  return AsyncData(
    DataJurnal(
      baris: susunBarisJurnal(a, peta, hari),
      statusPerId: peta,
      hariAcuan: hari,
      evaluasiTerakhir: terbaru,
      // Aturan yang sama dengan baris "Status swing" di footer.
      evaluasiBasi:
          statusSwing(
            adaBaris: s.isNotEmpty,
            dievaluasiTerakhir: terbaru,
            acuan: hari,
          ).status ==
          FreshnessStatus.basi,
      contoh: false,
      terpotong: a.length >= batasBacaJurnal,
    ),
  );
});

/// Data jurnal untuk sumber terpilih.
final jurnalProvider = Provider<AsyncValue<DataJurnal>>(
  (ref) => switch (ref.watch(sumberJurnalProvider)) {
    SumberJurnal.nyata => ref.watch(_nyataJurnalProvider),
    SumberJurnal.contoh => AsyncData(ref.watch(_contohJurnalProvider)),
  },
);

/// Jumlah analisa untuk label tombol sumber; null bila belum diketahui (mode
/// sample tidak punya data nyata).
final jumlahJurnalProvider = Provider.family<int?, SumberJurnal>((ref, s) {
  switch (s) {
    case SumberJurnal.nyata:
      if (ref.watch(appConfigProvider).mode == ModeData.sample) return null;
      final a = ref.watch(swingSemuaProvider);
      return a.hasError ? null : a.value?.length;
    case SumberJurnal.contoh:
      return ref.watch(_contohJurnalProvider).baris.length;
  }
});
