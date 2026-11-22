import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/berita/hari_bursa.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/kondisi_pasar.dart';
import '../../core/pemindai/pasar_global.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart';
import '../../data/models/news_item.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/repositories/providers.dart';
import '../berita/data_berita.dart';
import '../berita/logika_berita.dart';
import '../swing/data_swing.dart';
import '../utama/data_utama.dart';
import '../utama/ml/data_ml.dart';
import 'data_pemindai.dart';

/// Kondisi pasar dari saham yang angka hariannya terisi (N10). Kosong bila
/// daftar harian belum ada (K3).
final kondisiPasarProvider = Provider<AsyncValue<KondisiPasar>>(
  (ref) => ref.watch(barisPemindaiProvider).whenData(hitungKondisiPasar),
);

/// Baris pasar global: dua bar terakhir tiap simbol yang sudah di-ingest.
/// Simbol tanpa bar menjadi baris kosong ("-"), tidak dikarang.
final pasarGlobalProvider = FutureProvider<List<BarisGlobal>>((ref) async {
  final repo = ref.watch(hargaRepositoryProvider);
  return Future.wait([
    for (final s in daftarPasarGlobal)
      repo
          .bar(s.simbol, jumlah: 2)
          .then((bar) => barisGlobalDariBar(s, bar))
          .catchError((Object _) => BarisGlobal(simbol: s)),
  ]);
}, retry: (_, _) => null);

/// Status panel pasar global. Basi bila ada baris yang tertinggal lebih dari
/// satu hari bursa dari [acuan] (jam tutup tiap pasar berbeda). Panel ini tidak
/// punya saklar, jadi `dimatikan` tidak pernah muncul.
FreshnessStatus statusPasarGlobal(List<BarisGlobal> baris, DateTime? acuan) {
  final isi = [
    for (final b in baris)
      if (b.tanggal != null) b,
  ];
  if (isi.isEmpty) return FreshnessStatus.kosong;
  if (isi.length < baris.length) return FreshnessStatus.sebagian;
  if (acuan != null &&
      isi.any((b) => selisihHariBursa(b.tanggal!, acuan) > 1)) {
    return FreshnessStatus.basi;
  }
  return FreshnessStatus.segar;
}

/// Satu baris "Status data hari ini".
typedef BarisStatusData = ({String sumber, SumberStatus status});

/// Status data hari ini: satu baris per sumber, acuan IHSG (N10).
///
/// Baris broker belum dipetakan: `v_broker_coverage` dan `v_broker_streak`
/// sudah ada di Supabase (dicek 22 Nov 2026) tetapi belum dibaca repositori,
/// jadi ditulis "-" dengan keterangan, bukan angka karangan.
final statusDataIhsgProvider = Provider<AsyncValue<List<BarisStatusData>>>((
  ref,
) {
  final sekarang = DateTime.now();
  final kesegaran = ref.watch(kesegaranProvider(kodeIhsgYahoo));
  return kesegaran.whenData((baris) {
    final acuan = baris?.refDate;
    final harga = baris == null
        ? const SumberStatus(
            status: FreshnessStatus.kosong,
            keterangan: 'kosong',
          )
        : statusHarga(
            statusView: baris.status,
            isMacro: baris.isMacro ?? false,
            lagDays: baris.lagDays,
            lastDate: baris.lastDate,
            refDate: baris.refDate,
            sekarang: sekarang,
          );
    final harian = ref.watch(barisPemindaiProvider).value;
    final saham = harian == null || harian.isEmpty
        ? const SumberStatus(
            status: FreshnessStatus.kosong,
            keterangan: 'menunggu data harian (K3)',
          )
        : SumberStatus(
            status: FreshnessStatus.segar,
            keterangan: '${harian.length} saham',
          );
    final berita = ref.watch(statusBeritaProvider).value;
    final semuaBerita = ref.watch(beritaSemuaProvider).value ?? const [];
    final sinyal = ref.watch(sinyalPasarProvider).value;
    final analisa = ref.watch(swingSemuaProvider).value;
    return [
      (sumber: 'Harga IHSG (Yahoo)', status: harga),
      (sumber: 'Teknikal IHSG', status: harga),
      (sumber: 'Angka harian saham', status: saham),
      (
        sumber: 'Broker summary',
        status: const SumberStatus(
          status: FreshnessStatus.kosong,
          keterangan: '- (belum dipetakan)',
        ),
      ),
      (
        sumber: 'Berita',
        status: statusSumberBerita(
          status: berita ?? FreshnessStatus.kosong,
          diambilTerakhir: waktuAmbilTerakhir(semuaBerita),
        ),
      ),
      (
        sumber: 'Model ML IHSG',
        status: statusMl(
          tanggalPrediksi: sinyal?.firstOrNull?.tradeDate,
          dibuatPada: sinyal?.firstOrNull?.createdAt,
          refDate: acuan,
        ),
      ),
      (
        sumber: 'Analisa swing',
        status: statusAnalisa(
          terakhir: analisa == null || analisa.isEmpty
              ? null
              : analisa.first.tanggal,
          acuan: acuan,
        ),
      ),
    ];
  });
});

/// Berita pasar: tanpa kode saham atau berlabel IHSG, 7 hari bursa terakhir
/// sebelum atau pada acuan, terbaru dulu. Panel menampilkan [batasBeritaPasar]
/// pertama; totalnya tetap dihitung dari seluruh hasil.
List<NewsItem> beritaPasar(List<NewsItem> semua, {required DateTime acuan}) {
  final awal = awalPeriode(acuan, 7);
  final hasil = [
    for (final b in semua)
      if (b.kodeSaham == null ||
          b.kodeSaham!.trim().isEmpty ||
          isIndeks(b.kodeSaham!))
        if (tanggalTerbit(b) case final t? when !t.isBefore(awal)) b,
  ]..sort((a, b) => b.publishedAt!.compareTo(a.publishedAt!));
  return hasil;
}

/// Batas berita pasar yang ditampilkan.
const int batasBeritaPasar = 12;

/// Baris tabel swing: saham ber-B dan analisa terbarunya (null bila belum ada).
typedef BarisSwingB = ({String kode, SwingAnalisa? analisa});

/// Saham ber-B (`watchlist.broker_collect`) dengan analisa swing terbarunya.
/// Urut abjad. Saham ber-B tanpa analisa tetap muncul dengan "-".
final swingBProvider = Provider<AsyncValue<List<BarisSwingB>>>((ref) {
  final wl = ref.watch(watchlistProvider);
  final swing = ref.watch(swingSemuaProvider);
  if (wl.hasError) return AsyncError(wl.error!, wl.stackTrace!);
  if (swing.hasError) return AsyncError(swing.error!, swing.stackTrace!);
  final w = wl.value;
  final s = swing.value;
  if (w == null || s == null) return const AsyncLoading();
  final kode = ({
    for (final i in w)
      if (i.isActive != false && i.brokerCollect == true) i.ticker,
  }).toList()..sort();
  return AsyncData([
    for (final k in kode)
      (kode: k, analisa: s.where((a) => a.ticker == k).firstOrNull),
  ]);
});
