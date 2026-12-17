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
  /// Tidak sampai ke server (jaringan putus).
  offline,

  /// Server menjawab galat, terlalu lama menjawab (batas waktu, K-R3 9 Des
  /// 2026), atau jawabannya tidak bisa dibaca.
  server,
}

/// Mengelompokkan galat. Yang tidak pasti jaringan TIDAK disebut offline.
///
/// Batas waktu ([TimeoutException]) bukan bukti HP tanpa jaringan: bisa saja
/// server atau gerbangnya yang lambat (mis. 504), jadi masuk [JenisGagal.server]
/// dan memakai tanda "GAGAL MEMPERBARUI" yang sudah ada (K-R3, 9 Des 2026).
///
/// [AuthRetryableFetchException] dari `gotrue` punya kode status hanya bila
/// server menjawab 500 ke atas, mis. 504 saat menyegarkan token: itu galat
/// server (REV13, 13 Des 2026). Tanpa kode status dianggap offline: permintaan
/// tidak sampai, atau (jarang) jawaban 2xx yang isinya tidak bisa diurai.
JenisGagal jenisGagal(Object galat) {
  // Diperiksa sebelum AuthException karena turunannya.
  if (galat is AuthRetryableFetchException) {
    return galat.statusCode == null ? JenisGagal.offline : JenisGagal.server;
  }
  if (galat is TimeoutException) return JenisGagal.server;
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

  /// Batas tunggu satu permintaan (PUTUSAN 7 Des 2026: 20 detik).
  final Duration batasWaktu;

  final DateTime Function() _sekarang;

  final Map<String, SajianCache> _sajian = {};
  final Map<String, Object?> _siap = {};
  final Set<String> _sudahDibaca = {};
  // Nomor permintaan terbaru per kunci.
  final Map<String, int> _urutan = {};
  final _kunciBaru = StreamController<String>.broadcast();
  bool _ditutup = false;

  /// Kunci yang perlu dibaca ulang: datanya baru datang di belakang layar,
  /// atau server terjangkau lagi padahal kunci itu masih memakai data lama.
  Stream<String> get kunciBaru => _kunciBaru.stream;

  /// Keadaan satu kunci, atau null bila belum pernah dibaca.
  SajianCache? sajian(String kunci) => _sajian[kunci];

  /// Kunci utama: yang menentukan banner (REV2, 9 Des 2026). Hanya bar harga
  /// (saham dan indeks) dan watchlist. Kesegaran yang gagal cukup tampil "-"
  /// di tag status, tidak membuat seluruh app tampil gagal.
  static bool kunciUtama(String kunci) =>
      kunci.startsWith('bar|') ||
      kunci.startsWith('makro|') ||
      kunci.startsWith('watchlist|');

  Iterable<SajianCache> get _sajianUtama => [
    for (final MapEntry(:key, :value) in _sajian.entries)
      if (kunciUtama(key)) value,
  ];

  /// Apakah ada bacaan UTAMA yang gagal karena tidak sampai ke server.
  bool get offline => _sajianUtama.any((s) => s.gagal == JenisGagal.offline);

  /// Apakah ada bacaan UTAMA yang gagal di sisi server (termasuk batas waktu).
  bool get galatServer => _sajianUtama.any((s) => s.gagal == JenisGagal.server);

  /// Waktu ambil TERLAMA di antara data cache utama yang sedang dipakai karena
  /// gagal menyegarkan; null bila tidak ada.
  DateTime? get diambilTertinggal {
    DateTime? hasil;
    for (final s in _sajianUtama) {
      final t = s.diambilPada;
      if (s.gagal == null || t == null) continue;
      if (hasil == null || t.isBefore(hasil)) hasil = t;
    }
    return hasil;
  }

  /// Membaca [kunci]. [batas] menggantikan [batasWaktu] untuk kunci ini
  /// (mis. kesegaran: 8 detik, K-R4 9 Des 2026). [langsung]: pembaca butuh
  /// lebih dari yang tersimpan (mis. bar lebih lama), jadi cache tidak
  /// ditampilkan lebih dulu; bila gagal, simpanan tetap menjadi cadangan.
  Future<T> baca<T>({
    required String kunci,
    required Future<T> Function() dariServer,
    required Object? Function(T) keJson,
    required T Function(Object?) dariJson,
    Duration? batas,
    bool langsung = false,
  }) async {
    final akun = pemilik();
    if (akun == null) return dariServer();

    if (_siap.containsKey(kunci)) return _siap.remove(kunci) as T;

    final entri = cache.baca(akun, kunci);
    final (T,)? tersimpan = _urai(entri, dariJson);

    final pertama = _sudahDibaca.add(kunci);
    if (!langsung && pertama && tersimpan != null) {
      _catat(kunci, SajianCache(diambilPada: entri!.diambilPada));
      unawaited(
        _diBelakang(akun, kunci, entri.diambilPada, dariServer, keJson, batas),
      );
      return tersimpan.$1;
    }

    final nomor = _mulai(kunci);
    try {
      return await _ambil(akun, kunci, nomor, dariServer, keJson, batas);
    } on Object catch (galat) {
      // Sudah ada permintaan lebih baru: kegagalan lama tidak dicatat.
      if (_usang(kunci, nomor)) {
        final terbaru = _urai(cache.baca(akun, kunci), dariJson) ?? tersimpan;
        if (terbaru != null) return terbaru.$1;
        rethrow;
      }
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

  int _mulai(String kunci) => _urutan[kunci] = (_urutan[kunci] ?? 0) + 1;

  bool _usang(String kunci, int nomor) => _urutan[kunci] != nomor;

  Future<T> _ambil<T>(
    String akun,
    String kunci,
    int nomor,
    Future<T> Function() dariServer,
    Object? Function(T) keJson,
    Duration? batas,
  ) async {
    final generasi = cache.generasi;
    final hasil = await dariServer().timeout(batas ?? batasWaktu);
    // Keluar akun di tengah jalan, atau sudah ada permintaan lebih baru.
    if (generasi != cache.generasi || _usang(kunci, nomor)) return hasil;
    // Sesi mati di tengah jalan: paket mengulang permintaan tanpa login dan
    // server menjawab kosong. Jawaban itu tidak boleh menimpa data yang baik.
    if (pemilik() != akun) throw const AuthException('Sesi berakhir');
    _pulihkan(kunci);
    final waktu = _sekarang().toUtc();
    // Tidak ditunggu: jalur baca tidak boleh menunggu berkas (REV6).
    unawaited(
      cache.tulisAsync(
        akun,
        kunci,
        keJson(hasil),
        diambilPada: waktu,
        generasi: generasi,
      ),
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
    Duration? batas,
  ) async {
    final generasi = cache.generasi;
    final nomor = _mulai(kunci);
    try {
      final hasil = await _ambil(akun, kunci, nomor, dariServer, keJson, batas);
      if (generasi != cache.generasi || _ditutup) return;
      if (_usang(kunci, nomor)) {
        // Pembaca lain pada kunci yang sama sudah mengambil lebih baru (REV7:
        // satu kunci per saham, dibaca beberapa layar). Hasil ini dibuang,
        // tetapi pembaca ini tetap harus tahu datanya sudah berganti.
        _kunciBaru.add(kunci);
        return;
      }
      _siap[kunci] = hasil;
      _kunciBaru.add(kunci);
    } on Object catch (galat) {
      if (generasi != cache.generasi || _usang(kunci, nomor)) return;
      _catat(
        kunci,
        SajianCache(diambilPada: diambilLama, gagal: jenisGagal(galat)),
      );
    }
  }

  /// Server terjangkau lagi. Tanda offline pada kunci tanpa data dihapus;
  /// kunci yang masih memakai data lama diminta dibaca ulang, dan tandanya
  /// baru hilang bila pembacaannya sendiri berhasil.
  void _pulihkan(String berhasil) {
    for (final MapEntry(:key, :value) in _sajian.entries.toList()) {
      if (key == berhasil || value.gagal != JenisGagal.offline) continue;
      if (value.diambilPada == null) {
        _sajian[key] = const SajianCache();
      } else if (!_ditutup) {
        _kunciBaru.add(key);
      }
    }
  }

  void _catat(String kunci, SajianCache sajian) {
    if (_ditutup) return;
    _sajian[kunci] = sajian;
    notifyListeners();
  }

  /// Menghapus tanda gagal semua kunci (data dan waktu ambilnya tetap).
  /// Dipanggil sebelum membaca ulang semua data ("Coba lagi", tarik, app
  /// dibuka lagi), supaya banner mengikuti percobaan TERBARU: yang gagal lagi
  /// memasang tandanya kembali, yang berhasil tidak meninggalkan tanda lama.
  void hapusTandaGagal() {
    var berubah = false;
    for (final MapEntry(:key, :value) in _sajian.entries.toList()) {
      if (value.gagal == null) continue;
      _sajian[key] = SajianCache(diambilPada: value.diambilPada);
      berubah = true;
    }
    if (berubah && !_ditutup) notifyListeners();
  }

  /// Membuang hasil belakang layar yang belum dipakai, sebelum menyegarkan
  /// semua supaya yang dibaca benar-benar dari server.
  void buangHasilTunggu() => _siap.clear();

  /// Melupakan keadaan sesi (berkas tetap ada). Permintaan yang masih berjalan
  /// dianggap usang.
  void lupakanSesi() {
    _siap.clear();
    _sajian.clear();
    _sudahDibaca.clear();
    _urutan.updateAll((_, nomor) => nomor + 1);
    if (!_ditutup) notifyListeners();
  }

  /// Keluar akun: hapus berkas dan lupakan keadaan sesi.
  void hapus() {
    cache.hapusSemua();
    lupakanSesi();
  }

  @override
  void dispose() {
    _ditutup = true;
    unawaited(_kunciBaru.close());
    super.dispose();
  }
}
