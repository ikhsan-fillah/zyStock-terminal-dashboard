/// Alur pemeriksaan malam (rangkuman bagian 6). Hanya membaca server.
///
/// Bacaan pentingnya sengaja TIDAK lewat `LapisanCache`: cadangan cache saat
/// offline akan menghasilkan ringkasan dari data lama. Cache watchlist dan
/// analisa diisi setelah bacaan server berhasil (R9).
library;

import 'dart:async';

import '../../core/seluler/ambang_mendekati.dart';
import '../../core/berita/hari_bursa.dart';
import '../../core/broker/kategori_broker.dart';
import '../../core/broker/perhatian.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/orbit/orbit_model.dart';
import '../../core/seluler/jadwal_ringkasan.dart';
import '../../core/seluler/ringkasan_malam.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/status_sentuh.dart';
import '../models/swing_analisa.dart';
import '../models/swing_status.dart';
import '../models/watchlist_item.dart';
import '../repositories/permintaan_analisa_repository.dart';
import '../repositories/catatan_maju_repository.dart';
import '../repositories/harga_repository.dart';
import '../repositories/harga_siang_repository.dart';
import '../repositories/orbit_repository.dart';
import '../repositories/ringkasan_repository.dart';
import '../repositories/swing_repository.dart';
import '../repositories/watchlist_repository.dart';
import 'cache_json.dart';
import 'catatan_galat.dart';
import 'codec_cache.dart';
import 'penanda_keluar.dart';
import 'pengaturan_seluler.dart';
import 'pengirim_notifikasi.dart';
import 'repositori_cache.dart';
import 'simpanan_ringkasan.dart';

/// Repositori yang dibaca pemeriksaan malam.
class SumberRingkasan {
  /// Membuat sumber.
  const SumberRingkasan({
    required this.swing,
    required this.watchlist,
    required this.harga,
    required this.ringkasan,
    required this.orbit,
    this.permintaan,
    this.hargaSiang,
    this.catatanMaju,
  });

  /// Harga siang dan titik siang (hanya pemeriksaan jam bursa).
  final HargaSiangRepository? hargaSiang;
  final CatatanMajuRepository? catatanMaju;

  /// Antrean analisa otomatis (hanya dipakai tugas pantau analisa).
  final PermintaanAnalisaRepository? permintaan;

  /// Analisa dan status swing.
  final SwingRepository swing;

  /// Watchlist.
  final WatchlistRepository watchlist;

  /// Bar harga.
  final HargaRepository harga;

  /// Kesegaran dan cakupan broker.
  final RingkasanRepository ringkasan;

  /// Angka harian semua saham.
  final OrbitRepository orbit;
}

/// Hasil membuka sesi di isolate latar.
sealed class SesiLatar {
  const SesiLatar();
}

/// Sesi siap dipakai.
class SesiSiap extends SesiLatar {
  /// Membuat sesi siap.
  const SesiSiap({required this.userId, required this.sumber, this.tutup});

  /// Pemilik sesi.
  final String userId;

  /// Repositori dengan sesi itu.
  final SumberRingkasan sumber;

  /// Membereskan klien.
  final Future<void> Function()? tutup;
}

/// Belum pernah masuk, atau sudah keluar.
class SesiTidakAda extends SesiLatar {
  /// Membuat hasil.
  const SesiTidakAda();
}

/// Refresh token ditolak server: harus masuk ulang.
class SesiBerakhir extends SesiLatar {
  /// Membuat hasil.
  const SesiBerakhir();
}

/// Gangguan sementara (mis. jaringan): coba lagi nanti.
class SesiTertunda extends SesiLatar {
  /// Membuat hasil.
  const SesiTertunda();
}

/// Hasil satu pemeriksaan.
enum HasilPeriksa {
  /// Saklar induk mati.
  dimatikan,

  /// Di luar waktu, bukan hari bursa, atau sudah dibuat.
  bukanWaktunya,

  /// Tidak ada sesi login.
  tanpaSesi,

  /// Sesi berakhir; sudah diberi tahu satu kali.
  sesiBerakhir,

  /// Gagal membaca atau menyimpan; coba lagi.
  cobaLagi,

  /// Data hari itu belum lengkap dan belum 22.15.
  menungguData,

  /// Ringkasan dibuat dan notifikasi dikirim.
  terkirim,

  /// Ringkasan dibuat; notifikasi tidak diizinkan atau gagal.
  tersimpanTanpaNotifikasi;

  /// Apakah WorkManager diminta mencoba lagi dengan jeda. Menunggu data tidak:
  /// jeda ulangnya berlipat ganda dan bisa melompati 22.15, jadi cukup
  /// menunggu pemeriksaan berkala berikutnya.
  bool get perluDiulang => this == cobaLagi;
}

/// Jumlah bar yang cukup untuk menghitung umur sebelum entry.
const int _barUmur = batasBarSebelumEntry + 5;

/// Menjalankan satu pemeriksaan malam.
class PemeriksaMalam {
  /// Membuat pemeriksa.
  PemeriksaMalam({
    required this.pengaturan,
    required this.cache,
    required this.penanda,
    required this.catatan,
    required this.notifikasi,
    required this.bukaSesi,
    DateTime Function()? sekarang,
    this.batasWaktu = const Duration(seconds: 30),
  }) : sekarang = sekarang ?? DateTime.now;

  /// Pengaturan pengguna.
  final PengaturanSeluler pengaturan;

  /// Cache berkas.
  final CacheJson cache;

  /// Penanda keluar akun.
  final PenandaKeluar penanda;

  /// Log galat.
  final CatatanGalat catatan;

  /// Pengirim notifikasi.
  final PengirimNotifikasi notifikasi;

  /// Membuka sesi login tersimpan.
  final Future<SesiLatar> Function() bukaSesi;

  /// Jam.
  final DateTime Function() sekarang;

  /// Batas tunggu tiap bacaan.
  final Duration batasWaktu;

  /// Menjalankan pemeriksaan.
  ///
  /// [uji] (hanya dipakai build debug) mengabaikan jadwal dan penantian data,
  /// lalu mengirim notifikasi TANPA menyimpan apa pun, untuk memeriksa sesi dan
  /// bacaan di isolate latar.
  Future<HasilPeriksa> jalankan({bool uji = false}) async {
    final waktu = sekarang();
    if (!uji && !pengaturan.ringkasanMalam) return HasilPeriksa.dimatikan;
    await pengaturan.catatPemeriksaan(waktu);
    final jadwal = periksaJadwal(
      waktu,
      terakhirDikirim: pengaturan.ringkasanTerakhir,
      menitMulai: pengaturan.jamRingkasan,
    );
    if (!uji) {
      if (!jadwal.jalan) return HasilPeriksa.bukanWaktunya;
      if (pengaturan.sesiBerakhirDiberitahu) return HasilPeriksa.sesiBerakhir;
    }
    final tanda = penanda.baca();

    final SesiLatar sesi;
    try {
      sesi = await bukaSesi();
    } on Object catch (e) {
      catatan.catat('buka sesi', e, waktu: waktu);
      return HasilPeriksa.cobaLagi;
    }
    switch (sesi) {
      case SesiTidakAda():
        return HasilPeriksa.tanpaSesi;
      case SesiTertunda():
        return HasilPeriksa.cobaLagi;
      case SesiBerakhir():
        await pengaturan.aturSesiBerakhirDiberitahu(true);
        await _kirim(() => notifikasi.masukUlang(), waktu);
        return HasilPeriksa.sesiBerakhir;
      case SesiSiap():
        try {
          return await _susun(sesi, jadwal, waktu, tanda, uji: uji);
        } on Object catch (e) {
          catatan.catat('ringkasan', e, waktu: waktu);
          return HasilPeriksa.cobaLagi;
        } finally {
          try {
            await sesi.tutup?.call();
          } on Object {
            // Klien dibuang bersama isolate.
          }
        }
    }
  }

  Future<bool> _kirim(Future<void> Function() kirim, DateTime waktu) async {
    try {
      if (!await notifikasi.diizinkan()) return false;
      await kirim();
      return true;
    } on Object catch (e) {
      catatan.catat('kirim notifikasi', e, waktu: waktu);
      return false;
    }
  }

  /// Bacaan pelengkap: gagal berarti bagiannya ditulis "-".
  Future<T?> _coba<T>(
    String tahap,
    Future<T> Function() baca,
    DateTime waktu,
  ) async {
    try {
      return await baca().timeout(batasWaktu);
    } on Object catch (e) {
      catatan.catat(tahap, e, waktu: waktu);
      return null;
    }
  }

  Future<HasilPeriksa> _susun(
    SesiSiap sesi,
    JadwalRingkasan jadwal,
    DateTime waktu,
    int tanda, {
    required bool uji,
  }) async {
    final s = sesi.sumber;
    // Mode uji boleh dijalankan kapan saja: pakai hari bursa terakhir.
    final tanggal = uji ? hariKerjaTerakhir(jadwal.tanggal) : jadwal.tanggal;

    final analisa = await s.swing.semua().timeout(batasWaktu);
    final status = await s.swing.statusSemua().timeout(batasWaktu);
    final watchlist = await s.watchlist.baca().timeout(batasWaktu);
    if (!uji) _isiCache(sesi.userId, analisa, status, watchlist, waktu, tanda);

    final aktif = [
      for (final w in watchlist)
        if (w.aktif) w,
    ];
    final digantikan = {for (final a in analisa) ?a.menggantikanId};
    final berjalan = [
      for (final a in analisa)
        if (a.id != null && !digantikan.contains(a.id)) a,
    ];
    final petaStatus = {for (final x in status) x.swingId: x};
    // Analisa yang sudah selesai tidak dihitung: sahamnya bisa sudah tidak
    // dikumpulkan harganya.
    final kode = <String>{
      kodeIhsgYahoo,
      for (final w in aktif) w.ticker,
      for (final a in berjalan)
        if (_terbuka(petaStatus[a.id]?.status)) a.ticker,
    }.toList();
    final segar = {
      for (final f in await s.ringkasan.kesegaran(kode).timeout(batasWaktu))
        f.ticker: f,
    };
    bool masuk(String k) {
      final t = segar[k]?.lastDate;
      return t != null && !_hari(t).isBefore(tanggal);
    }

    final sahamB = [
      for (final w in aktif)
        if (w.brokerCollect == true) w.ticker,
    ];
    final broker = await _coba(
      'broker',
      () => s.ringkasan.brokerMasuk(tanggal, sahamB),
      waktu,
    );
    final orbit = await _coba('angka harian', s.orbit.baca, waktu);
    final angka = <String, OrbitHari>{
      for (final x in orbit?.saham ?? const <OrbitSaham>[])
        if (x.pada(0) case final h?)
          if (h.tanggal != null && _hari(h.tanggal!) == tanggal) x.kode: h,
    };

    // Status yang belum selesai tetapi belum memakai bar tanggal data masih
    // hasil kemarin, walau `dievaluasi_pada` hari ini.
    bool tertinggal(SwingAnalisa a) {
      final st = petaStatus[a.id];
      if (st == null || !_terbuka(st.status)) return false;
      if (!_hari(a.tanggal).isBefore(tanggal) || !masuk(a.ticker)) return false;
      final bar = st.barTerakhir;
      return bar == null || _hari(bar).isBefore(tanggal);
    }

    final kesegaran = KesegaranRingkasan(
      harga: _statusHarga(kode.where(masuk).length, kode.length),
      ihsgMasuk: masuk(kodeIhsgYahoo),
      statusSwing: _statusSwing(
        berjalan,
        status,
        petaStatus,
        tanggal,
        tertinggal,
      ),
      brokerMasuk: broker == null ? null : sahamB.where(broker.contains).length,
      brokerTotal: sahamB.length,
      angkaMasuk: aktif.isEmpty || aktif.any((w) => angka[w.ticker] != null),
    );
    if (!uji && !kesegaran.dataUtamaMasuk && !jadwal.lewatBatasTunggu) {
      return HasilPeriksa.menungguData;
    }

    final pantau = <AnalisaPantau>[];
    final ambang = pengaturan.ambangMendekati;
    for (final a in analisa) {
      final id = a.id;
      if (id == null) continue;
      final st = petaStatus[id];
      final lama = digantikan.contains(id);
      var tutup = angka[a.ticker]?.tutup;
      int? bar;
      final menunggu = st?.status == StatusSentuh.menungguEntry;
      // Ambang longgar (JR8) menghitung juga yang tidak ditandai server.
      final butuhTutup =
          tutup == null &&
          (st?.mendekatiLevel == true ||
              (ambang > ambangBawaan && st != null && _terbuka(st.status)));
      if (!lama && masuk(a.ticker) && (menunggu || butuhTutup)) {
        final riwayat = await _coba(
          'bar harga',
          () => s.harga.bar(a.ticker, jumlah: _barUmur),
          waktu,
        );
        if (riwayat != null) {
          final sampai = [
            for (final b in riwayat)
              if (!_hari(b.tradeDate).isAfter(tanggal)) b,
          ];
          bar = sampai
              .where((b) => _hari(b.tradeDate).isAfter(_hari(a.tanggal)))
              .length;
          if (sampai.isNotEmpty && _hari(sampai.last.tradeDate) == tanggal) {
            tutup ??= sampai.last.close;
          }
        }
      }
      final satu = AnalisaPantau(
        id: id,
        kode: a.ticker,
        status: st?.status,
        tutup: tutup,
        zonaBawah: a.zonaBawah,
        zonaAtas: a.zonaAtas,
        sl: a.sl,
        tp1: a.tp1,
        tp2: a.tp2,
        tp1SudahTersentuh: st?.tp1Tanggal != null,
        barSetelahAcuan: bar,
        digantikan: lama,
        keluarAntrean: st?.keluarAntrean ?? false,
      );
      final dekat =
          mendekatiAmbang(
            penanda: st?.mendekatiLevel == true,
            persen: levelTerdekat(satu)?.persen,
            ambang: ambang,
          ) &&
          !tertinggal(a);
      pantau.add(satu.denganMendekati(dekat));
    }

    final saham = [
      for (final w in aktif)
        _saham(w, angka[w.ticker], broker?.contains(w.ticker) ?? false),
    ];

    final simpanan = SimpananRingkasan(cache);
    final hasil = susunRingkasan(
      tanggal: tanggal,
      disusunPada: waktu,
      analisa: pantau,
      saham: saham,
      kesegaran: kesegaran,
      aktif: pengaturan.bagianAktif,
      dibisukan: pengaturan.dibisukan.toSet(),
      sebelum: simpanan.keadaan(sesi.userId),
      ambang: ambang,
    );

    if (uji) {
      final terkirim = await _kirim(
        () => notifikasi.ringkasan(hasil.ringkasan, uji: true),
        waktu,
      );
      return terkirim
          ? HasilPeriksa.terkirim
          : HasilPeriksa.tersimpanTanpaNotifikasi;
    }

    // Keluar akun selagi berjalan: jangan menulis, atau hapus lagi.
    if (penanda.baca() != tanda) return HasilPeriksa.tanpaSesi;
    final tersimpan = simpanan.simpan(
      sesi.userId,
      hasil.ringkasan,
      hasil.keadaan,
      waktu: waktu,
    );
    if (penanda.baca() != tanda) {
      cache.hapusSemua();
      return HasilPeriksa.tanpaSesi;
    }
    if (!tersimpan) return HasilPeriksa.cobaLagi;
    await pengaturan.catatRingkasan(tanggal);

    return await _kirim(() => notifikasi.ringkasan(hasil.ringkasan), waktu)
        ? HasilPeriksa.terkirim
        : HasilPeriksa.tersimpanTanpaNotifikasi;
  }

  void _isiCache(
    String pemilik,
    List<SwingAnalisa> analisa,
    List<SwingStatus> status,
    List<WatchlistItem> watchlist,
    DateTime waktu,
    int tanda,
  ) {
    if (penanda.baca() != tanda) return;
    final generasi = cache.generasi;
    void tulis(String kunci, Object data) => cache.tulis(
      pemilik,
      kunci,
      data,
      diambilPada: waktu,
      generasi: generasi,
    );
    tulis(KunciCache.swing(SwingRepository.batasAnalisa), [
      for (final a in analisa) swingKeJson(a),
    ]);
    tulis(KunciCache.statusSwing, [
      for (final x in status) statusSwingKeJson(x),
    ]);
    tulis(KunciCache.watchlist(hanyaAktif: true), [
      for (final w in watchlist) watchlistKeJson(w),
    ]);
    if (penanda.baca() != tanda) cache.hapusSemua();
  }
}

DateTime _hari(DateTime t) => DateTime.utc(t.year, t.month, t.day);

FreshnessStatus _statusHarga(int masuk, int total) {
  if (total == 0) return FreshnessStatus.kosong;
  if (masuk == 0) return FreshnessStatus.basi;
  return masuk < total ? FreshnessStatus.sebagian : FreshnessStatus.segar;
}

/// Belum selesai: belum dinilai, menunggu, entry, atau TP1.
bool _terbuka(StatusSentuh? s) =>
    s == null ||
    s == StatusSentuh.menungguEntry ||
    s == StatusSentuh.entryTersentuh ||
    s == StatusSentuh.tp1Tersentuh;

FreshnessStatus _statusSwing(
  List<SwingAnalisa> berjalan,
  List<SwingStatus> status,
  Map<String, SwingStatus> peta,
  DateTime tanggal,
  bool Function(SwingAnalisa) tertinggal,
) {
  // Server hanya mengevaluasi analisa yang levelnya lengkap.
  final dinilai = berjalan.where((a) => a.saran != null).toList();
  if (dinilai.isEmpty) return FreshnessStatus.kosong;
  final terbaru = status
      .map((x) => x.dievaluasiPada)
      .nonNulls
      .fold<DateTime?>(null, (m, t) => m == null || t.isAfter(m) ? t : m);
  if (terbaru == null || tanggalWib(terbaru).isBefore(tanggal)) {
    return FreshnessStatus.basi;
  }
  return dinilai.every((a) => peta.containsKey(a.id) && !tertinggal(a))
      ? FreshnessStatus.segar
      : FreshnessStatus.sebagian;
}

SahamPantau _saham(WatchlistItem w, OrbitHari? hari, bool brokerMasuk) {
  var big = ArahKelompok.tidak;
  var ritel = ArahKelompok.tidak;
  final perhatian = <JenisPerhatianBaru>{};
  for (final a in hari?.alasan ?? const <AlasanPerhatian>[]) {
    final arah = switch (a.arah) {
      ArahKategori.akumulasi => ArahKelompok.akum,
      ArahKategori.distribusi => ArahKelompok.dist,
      _ => ArahKelompok.tidak,
    };
    switch (a.jenis) {
      case JenisAlasan.big:
        big = arah;
      case JenisAlasan.ritel:
        ritel = arah;
      case JenisAlasan.stochRsi:
        perhatian.add(
          a.teks.contains('>')
              ? JenisPerhatianBaru.stochAtas
              : JenisPerhatianBaru.stochBawah,
        );
      case JenisAlasan.ubahHarian:
        final ubah = hari?.ubahPct;
        if (ubah != null) {
          perhatian.add(
            ubah > 0 ? JenisPerhatianBaru.naik4 : JenisPerhatianBaru.turun4,
          );
        }
      case JenisAlasan.lain:
        break;
    }
  }
  return SahamPantau(
    kode: w.ticker,
    adaB: w.brokerCollect == true,
    angkaTerbaru: hari != null,
    brokerMasuk: brokerMasuk,
    big: big,
    ritel: ritel,
    perhatian: perhatian,
  );
}
