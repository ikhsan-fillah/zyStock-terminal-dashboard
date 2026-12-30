import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../bersama/jam.dart';
import '../../core/berita/hari_bursa.dart';
import '../../core/broker/info_data_hilang.dart';
import '../../core/buy_sell/teks_siang.dart' show statusHargaSiang;
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/kondisi_pasar.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/pemindai/pasar_global.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart';
import '../../data/models/broker_models.dart';
import '../../data/models/news_item.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/repositories/providers.dart';
import '../detail/broker/data_broker.dart';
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
          .bar(s.simbol, jumlah: jumlahBarSparkline)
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

/// Ringkasan broker terbaru tiap saham ber-B (null bila belum ada data).
/// Hanya saham aktif dengan `broker_collect` benar; gagal baca satu saham
/// menjadi null untuk saham itu, bukan galat seluruh daftar.
final ringkasanBrokerBProvider =
    FutureProvider<List<({String kode, BrokerRingkasan? data})>>((ref) async {
      final wl = await ref.watch(watchlistProvider.future);
      final kode = [
        for (final i in wl)
          if (i.isActive != false && i.brokerCollect == true) i.ticker,
      ]..sort();
      final repo = ref.watch(brokerRepositoryProvider);
      return Future.wait([
        for (final k in kode)
          repo
              .ringkasan(k)
              .then<BrokerRingkasan?>((d) => d)
              .catchError((Object _) => null)
              .then((d) => (kode: k, data: d)),
      ]);
    }, retry: (_, _) => null);

/// Jumlah hari broker berstatus "perlu cek" dijumlahkan dari saham ber-B.
/// Saham yang cakupannya tidak terbaca (null) dilewati; null bila tak satu pun
/// terbaca, supaya "tidak ada data" tidak tampil sebagai 0.
int? totalPerluCek(Iterable<int?> perSaham) {
  final ada = [for (final n in perSaham) ?n];
  return ada.isEmpty ? null : ada.fold<int>(0, (a, b) => a + b);
}

/// Jumlah hari "perlu cek" broker (investor `all`) di seluruh saham ber-B,
/// dari `v_broker_streak` (cadangan: dihitung dari strip `v_broker_coverage`).
/// Gagal baca satu saham dilewati, bukan galat seluruh angka.
final perluCekBrokerBProvider = FutureProvider<int?>((ref) async {
  final wl = await ref.watch(watchlistProvider.future);
  final kode = [
    for (final i in wl)
      if (i.isActive != false && i.brokerCollect == true) i.ticker,
  ]..sort();
  final hasil = await Future.wait([
    for (final k in kode)
      ref
          .watch(infoDataBrokerProvider(k).future)
          .then<int?>(
            (info) =>
                info.streak?.jumlahPerluCek ??
                (info.hari.isEmpty
                    ? null
                    : info.hari
                          .where((h) => keadaanSel(h) == KeadaanSel.perluCek)
                          .length),
          )
          .catchError((Object _) => null),
  ]);
  return totalPerluCek(hasil);
}, retry: (_, _) => null);

/// Status baris broker dari [daftar] saham ber-B. Kosong bila tidak ada saham
/// ber-B atau tak satu pun punya data; sebagian bila hanya sebagian;
/// basi bila data terbaru tertinggal dari [acuan]; selain itu segar.
/// [perluCek] (null = tidak terbaca) ditambahkan ke keterangan; "0" berarti
/// terbaca dan tidak ada yang perlu dicek.
SumberStatus statusBrokerB(
  List<({String kode, BrokerRingkasan? data})> daftar,
  DateTime? acuan, {
  int? perluCek,
}) {
  if (daftar.isEmpty) {
    return const SumberStatus(
      status: FreshnessStatus.kosong,
      keterangan: 'tidak ada saham ber-B',
    );
  }
  final ada = [
    for (final d in daftar)
      if (d.data != null) d.data!,
  ];
  if (ada.isEmpty) {
    return const SumberStatus(
      status: FreshnessStatus.kosong,
      keterangan: 'belum ada data',
    );
  }
  final terbaru = ada
      .map((d) => d.tanggal)
      .reduce((a, b) => a.isAfter(b) ? a : b);
  final tertinggal = acuan == null || !acuan.isAfter(terbaru)
      ? 0
      : selisihHariBursa(terbaru, acuan);
  final status = ada.length < daftar.length
      ? FreshnessStatus.sebagian
      : tertinggal > 0
      ? FreshnessStatus.basi
      : FreshnessStatus.segar;
  return statusDenganKata(
    status: status,
    tanggal: terbaru,
    kata:
        '${ada.length} dari ${daftar.length} saham ber-B · '
        '${tanggalSingkat(terbaru)}'
        '${perluCek == null ? '' : ' · $perluCek perlu cek'}',
  );
}

/// Status baris "Angka harian saham": sumbernya sama dengan Kondisi pasar
/// ([statusKondisiPasar]). Keterangan memuat jumlah saham dan tanggal data;
/// belum ada daftar: "menunggu data harian (K3)".
SumberStatus statusAngkaHarian(List<BarisPemindai>? harian, DateTime? acuan) {
  if (harian == null || harian.isEmpty) {
    return const SumberStatus(
      status: FreshnessStatus.kosong,
      keterangan: 'menunggu data harian (K3)',
    );
  }
  final k = hitungKondisiPasar(harian);
  final status = statusKondisiPasar(k, acuan: acuan);
  final t = k.tanggalTerbaru;
  final lag = t == null || acuan == null ? 0 : selisihHariBursa(t, acuan);
  return statusDenganKata(
    status: status,
    tanggal: t,
    hariTertinggal: lag,
    kata:
        '${harian.length} saham${t == null ? '' : ' · ${tanggalSingkat(t)}'}'
        '${status == FreshnessStatus.basi && lag > 0 ? ' · ${teksTertinggal(lag)}' : ''}',
  );
}

/// Satu baris "Status data hari ini".
typedef BarisStatusData = ({String sumber, SumberStatus status});

/// Status data hari ini: satu baris per sumber, acuan IHSG (N10).
///
/// Baris broker dihitung dari ringkasan terbaru saham ber-B (batch tangkapan
/// baru); jumlah "perlu cek" dari `v_broker_streak` ([perluCekBrokerBProvider]).
final statusDataIhsgProvider = Provider<AsyncValue<List<BarisStatusData>>>((
  ref,
) {
  final sekarang = ref.watch(waktuSekarangProvider);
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
    final saham = statusAngkaHarian(harian, acuan);
    final berita = ref.watch(statusBeritaProvider).value;
    final semuaBerita = ref.watch(beritaSemuaProvider).value ?? const [];
    final sinyal = ref.watch(sinyalPasarProvider).value;
    final analisa = ref.watch(swingSemuaProvider).value;
    final brokerAsync = ref.watch(ringkasanBrokerBProvider);
    final brokerB = brokerAsync.value;
    final perluCek = ref.watch(perluCekBrokerBProvider).value;
    final siang = ref.watch(siangProvider);
    final hargaSiang = statusHargaSiang(
      status: siang.status,
      harga: siang.harga,
      putaran: siang.putaran,
      hariIni: siang.hariIni,
      refDate: acuan,
    );
    return [
      // LS7.
      (
        sumber: 'Harga siang',
        status: SumberStatus(
          status: hargaSiang.status,
          keterangan: hargaSiang.keterangan,
        ),
      ),
      (sumber: 'Harga IHSG (Yahoo)', status: harga),
      (sumber: 'Teknikal IHSG', status: harga),
      (sumber: 'Angka harian saham', status: saham),
      (
        sumber: 'Broker summary',
        status: brokerAsync.hasError
            ? const SumberStatus(
                status: FreshnessStatus.kosong,
                keterangan: 'gagal dibaca',
              )
            : brokerB == null
            ? const SumberStatus(
                status: FreshnessStatus.kosong,
                keterangan: 'memuat',
              )
            : statusBrokerB(brokerB, acuan, perluCek: perluCek),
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

/// Berita pasar: tanpa kode saham atau berlabel IHSG, 5 hari bursa terakhir
/// sebelum atau pada acuan, terbaru dulu. Panel menampilkan [batasBeritaPasar]
/// pertama; totalnya tetap dihitung dari seluruh hasil.
List<NewsItem> beritaPasar(List<NewsItem> semua, {required DateTime acuan}) {
  final awal = awalPeriode(acuan, hariBursaSimpanBerita);
  final hasil = [
    for (final b in semua)
      // Berita bertag saham sekaligus IHSG tetap berita pasar.
      if (b.menyebut(kodeIhsgYahoo) ||
          b.kodeSaham == null ||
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
