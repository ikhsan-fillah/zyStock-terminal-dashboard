/// Data tab IHSG app HP. Hitungan dan pembacaan memakai fungsi serta provider
/// yang sama dengan desktop; di sini hanya penyusunan untuk kartu.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/broker/kategori_broker.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/indikator/indikator.dart';
import '../../core/pemindai/pasar_global.dart';
import '../../core/seluler/tab_ihsg.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart';
import '../../data/models/news_item.dart';
import '../../data/models/price_bar.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/repositories/providers.dart';
import '../../data/seluler/providers_seluler.dart' show lapisanCacheProvider;
import '../berita/data_berita.dart';
import '../detail/broker/data_broker.dart' show kategoriBrokerProvider;
import '../ihsg/data_pasar.dart';
import '../swing/data_swing.dart';
import '../utama/data_utama.dart';
import '../utama/ml/data_ml.dart';
import '../utama/teknikal/data_teknikal.dart';
import 'data_ihsg_seluler.dart';

/// Rentang grafik yang dipilih. Awalnya 3 bulan (artboard 2).
class RentangIhsgNotifier extends Notifier<RentangIhsg> {
  @override
  RentangIhsg build() => RentangIhsg.b3;

  /// Mengganti rentang.
  void pilih(RentangIhsg r) => state = r;
}

/// Rentang grafik.
final rentangIhsgProvider = NotifierProvider<RentangIhsgNotifier, RentangIhsg>(
  RentangIhsgNotifier.new,
);

/// Bar IHSG sebanyak yang diminta (terlama dulu).
final barIhsgProvider = FutureProvider.family<List<PriceBar>, int>(
  (ref, jumlah) =>
      ref.watch(hargaRepositoryProvider).bar(kodeIhsgYahoo, jumlah: jumlah),
  retry: (_, _) => null,
);

/// Teknikal ringkas IHSG.
class TeknikalIhsg {
  /// Membuat ringkasan.
  const TeknikalIhsg({
    this.tanggal,
    this.tutup,
    this.ma20,
    this.ma50,
    this.stochK,
    this.histogram = const [],
  });

  /// Tanggal bar terakhir yang dihitung.
  final DateTime? tanggal;

  /// Tutup bar itu.
  final double? tutup;

  /// SMA 20.
  final double? ma20;

  /// SMA 50.
  final double? ma50;

  /// Stoch RSI %K (14, 14, 3, 3).
  final double? stochK;

  /// Histogram MACD, paling banyak [jumlahBatangMacd] terakhir.
  final List<double> histogram;

  /// Histogram bar terakhir.
  double? get histogramAkhir => histogram.isEmpty ? null : histogram.last;

  /// Apakah tidak ada satu pun angka.
  bool get kosong =>
      ma20 == null && ma50 == null && stochK == null && histogram.isEmpty;

  /// Apakah semua angka ada.
  bool get lengkap =>
      ma20 != null && ma50 != null && stochK != null && histogram.isNotEmpty;
}

/// Banyak batang pada grafik mini MACD.
const int jumlahBatangMacd = 12;

/// Menghitung [TeknikalIhsg] dari [bar] (terlama dulu).
TeknikalIhsg hitungTeknikalIhsg(List<PriceBar> bar) {
  final lengkap = [
    for (final b in bar)
      if (b.lengkap) b,
  ];
  if (lengkap.isEmpty) return const TeknikalIhsg();
  final r = hitungTeknikalDariBar(kodeIhsgYahoo, lengkap)!.ringkasan;
  final tutup = [for (final b in lengkap) b.close!];
  final hist = [for (final h in macd(tutup).histogram) ?h];
  return TeknikalIhsg(
    tanggal: lengkap.last.tradeDate,
    tutup: r.tutup,
    ma20: r.ma20,
    ma50: r.ma50,
    stochK: stochRsi(tutup).k.last,
    histogram: hist.length > jumlahBatangMacd
        ? hist.sublist(hist.length - jumlahBatangMacd)
        : hist,
  );
}

/// Teknikal ringkas IHSG.
final teknikalIhsgProvider = Provider<AsyncValue<TeknikalIhsg>>(
  (ref) =>
      ref.watch(barIhsgProvider(jumlahBarIhsg)).whenData(hitungTeknikalIhsg),
);

/// Isi satu kartu watchlist.
class KartuSaham {
  /// Membuat isi.
  const KartuSaham({
    required this.kode,
    required this.status,
    this.memuat = false,
    this.tutup,
    this.persen,
    this.deret = const [],
    this.analisa,
    this.lihatStatus = const StatusSwingBelum(),
    this.perluKeputusan = false,
    this.kategori,
  });

  /// Kode saham.
  final String kode;

  /// Status data harga.
  final FreshnessStatus status;

  /// Harga masih dimuat.
  final bool memuat;

  /// Tutup terakhir.
  final double? tutup;

  /// Perubahan persen dari bar sebelumnya.
  final double? persen;

  /// Tutup beberapa hari terakhir untuk grafik mini.
  final List<double> deret;

  /// Analisa swing terbaru, atau null.
  final SwingAnalisa? analisa;

  /// Status sentuhan analisa itu.
  final LihatStatusSwing lihatStatus;

  /// Ada analisa saham ini di antrean "perlu keputusan".
  final bool perluKeputusan;

  /// Kategori broker, null bila tidak ada.
  final KategoriBroker? kategori;
}

/// Banyak bar pada grafik mini kartu watchlist.
const int jumlahBarMini = 20;

/// Kode watchlist aktif, urut seperti repositori, tanpa IHSG.
final kodeWatchlistProvider = Provider<AsyncValue<List<String>>>(
  (ref) => ref
      .watch(watchlistProvider)
      .whenData(
        (daftar) => [
          for (final i in daftar)
            if (i.isActive != false && !isIndeks(i.ticker)) i.ticker,
        ],
      ),
);

/// WL15. "Watchlist saya": saham aktif berbintang (`pilihan`), dipilih di app
/// desktop. Cache lama yang belum memuat `pilihan` (null semua) memakai daftar
/// Broker sampai data baru masuk. Pencarian tetap memakai
/// [kodeWatchlistProvider] (semua).
final kodeWatchlistSayaProvider = Provider<AsyncValue<List<String>>>(
  (ref) => ref.watch(watchlistProvider).whenData((daftar) {
    final aktif = [
      for (final i in daftar)
        if (i.isActive != false && !isIndeks(i.ticker)) i,
    ];
    final adaKolom = aktif.any((i) => i.pilihan != null);
    return [
      for (final i in aktif)
        if (adaKolom ? i.pilihan == true : i.brokerCollect == true) i.ticker,
    ];
  }),
);

/// Isi kartu satu saham.
final kartuSahamProvider = Provider.family<KartuSaham, String>((ref, kode) {
  final bar = ref.watch(barUtamaProvider(kode));
  final segar = ref.watch(kesegaranProvider(kode));
  final sekarang = ref.watch(waktuSekarangProvider);
  final analisa = ref.watch(swingTerbaruProvider(kode)).value;
  final lihat = ref.watch(statusAnalisaSwingProvider(analisa?.id));
  final perlu = ref.watch(antreanSwingProvider).any((a) => a.ticker == kode);
  final kategori = ref.watch(kategoriBrokerProvider).value?[kode];

  final daftar = bar.value;
  final memuat =
      (daftar == null && bar.isLoading) || (!segar.hasValue && segar.isLoading);
  // Aturan status sama dengan IHSG: dinilai dari tanggal bar yang tampil.
  final r = ringkasIhsg(
    daftar ?? const [],
    segar.value,
    sekarang,
    refDateTerpercaya: refDateServerTerpercaya(
      ref.watch(lapisanCacheProvider),
      sekarang,
      kode,
    ),
  );
  final tutup = [for (final b in daftar ?? const <PriceBar>[]) ?b.close];
  return KartuSaham(
    kode: kode,
    status: r.status,
    memuat: memuat,
    tutup: r.tutup,
    persen: r.persen,
    deret: tutup.length > jumlahBarMini
        ? tutup.sublist(tutup.length - jumlahBarMini)
        : tutup,
    analisa: analisa,
    lihatStatus: lihat,
    perluKeputusan: perlu,
    kategori: kategori,
  );
});

/// Satu simbol pasar global. Gagal baca menjadi baris kosong ("-").
final barisGlobalProvider = FutureProvider.family<BarisGlobal, SimbolGlobal>(
  (ref, simbol) => ref
      .watch(hargaRepositoryProvider)
      .bar(simbol.simbol, jumlah: jumlahBarSparkline)
      .then((bar) => barisGlobalDariBar(simbol, bar))
      .catchError((Object _) => BarisGlobal(simbol: simbol)),
  retry: (_, _) => null,
);

/// Semua baris pasar global. Per simbol supaya satu data baru dari cache tidak
/// membuat sepuluh simbol dibaca ulang.
final globalSelulerProvider = Provider<AsyncValue<List<BarisGlobal>>>((ref) {
  final semua = [
    for (final s in daftarPasarGlobal) ref.watch(barisGlobalProvider(s)),
  ];
  if (semua.any((b) => !b.hasValue)) return const AsyncValue.loading();
  return AsyncValue.data([for (final b in semua) b.value!]);
});

/// Satu butir "Status data malam ini".
typedef ButirStatus = ({
  String nama,
  FreshnessStatus status,
  String keterangan,
});

/// Status empat sumber malam ini: harga, broker, pasar global, sinyal ML.
/// Yang masih dimuat diberi keterangan "memuat", yang gagal "gagal dimuat".
final statusMalamProvider = Provider<List<ButirStatus>>((ref) {
  final acuan = ref.watch(tanggalAcuanProvider);
  final harga = ref.watch(ringkasanIhsgProvider);
  final broker = ref.watch(ringkasanBrokerBProvider);
  final global = ref.watch(globalSelulerProvider);
  final sinyal = ref.watch(sinyalPasarProvider);

  ButirStatus belum(String nama, AsyncValue<Object?> a) => (
    nama: nama,
    status: FreshnessStatus.kosong,
    keterangan: a.hasError && !a.isLoading ? 'gagal dimuat' : 'memuat',
  );

  ButirStatus butirHarga() {
    final r = harga.value;
    if (r == null) return belum('Harga', harga);
    return (
      nama: 'Harga',
      status: r.status,
      keterangan: r.tanggal == null
          ? teksStatusKosong
          : tanggalSingkat(r.tanggal!),
    );
  }

  ButirStatus butirBroker() {
    final daftar = broker.value;
    if (daftar == null) return belum('Broker', broker);
    final s = statusBrokerB(daftar, acuan);
    final ada = daftar.where((d) => d.data != null).length;
    return (
      nama: 'Broker',
      status: s.status,
      keterangan: daftar.isEmpty
          ? s.keterangan
          : '$ada dari ${daftar.length} saham',
    );
  }

  ButirStatus butirGlobal() {
    final baris = global.value;
    if (baris == null) return belum('Pasar global', global);
    final ada = baris.where((b) => b.tanggal != null).length;
    return (
      nama: 'Pasar global',
      status: statusPasarGlobal(baris, acuan),
      keterangan: '$ada dari ${baris.length} simbol',
    );
  }

  ButirStatus butirMl() {
    final daftar = sinyal.value;
    if (daftar == null) return belum('Sinyal ML IHSG', sinyal);
    final s = statusMl(
      tanggalPrediksi: daftar.firstOrNull?.tradeDate,
      dibuatPada: daftar.firstOrNull?.createdAt,
      refDate: acuan,
    );
    return (nama: 'Sinyal ML IHSG', status: s.status, keterangan: s.keterangan);
  }

  return [butirHarga(), butirBroker(), butirGlobal(), butirMl()];
});

/// Keterangan harga tanpa tanggal.
const String teksStatusKosong = 'belum terambil';

/// Status dan judul berita pasar.
typedef BeritaIhsg = ({FreshnessStatus status, List<NewsItem> judul});

/// Berita pasar dari sumber yang sama dengan desktop.
final beritaIhsgProvider = Provider<AsyncValue<BeritaIhsg>>((ref) {
  final status = ref.watch(statusBeritaProvider);
  final semua = ref.watch(beritaSemuaProvider);
  final acuan = ref.watch(tanggalAcuanBeritaProvider);
  if (semua.hasError && !semua.isLoading) {
    return AsyncValue.error(semua.error!, semua.stackTrace!);
  }
  final s = status.value;
  final daftar = semua.value;
  if (s == null || daftar == null) return const AsyncValue.loading();
  return AsyncValue.data((
    status: s,
    judul: beritaPasar(daftar, acuan: acuan).take(batasBeritaPasar).toList(),
  ));
});
