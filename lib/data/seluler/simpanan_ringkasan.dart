/// Ringkasan malam dan catatan pembandingnya di folder cache akun, sehingga
/// ikut terhapus saat keluar. Berisi data pasar, jadi bukan di preferences.
library;

import '../../core/seluler/ringkasan_malam.dart';
import 'cache_json.dart';

/// Penyimpanan ringkasan di atas [CacheJson].
class SimpananRingkasan {
  /// Membungkus [cache].
  const SimpananRingkasan(this.cache);

  static const String _kunciDaftar = 'ringkasan';
  static const String _kunciKeadaan = 'ringkasan_keadaan';

  /// Cache berkas.
  final CacheJson cache;

  /// Ringkasan tersimpan akun [pemilik], terbaru dulu.
  List<RingkasanMalam> daftar(String pemilik) {
    final isi = cache.baca(pemilik, _kunciDaftar)?.data;
    if (isi is! List) return const [];
    return [for (final x in isi) ?RingkasanMalam.dariJson(x)];
  }

  /// Catatan malam sebelumnya, atau null bila belum ada.
  KeadaanMalam? keadaan(String pemilik) {
    final isi = cache.baca(pemilik, _kunciKeadaan)?.data;
    if (isi is! Map) return null;
    try {
      return KeadaanMalam.dariJson(Map<String, dynamic>.from(isi));
    } on Object {
      return null;
    }
  }

  /// Menyimpan [ringkasan] dan [keadaan]. False bila gagal ditulis.
  bool simpan(
    String pemilik,
    RingkasanMalam ringkasan,
    KeadaanMalam keadaan, {
    required DateTime waktu,
  }) {
    final generasi = cache.generasi;
    final okDaftar = cache.tulis(
      pemilik,
      _kunciDaftar,
      [for (final r in tambahRiwayat(daftar(pemilik), ringkasan)) r.keJson()],
      diambilPada: waktu,
      generasi: generasi,
    );
    final okKeadaan = cache.tulis(
      pemilik,
      _kunciKeadaan,
      keadaan.keJson(),
      diambilPada: waktu,
      generasi: generasi,
    );
    return okDaftar && okKeadaan;
  }
}
