/// Pengaturan kecil app HP di `shared_preferences`. Hanya pengaturan: tidak ada
/// rahasia dan tidak ada data pasar. Tab terakhir sengaja tidak disimpan.
library;

import 'package:shared_preferences/shared_preferences.dart';

/// Daftar kunci yang diizinkan (PUTUSAN 7 Des 2026). Kunci lain ditolak paket dengan
/// [ArgumentError].
abstract final class KunciPengaturan {
  /// Kode saham terakhir di Detail.
  static const String sahamTerakhir = 'seluler.saham_terakhir';

  /// Saringan dan urutan riwayat jurnal (A10).
  static const String saringanJurnal = 'seluler.saringan_jurnal';

  /// Saklar per jenis notifikasi (A3).
  static const String notifRingkasanMalam = 'seluler.notif.ringkasan_malam';

  /// Saklar status level swing (A3).
  static const String notifStatusSwing = 'seluler.notif.status_swing';

  /// Saklar mendekati level (A3).
  static const String notifMendekatiLevel = 'seluler.notif.mendekati_level';

  /// Saklar BIG dan RITEL berubah (A3).
  static const String notifBigRitel = 'seluler.notif.big_ritel';

  /// Saklar perhatian baru (A3).
  static const String notifPerhatian = 'seluler.notif.perhatian_baru';

  /// Saklar kesegaran data (A3).
  static const String notifKesegaran = 'seluler.notif.kesegaran';

  /// Saklar ML, bawaan mati (A3).
  static const String notifMl = 'seluler.notif.ml';

  /// Saklar berita, bawaan mati (A3).
  static const String notifBerita = 'seluler.notif.berita';

  /// Saklar fundamental, bawaan mati (A3).
  static const String notifFundamental = 'seluler.notif.fundamental';

  /// Daftar kode saham yang dibisukan (A3).
  static const String notifDibisukan = 'seluler.notif.dibisukan';

  /// Jam ringkasan malam (A3).
  static const String notifJamRingkasan = 'seluler.notif.jam_ringkasan';

  /// Penanda dedup notifikasi (A3).
  static const String notifTerakhirDiberitahu =
      'seluler.notif.terakhir_diberitahu';

  /// Apakah izin notifikasi sudah pernah ditanyakan (A3).
  static const String izinNotifDitanya = 'seluler.izin_notif_ditanya';

  /// Seluruh kunci yang diizinkan.
  static const Set<String> semua = {
    sahamTerakhir,
    saringanJurnal,
    notifRingkasanMalam,
    notifStatusSwing,
    notifMendekatiLevel,
    notifBigRitel,
    notifPerhatian,
    notifKesegaran,
    notifMl,
    notifBerita,
    notifFundamental,
    notifDibisukan,
    notifJamRingkasan,
    notifTerakhirDiberitahu,
    izinNotifDitanya,
  };
}

final RegExp _kodeSaham = RegExp(r'^[A-Z]{4}$');

/// Akses bertipe ke pengaturan.
class PengaturanSeluler {
  /// Membungkus [simpan] yang sudah dibatasi ke [KunciPengaturan.semua].
  const PengaturanSeluler(this.simpan);

  /// Membuka penyimpanan dengan daftar kunci yang diizinkan.
  static Future<PengaturanSeluler> buka() async => PengaturanSeluler(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: KunciPengaturan.semua,
      ),
    ),
  );

  /// Penyimpanan di baliknya.
  final SharedPreferencesWithCache simpan;

  /// Kode saham terakhir di Detail, atau null. Isi yang bukan kode saham
  /// diabaikan.
  String? get sahamTerakhir {
    final nilai = simpan.get(KunciPengaturan.sahamTerakhir);
    return nilai is String && _kodeSaham.hasMatch(nilai) ? nilai : null;
  }

  /// Mengingat [kode]. Indeks dan teks yang bukan kode saham tidak disimpan.
  Future<void> simpanSahamTerakhir(String kode) async {
    if (!_kodeSaham.hasMatch(kode)) return;
    await simpan.setString(KunciPengaturan.sahamTerakhir, kode);
  }
}
