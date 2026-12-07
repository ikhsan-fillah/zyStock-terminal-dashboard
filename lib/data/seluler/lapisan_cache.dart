/// Aturan "tampilkan cache dulu, lalu segarkan" (R10) dan pencatatan keadaan
/// offline untuk satu sesi app.
///
/// - Bacaan pertama sebuah kunci: kalau ada cache, langsung dikembalikan dan
///   data server diambil di belakang. Hasilnya diumumkan lewat [kunciBaru],
///   lalu dipakai oleh bacaan berikutnya.
/// - Bacaan berikutnya: dari server; kalau gagal, kembali ke cache.
/// - Gagal tanpa cache: galat diteruskan (UI menampilkan "Coba lagi").
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show AuthException, AuthRetryableFetchException, PostgrestException;

import '../models/json_helper.dart';
import 'cache_json.dart';

/// Mengapa data server tidak didapat.
enum JenisGagal {
  /// Tidak sampai ke server (jaringan, batas waktu).
  offline,

  /// Server menjawab galat, atau jawabannya tidak bisa dibaca.
  server,
}

/// Mengelompokkan galat. Yang tidak pasti jaringan TIDAK disebut offline.
JenisGagal jenisGagal(Object galat) {
  // Diperiksa sebelum AuthException karena turunannya.
  if (galat is AuthRetryableFetchException) return JenisGagal.offline;
  if (galat is TimeoutException) return JenisGagal.offline;
  if (galat is PostgrestException ||
      galat is AuthException ||
      galat is ParsingGalat ||
      galat is Error) {
    return JenisGagal.server;
  }
  // Sisanya Exception dari lapisan jaringan (mis. ClientException).
  return galat is Exception ? JenisGagal.offline : JenisGagal.server;
}

/// Keadaan penyajian satu kunci.
class SajianCache {
  /// Membuat keadaan.
  const SajianCache({this.diambilPada, this.gagal});

  /// Waktu data yang ditampilkan diambil (UTC); null bila tidak ada data.
  final DateTime? diambilPada;

  /// Alasan data server tidak didapat; null bila berhasil atau belum dicoba.
  final JenisGagal? gagal;
}

/// Lapisan cache bersama semua repositori HP.
class LapisanCache extends ChangeNotifier {
  /// Membuat lapisan. [pemilik] mengembalikan id akun yang sedang masuk.
  LapisanCache({
    required this.cache,
    required this.pemilik,
    DateTime Function()? sekarang,
    this.batasWaktu = const Duration(seconds: 20),
  }) : _sekarang = sekarang ?? DateTime.now;

  /// Penyimpanan berkas.
  final CacheJson cache;

  /// Id akun saat ini, atau null bila belum masuk.
  final String? Function() pemilik;

  /// Batas tunggu satu permintaan (USULAN).
  final Duration batasWaktu;

  final DateTime Function() _sekarang;

  final Map<String, SajianCache> _sajian = {};
  final Map<String, Object?> _siap = {};
  final Set<String> _sudahDibaca = {};
  final _kunciBaru = StreamController<String>.broadcast();
  bool _ditutup = false;

  /// Kunci yang datanya baru saja datang dari server di belakang layar.
  Stream<String> get kunciBaru => _kunciBaru.stream;

  /// Keadaan satu kunci, atau null bila belum pernah dibaca.
  SajianCache? sajian(String kunci) => _sajian[kunci];

  /// Apakah ada bacaan yang gagal karena tidak sampai ke server.
  bool get offline => _sajian.values.any((s) => s.gagal == JenisGagal.offline);

  /// Apakah ada bacaan yang gagal di sisi server.
  bool get galatServer =>
      _sajian.values.any((s) => s.gagal == JenisGagal.server);

  /// Waktu ambil TERLAMA di antara data cache yang sedang dipakai karena
  /// gagal menyegarkan; null bila tidak ada.
  DateTime? get diambilTertinggal {
    DateTime? hasil;
    for (final s in _sajian.values) {
      final t = s.diambilPada;
      if (s.gagal == null || t == null) continue;
      if (hasil == null || t.isBefore(hasil)) hasil = t;
    }
    return hasil;
  }

  /// Membaca [kunci].
  Future<T> baca<T>({
    required String kunci,
    required Future<T> Function() dariServer,
    required Object? Function(T) keJson,
    required T Function(Object?) dariJson,
  }) async {
    final akun = pemilik();
    if (akun == null) return dariServer();

    if (_siap.containsKey(kunci)) return _siap.remove(kunci) as T;

    final entri = cache.baca(akun, kunci);
    final (T,)? tersimpan = _urai(entri, dariJson);

    if (_sudahDibaca.add(kunci) && tersimpan != null) {
      _catat(kunci, SajianCache(diambilPada: entri!.diambilPada));
      unawaited(
        _diBelakang(akun, kunci, entri.diambilPada, dariServer, keJson),
      );
      return tersimpan.$1;
    }

    try {
      return await _ambil(akun, kunci, dariServer, keJson);
    } on Object catch (galat) {
      _catat(
        kunci,
        SajianCache(
          diambilPada: tersimpan == null ? null : entri!.diambilPada,
          gagal: jenisGagal(galat),
        ),
      );
      if (tersimpan != null) return tersimpan.$1;
      rethrow;
    }
  }

  /// Cache yang tidak bisa diurai dianggap tidak ada.
  (T,)? _urai<T>(EntriCache? entri, T Function(Object?) dariJson) {
    if (entri == null) return null;
    try {
      return (dariJson(entri.data),);
    } on Object {
      return null;
    }
  }

  Future<T> _ambil<T>(
    String akun,
    String kunci,
    Future<T> Function() dariServer,
    Object? Function(T) keJson,
  ) async {
    final generasi = cache.generasi;
    final hasil = await dariServer().timeout(batasWaktu);
    // Keluar akun di tengah jalan: hasilnya tidak disimpan.
    if (generasi != cache.generasi) return hasil;
    // Server terjangkau lagi: tanda offline yang lama tidak berlaku.
    _sajian.updateAll(
      (_, s) => s.gagal == JenisGagal.offline
          ? SajianCache(diambilPada: s.diambilPada)
          : s,
    );
    final waktu = _sekarang().toUtc();
    cache.tulis(
      akun,
      kunci,
      keJson(hasil),
      diambilPada: waktu,
      generasi: generasi,
    );
    _catat(kunci, SajianCache(diambilPada: waktu));
    return hasil;
  }

  Future<void> _diBelakang<T>(
    String akun,
    String kunci,
    DateTime diambilLama,
    Future<T> Function() dariServer,
    Object? Function(T) keJson,
  ) async {
    final generasi = cache.generasi;
    try {
      final hasil = await _ambil(akun, kunci, dariServer, keJson);
      if (generasi != cache.generasi || _ditutup) return;
      _siap[kunci] = hasil;
      _kunciBaru.add(kunci);
    } on Object catch (galat) {
      if (generasi != cache.generasi) return;
      _catat(
        kunci,
        SajianCache(diambilPada: diambilLama, gagal: jenisGagal(galat)),
      );
    }
  }

  void _catat(String kunci, SajianCache sajian) {
    if (_ditutup) return;
    _sajian[kunci] = sajian;
    notifyListeners();
  }

  /// Membuang hasil belakang layar yang belum dipakai, sebelum menyegarkan
  /// semua supaya yang dibaca benar-benar dari server.
  void buangHasilTunggu() => _siap.clear();

  /// Keluar akun: hapus berkas dan lupakan keadaan sesi.
  void hapus() {
    cache.hapusSemua();
    _siap.clear();
    _sajian.clear();
    _sudahDibaca.clear();
    if (!_ditutup) notifyListeners();
  }

  @override
  void dispose() {
    _ditutup = true;
    unawaited(_kunciBaru.close());
    super.dispose();
  }
}
