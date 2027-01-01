/// Pemeriksaan jam bursa (MN2, MN9 sampai MN17). Hanya membaca server; yang
/// ditulis hanya catatan di HP.
library;

import 'dart:async';

import '../../core/berita/hari_bursa.dart';
import '../../core/berita/libur_bursa.dart';
import '../../core/buy_sell/status_siang.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/notifikasi_bursa.dart';
import '../../core/swing/analisa_b/hari_wib.dart';
import '../models/catatan_maju.dart';
import '../models/harga_siang.dart';
import '../models/watchlist_item.dart';
import 'catatan_galat.dart';
import 'pemeriksa_malam.dart';
import 'penanda_keluar.dart';
import 'pengaturan_seluler.dart';
import 'pengirim_notifikasi.dart';

/// WL15. Saham aktif berbintang. Data lama tanpa `pilihan` memakai daftar
/// Broker.
List<String> kodeWatchlistSaya(List<WatchlistItem> daftar) {
  final aktif = [
    for (final i in daftar)
      if (i.isActive != false && !isIndeks(i.ticker)) i,
  ];
  final adaKolom = aktif.any((i) => i.pilihan != null);
  return [
    for (final i in aktif)
      if (adaKolom ? i.pilihan == true : i.brokerCollect == true) i.ticker,
  ];
}

/// MN2. Hari bursa dengan kalender yang tercatat, 09.10 sampai 16.50 WIB.
bool waktuPeriksaBursa(DateTime sekarang) {
  final w = sekarang.toUtc().add(const Duration(hours: 7));
  final hari = DateTime.utc(w.year, w.month, w.day);
  final menit = w.hour * 60 + w.minute;
  return kalenderLiburTersedia(hari) &&
      hariKerja(hari) &&
      menit >= 9 * 60 + 10 &&
      menit <= 16 * 60 + 50;
}

/// Hasil satu pemeriksaan jam bursa.
enum HasilBursa {
  dimatikan,
  bukanWaktunya,
  tanpaIzin,
  tanpaSesi,
  sesiBerakhir,
  gagal,
  diam,
  terkirim,
}

/// Menjalankan satu pemeriksaan. Tidak pernah melempar.
class PemeriksaBursa {
  PemeriksaBursa({
    required this.pengaturan,
    required this.penanda,
    required this.catatan,
    required this.notifikasi,
    required this.bukaSesi,
    DateTime Function()? sekarang,
    this.batasWaktu = const Duration(seconds: 20),
  }) : sekarang = sekarang ?? DateTime.now;

  final PengaturanSeluler pengaturan;
  final PenandaKeluar penanda;
  final CatatanGalat catatan;
  final PengirimNotifikasi notifikasi;
  final Future<SesiLatar> Function() bukaSesi;
  final DateTime Function() sekarang;
  final Duration batasWaktu;

  Future<HasilBursa> jalankan() async {
    final waktu = sekarang();
    try {
      // MN2. Semua syarat ini diperiksa sebelum sesi dibuka.
      if (!pengaturan.jamBursa) return HasilBursa.dimatikan;
      if (!waktuPeriksaBursa(waktu)) return HasilBursa.bukanWaktunya;
      if (pengaturan.sesiBerakhirDiberitahu) return HasilBursa.sesiBerakhir;
      if (!await notifikasi.diizinkan()) return HasilBursa.tanpaIzin;
      final tanda = penanda.baca();
      final sesi = await bukaSesi();
      switch (sesi) {
        case SesiTidakAda():
          return HasilBursa.tanpaSesi;
        case SesiTertunda():
          return HasilBursa.gagal;
        case SesiBerakhir():
          await pengaturan.aturSesiBerakhirDiberitahu(true);
          await notifikasi.masukUlang();
          return HasilBursa.sesiBerakhir;
        case SesiSiap():
          try {
            return await _periksa(sesi.sumber, waktu, tanda);
          } finally {
            try {
              await sesi.tutup?.call();
            } on Object {
              // Klien dibuang bersama isolate.
            }
          }
      }
    } on Object catch (e) {
      catatan.catat('jam bursa', e, waktu: waktu);
      return HasilBursa.gagal;
    }
  }

  Future<HasilBursa> _periksa(
    SumberRingkasan s,
    DateTime waktu,
    int tanda,
  ) async {
    final siang = s.hargaSiang;
    final titikRepo = s.catatanMaju;
    if (siang == null || titikRepo == null) return HasilBursa.diam;
    final awal = awalHariWib(waktu);
    final w = waktu.toUtc().add(const Duration(hours: 7));
    final hariIni = DateTime.utc(w.year, w.month, w.day);

    final kode = kodeWatchlistSaya(
      await s.watchlist.baca().timeout(batasWaktu),
    );
    final putaran = await siang.putaranSejak(awal).timeout(batasWaktu);
    final status = statusSiang(
      tabelAda: putaran != null,
      putaran: putaran ?? const [],
      sekarang: waktu,
    );
    // MN17. Harga dibaca sekali untuk semua saham.
    final harga = {
      for (final h in await siang.harga().timeout(batasWaktu)) h.kode: h,
    };
    final refDate = [
      for (final f
          in await s.ringkasan.kesegaran([kodeIhsgYahoo]).timeout(batasWaktu))
        if (f.ticker == kodeIhsgYahoo) f.refDate,
    ].firstOrNull;
    final titik = await titikRepo.titik().timeout(batasWaktu);
    final milik = kode.toSet();
    final potret = <String, List<PotretSiang>>{
      for (final k in {
        for (final t in titik ?? const <TitikSiang>[])
          if (milik.contains(t.kode)) t.kode,
      })
        k: await siang.potret(k, sesudah: awal).timeout(batasWaktu),
    };

    final hasil = periksaBursa(
      watchlist: kode,
      harga: harga,
      potret: potret,
      titik: titik,
      refDate: refDate,
      hariIni: hariIni,
      sekarang: waktu,
      status: status,
      batas: pengaturan.batasBursa,
      kabarGerak: pengaturan.bursaGerak,
      kabarTanda: pengaturan.bursaTanda,
      kabarGugur: pengaturan.bursaGugur,
      daftar: pengaturan.daftarBursa,
    );
    // Akun bisa keluar saat pemeriksaan berjalan.
    if (penanda.baca() != tanda) return HasilBursa.diam;
    final isi = hasil.notifikasi;
    if (isi == null) {
      await pengaturan.simpanDaftarBursa(hasil.daftar);
      return HasilBursa.diam;
    }
    // MN12. Tampil dulu; bila gagal, daftar tidak disimpan.
    await notifikasi.bursa(isi);
    await pengaturan.simpanDaftarBursa(hasil.daftar);
    final diolah = [
      for (final p in putaran ?? const <PutaranSiang>[]) ?p.diolah,
    ].lastOrNull;
    if (diolah != null) {
      await pengaturan.catatTepatBursa((diolah: diolah, tampil: sekarang()));
    }
    return HasilBursa.terkirim;
  }
}
