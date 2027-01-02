/// Pembungkus repositori live dengan cache. HP hanya membaca (K3).
library;

import '../../core/idx/kode_saham.dart';
import '../models/freshness_row.dart';
import '../models/price_bar.dart';
import '../models/swing_analisa.dart';
import '../models/swing_status.dart';
import '../models/watchlist_item.dart';
import '../repositories/harga_bar_lama.dart';
import '../repositories/harga_repository.dart';
import '../repositories/swing_repository.dart';
import '../repositories/watchlist_repository.dart';
import 'codec_cache.dart';
import 'lapisan_cache.dart';

/// Kunci cache per kueri.
abstract final class KunciCache {
  /// Bar harga satu kode: SATU kunci per saham, isinya jumlah bar terbesar yang
  /// pernah diambil (REV7, 9 Des 2026); pembaca yang butuh lebih sedikit
  /// mengambil ekornya. Indeks dan simbol makro diberi awalan lain supaya tidak
  /// ikut menghabiskan jatah [maksBerkasBar] saham.
  static String bar(String ticker) =>
      '${validasiKode(ticker) is KodeValid ? 'bar' : 'makro'}|$ticker';

  /// Baris kesegaran satu kode.
  static String kesegaran(String ticker) => 'kesegaran|$ticker';

  /// Salinan watchlist.
  static String watchlist({required bool hanyaAktif}) =>
      'watchlist|${hanyaAktif ? 'aktif' : 'semua'}';

  /// Analisa swing.
  static String swing(int batas) => 'swing|$batas';

  /// Status level swing.
  static const String statusSwing = 'swing_status';
}

/// Menyambung bar terbaru [baru] dengan bagian simpanan [lama] yang lebih tua
/// dari bar pertama [baru]. Simpanan dipakai hanya bila bersambung (bar
/// terakhirnya tidak mendahului bar pertama [baru]); selain itu [baru] saja.
List<PriceBar> gabungBarLama(List<PriceBar>? lama, List<PriceBar> baru) {
  if (lama == null || lama.isEmpty || baru.isEmpty) return baru;
  final awal = baru.first.tradeDate;
  if (lama.last.tradeDate.isBefore(awal)) return baru;
  return [
    for (final b in lama)
      if (b.tradeDate.isBefore(awal)) b,
    ...baru,
  ];
}

/// Batas tunggu baris kesegaran (K-R4, 9 Des 2026). Lebih pendek dari batas
/// permintaan lain (20 detik) supaya kesegaran yang lambat tidak menahan
/// ringkasan IHSG dan tag status; yang lewat batas tampil "sebagian" atau "-".
const Duration batasTungguKesegaran = Duration(seconds: 8);

/// Paling banyak berkas bar harga yang disimpan (PUTUSAN 7 Des 2026).
const int maksBerkasBar = 30;

/// Harga dengan cache.
class HargaRepositoryCache implements HargaRepository {
  /// Membungkus [asal]. [batasKesegaran] dapat dipendekkan di uji.
  HargaRepositoryCache(
    this.asal,
    this.lapisan, {
    this.batasKesegaran = batasTungguKesegaran,
  });

  // Hasil terakhir per kunci (milik generasi cache yang sama). Penulisan berkas
  // tidak ditunggu (REV6), jadi dua pembaca yang selesai berdekatan tidak boleh
  // saling menyusutkan simpanan: yang menyegarkan menyambung dengan ini.
  final Map<String, ({int generasi, List<PriceBar> bar})> _ingatan = {};

  // Kunci yang riwayatnya sudah habis (server memberi kurang dari yang diminta):
  // tidak perlu minta bar lebih lama lagi.
  final Set<String> _habis = {};

  /// Batas tunggu baris kesegaran; bar harga memakai batas lapisan.
  final Duration batasKesegaran;

  /// Repositori live.
  final HargaRepository asal;

  /// Lapisan cache.
  final LapisanCache lapisan;

  /// Bar yang tersimpan untuk [kunci] (terlama dulu), atau null.
  List<PriceBar>? _tersimpan(String kunci) {
    final akun = lapisan.pemilik();
    if (akun == null) return null;
    final ingat = _ingatan[kunci];
    if (ingat != null && ingat.generasi == lapisan.cache.generasi) {
      return ingat.bar;
    }
    final entri = lapisan.cache.baca(akun, kunci);
    if (entri == null) return null;
    try {
      return daftarDariJson(entri.data, PriceBar.fromJson);
    } on Object {
      return null;
    }
  }

  /// Menyegarkan: hanya [jumlah] bar TERBARU yang diunduh (yang dibutuhkan
  /// pembaca ini), lalu disambung dengan bagian lebih lama dari simpanan. Berkas
  /// satu-per-saham tidak menyusut ke jumlah pembaca terkecil, dan riwayat penuh
  /// yang sudah diunduh tidak diunduh lagi (REV7). Bila simpanan tidak
  /// bersambung dengan bar baru (terlalu lama tidak dibuka), dibuang.
  Future<List<PriceBar>> _segarkan(
    String ticker,
    String kunci,
    int jumlah,
  ) async {
    final generasi = lapisan.cache.generasi;
    final baru = await asal.bar(ticker, jumlah: jumlah);
    if (baru.length < jumlah) _habis.add(kunci);
    final hasil = gabungBarLama(_tersimpan(kunci), baru);
    _ingatan[kunci] = (generasi: generasi, bar: hasil);
    return hasil;
  }

  /// Menambah bar lebih lama: hanya selisihnya yang diunduh, lalu digabung
  /// dengan yang tersimpan. Tanpa kemampuan [HargaBarLama] atau tanpa simpanan,
  /// mengunduh [jumlah] bar penuh.
  Future<List<PriceBar>> _tambah(
    String ticker,
    String kunci,
    int jumlah,
  ) async {
    final ada = _tersimpan(kunci) ?? const <PriceBar>[];
    if (ada.length >= jumlah) return ada;
    final HargaRepository sumber = asal;
    final HargaBarLama? lama = sumber is HargaBarLama
        ? sumber as HargaBarLama
        : null;
    if (ada.isEmpty || lama == null) {
      final penuh = await asal.bar(ticker, jumlah: jumlah);
      if (penuh.length < jumlah) _habis.add(kunci);
      _ingatan[kunci] = (generasi: lapisan.cache.generasi, bar: penuh);
      return penuh;
    }
    final generasi = lapisan.cache.generasi;
    final butuh = jumlah - ada.length;
    final lebihLama = await lama.barSebelum(
      ticker,
      ada.first.tradeDate,
      jumlah: butuh,
    );
    if (lebihLama.length < butuh) _habis.add(kunci);
    // Simpanan bisa bertambah selagi menunggu: sambung dengan yang terbaru.
    final hasil = [...lebihLama, ...(_tersimpan(kunci) ?? ada)];
    _ingatan[kunci] = (generasi: generasi, bar: hasil);
    return hasil;
  }

  @override
  Future<List<PriceBar>> bar(String ticker, {int jumlah = 1300}) async {
    final kunci = KunciCache.bar(ticker);
    final ada = _tersimpan(kunci);
    // Simpanan lebih pendek dari yang diminta: ambil selisihnya sekarang
    // (tanpa cache lebih dulu dan tanpa cadangan yang terlalu pendek).
    final perluTambah =
        ada != null && ada.length < jumlah && !_habis.contains(kunci);
    var hasil = await lapisan.baca<List<PriceBar>>(
      kunci: kunci,
      langsung: perluTambah,
      dariServer: () => perluTambah
          ? _tambah(ticker, kunci, jumlah)
          : _segarkan(ticker, kunci, jumlah),
      keJson: (d) => [for (final b in d) barKeJson(b)],
      dariJson: (j) => daftarDariJson(j, PriceBar.fromJson),
    );
    // Hasil belakang layar milik pembaca lain bisa lebih pendek dari yang
    // diminta di sini: lengkapi sekali (riwayat habis tidak diminta lagi).
    if (hasil.length < jumlah && !_habis.contains(kunci)) {
      hasil = await lapisan.baca<List<PriceBar>>(
        kunci: kunci,
        langsung: true,
        dariServer: () => _tambah(ticker, kunci, jumlah),
        keJson: (d) => [for (final b in d) barKeJson(b)],
        dariJson: (j) => daftarDariJson(j, PriceBar.fromJson),
      );
    }
    final akun = lapisan.pemilik();
    if (akun != null) {
      lapisan.cache.pangkas(akun, awalan: 'bar|', maks: maksBerkasBar);
    }
    return hasil.length > jumlah ? hasil.sublist(hasil.length - jumlah) : hasil;
  }

  @override
  Future<FreshnessRow?> kesegaran(String ticker) => lapisan.baca<FreshnessRow?>(
    kunci: KunciCache.kesegaran(ticker),
    batas: batasKesegaran,
    dariServer: () => asal.kesegaran(ticker),
    keJson: (d) => d == null ? null : kesegaranKeJson(d),
    dariJson: (j) => j == null
        ? null
        : FreshnessRow.fromJson(Map<String, dynamic>.from(j as Map)),
  );
}

/// Watchlist dengan cache. Supabase tetap sumbernya; cache hanya salinan.
class WatchlistRepositoryCache implements WatchlistRepository {
  /// Membungkus [asal].
  const WatchlistRepositoryCache(this.asal, this.lapisan);

  /// Repositori live.
  final WatchlistRepository asal;

  /// Lapisan cache.
  final LapisanCache lapisan;

  @override
  Future<List<WatchlistItem>> baca({bool hanyaAktif = true}) =>
      lapisan.baca<List<WatchlistItem>>(
        kunci: KunciCache.watchlist(hanyaAktif: hanyaAktif),
        dariServer: () => asal.baca(hanyaAktif: hanyaAktif),
        keJson: (d) => [for (final w in d) watchlistKeJson(w)],
        dariJson: (j) => daftarDariJson(j, WatchlistItem.fromJson),
      );

  static Never _bacaSaja() => throw UnsupportedError(
    'Watchlist di HP hanya dibaca (PUTUSAN K3). Ubah lewat laptop.',
  );

  @override
  Future<HasilTulisWatchlist> tambah(String kode) async => _bacaSaja();

  @override
  Future<void> nonaktifkan(String kode) async => _bacaSaja();

  @override
  Future<void> ubahBroker(String kode, {required bool nilai}) async =>
      _bacaSaja();

  @override
  Future<void> ubahPilihan(String kode, {required bool nilai}) async =>
      _bacaSaja();
}

/// Analisa dan status swing dengan cache.
class SwingRepositoryCache implements SwingRepository {
  /// Membungkus [asal].
  const SwingRepositoryCache(this.asal, this.lapisan);

  /// Repositori live.
  final SwingRepository asal;

  /// Lapisan cache.
  final LapisanCache lapisan;

  @override
  Future<List<SwingAnalisa>> semua({
    int batas = SwingRepository.batasAnalisa,
  }) => lapisan.baca<List<SwingAnalisa>>(
    kunci: KunciCache.swing(batas),
    dariServer: () => asal.semua(batas: batas),
    keJson: (d) => [for (final a in d) swingKeJson(a)],
    dariJson: (j) => daftarDariJson(j, swingDariJson),
  );

  @override
  Future<List<SwingStatus>> statusSemua() => lapisan.baca<List<SwingStatus>>(
    kunci: KunciCache.statusSwing,
    dariServer: asal.statusSemua,
    keJson: (d) => [for (final s in d) statusSwingKeJson(s)],
    dariJson: (j) => daftarDariJson(j, SwingStatus.dariJson),
  );
}
