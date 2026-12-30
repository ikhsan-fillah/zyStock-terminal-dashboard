/// Cache berkas JSON untuk data terakhir (PUTUSAN K5, tanpa Drift). Satu berkas
/// per kunci kueri, dipisah per pemilik akun.
///
/// Pembacaan sengaja sinkron: berkasnya kecil dan mudah diuji tanpa plugin.
/// Penulisan dari jalur baca ([CacheJson.tulisAsync]) tidak ditunggu dan tidak
/// memblokir UI (REV6, 9 Des 2026); [CacheJson.tulis] sinkron tinggal untuk
/// berkas kecil yang hasilnya langsung dipakai (ringkasan malam, pemeriksa).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Isi satu berkas cache.
class EntriCache {
  /// Membuat entri.
  const EntriCache({required this.diambilPada, required this.data});

  /// Waktu data diambil dari server (UTC).
  final DateTime diambilPada;

  /// Data JSON apa adanya.
  final Object? data;
}

/// Cache di folder [akar]. [akar] harus folder khusus cache: [hapusSemua]
/// menghapus seluruh isinya.
class CacheJson {
  /// Membuat cache.
  CacheJson(this.akar);

  /// Versi bentuk berkas. Berkas versi lain dianggap tidak ada.
  static const int versi = 1;

  /// Folder cache.
  final Directory akar;

  int _generasi = 0;

  /// Penanda generasi. Ambil SEBELUM meminta data ke server, lalu berikan ke
  /// [tulis]: bila di antaranya cache dihapus (keluar akun), tulisan dibatalkan.
  int get generasi => _generasi;

  /// Nama aman untuk berkas; karakter di luar daftar ditulis `~hh`.
  static String namaAman(String teks) {
    final hasil = StringBuffer();
    for (final b in utf8.encode(teks)) {
      final c = String.fromCharCode(b);
      if (RegExp(r'[A-Za-z0-9._-]').hasMatch(c)) {
        hasil.write(c);
      } else {
        hasil.write('~${b.toRadixString(16).padLeft(2, '0')}');
      }
    }
    return hasil.toString();
  }

  Directory _folder(String pemilik) =>
      Directory('${akar.path}/u_${namaAman(pemilik)}');

  File _berkas(String pemilik, String kunci) =>
      File('${_folder(pemilik).path}/${namaAman(kunci)}.json');

  /// Membaca entri, atau null bila tidak ada, rusak, atau versinya lain.
  EntriCache? baca(String pemilik, String kunci) {
    try {
      final berkas = _berkas(pemilik, kunci);
      if (!berkas.existsSync()) return null;
      final isi = jsonDecode(berkas.readAsStringSync());
      if (isi is! Map || isi['versi'] != versi || isi['kunci'] != kunci) {
        return null;
      }
      final waktu = isi['diambilPada'];
      final diambil = waktu is String ? DateTime.tryParse(waktu) : null;
      if (diambil == null || !isi.containsKey('data')) return null;
      return EntriCache(diambilPada: diambil.toUtc(), data: isi['data']);
    } on Object {
      return null;
    }
  }

  /// Menulis secara atomik: berkas sementara lalu ganti nama. Mengembalikan
  /// false bila dibatalkan atau gagal (cache hanya pelengkap).
  bool tulis(
    String pemilik,
    String kunci,
    Object? data, {
    required DateTime diambilPada,
    required int generasi,
  }) {
    if (generasi != _generasi) return false;
    try {
      _folder(pemilik).createSync(recursive: true);
      final tujuan = _berkas(pemilik, kunci);
      final sementara = File('${tujuan.path}.tmp');
      sementara.writeAsStringSync(
        jsonEncode({
          'versi': versi,
          'kunci': kunci,
          'diambilPada': diambilPada.toUtc().toIso8601String(),
          'data': data,
        }),
        flush: true,
      );
      sementara.renameSync(tujuan.path);
      return true;
    } on Object {
      return false;
    }
  }

  final Map<String, Future<void>> _antrean = {};
  final Set<Future<bool>> _berjalan = {};

  /// Seperti [tulis] tetapi tidak memblokir: berkas sementara ditulis dengan
  /// `writeAsString(flush: true)` lalu diganti namanya, jadi berkas tujuan
  /// selalu utuh (isi lama atau isi baru, tidak pernah setengah). Penulisan ke
  /// berkas yang sama berjalan berurutan. Keluar akun di tengah jalan
  /// ([hapusSemua]) membatalkannya: tidak ada berkas yang tersisa. Hasil true
  /// bila berkas tujuan sudah diganti.
  Future<bool> tulisAsync(
    String pemilik,
    String kunci,
    Object? data, {
    required DateTime diambilPada,
    required int generasi,
  }) {
    if (generasi != _generasi) return Future.value(false);
    final String isi;
    try {
      isi = jsonEncode({
        'versi': versi,
        'kunci': kunci,
        'diambilPada': diambilPada.toUtc().toIso8601String(),
        'data': data,
      });
    } on Object {
      return Future.value(false);
    }
    final tujuan = _berkas(pemilik, kunci).path;
    // Di zona akar: berkas ditulis dengan I/O sungguhan, tidak terikat jam
    // palsu tes widget (di app memang hanya ada zona ini).
    late final Future<bool> hasil;
    Zone.root.run(() {
      hasil = (_antrean[tujuan] ?? Future<void>.value()).then(
        (_) => _tulisBerkas(pemilik, tujuan, isi, generasi),
      );
      final selesai = hasil.then<void>((_) {});
      _antrean[tujuan] = selesai;
      _berjalan.add(hasil);
      unawaited(
        hasil.whenComplete(() {
          _berjalan.remove(hasil);
          if (identical(_antrean[tujuan], selesai)) _antrean.remove(tujuan);
        }),
      );
    });
    return hasil;
  }

  Future<bool> _tulisBerkas(
    String pemilik,
    String tujuan,
    String isi,
    int generasi,
  ) async {
    final sementara = File('$tujuan.tmp');
    try {
      if (generasi != _generasi) return false;
      await _folder(pemilik).create(recursive: true);
      await sementara.writeAsString(isi, flush: true);
      // Tanpa await antara pemeriksaan dan penggantian nama: keluar akun tidak
      // bisa menyelinap di tengahnya.
      if (generasi != _generasi) {
        _hapusDiam(sementara);
        return false;
      }
      sementara.renameSync(tujuan);
      return true;
    } on Object {
      _hapusDiam(sementara);
      return false;
    }
  }

  static void _hapusDiam(File berkas) {
    try {
      if (berkas.existsSync()) berkas.deleteSync();
    } on Object {
      // Berkas sementara yang tersisa tidak dibaca siapa pun.
    }
  }

  /// Menunggu semua penulisan [tulisAsync] yang sedang berjalan (uji, dan
  /// sebelum membaca berkas langsung dari folder).
  Future<void> tungguTulis() async {
    while (_berjalan.isNotEmpty) {
      await Future.wait(_berjalan.toList());
    }
  }

  /// Menyisakan berkas milik [maks] kelompok terbaru di antara kunci berawalan
  /// [awalan]. Kelompok = dua bagian pertama kunci (`bar|BBCA`), jadi satu saham
  /// dihitung satu, baik berkas lama (`bar|BBCA|250`) maupun satu kunci per
  /// saham (`bar|BBCA`, REV7).
  void pangkas(String pemilik, {required String awalan, required int maks}) {
    try {
      final folder = _folder(pemilik);
      if (!folder.existsSync()) return;
      final depan = namaAman(awalan);
      final berkas =
          folder
              .listSync()
              .whereType<File>()
              .where(
                (f) =>
                    f.uri.pathSegments.last.startsWith(depan) &&
                    f.path.endsWith('.json'),
              )
              .toList()
            ..sort(
              (a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()),
            );
      final pemisah = namaAman('|');
      final disimpan = <String>{};
      for (final b in berkas) {
        var nama = b.uri.pathSegments.last;
        nama = nama.substring(0, nama.length - '.json'.length);
        final pertama = nama.indexOf(pemisah);
        final kedua = pertama < 0
            ? -1
            : nama.indexOf(pemisah, pertama + pemisah.length);
        final kelompok = kedua < 0 ? nama : nama.substring(0, kedua);
        if (disimpan.contains(kelompok) || disimpan.length < maks) {
          disimpan.add(kelompok);
        } else {
          b.deleteSync();
        }
      }
    } on Object {
      // Gagal memangkas tidak boleh mengganggu pembacaan data.
    }
  }

  File _berkasByte(String pemilik, String nama) =>
      File('${_folder(pemilik).path}/g_${namaAman(nama)}');

  /// Berkas biner milik [pemilik] (salinan gambar chat, CG7); ikut terhapus
  /// oleh [hapusSemua]. Gagal menulis tidak melempar: cache hanya pelengkap.
  void tulisByte(String pemilik, String nama, List<int> byte) {
    try {
      _folder(pemilik).createSync(recursive: true);
      final tujuan = _berkasByte(pemilik, nama);
      final sementara = File('${tujuan.path}.tmp')
        ..writeAsBytesSync(byte, flush: true);
      sementara.renameSync(tujuan.path);
    } on Object {
      // Tanpa salinan, gelembungnya bertuliskan "tidak ada di HP ini".
    }
  }

  /// Isi berkas biner, atau null.
  Uint8List? bacaByte(String pemilik, String nama) {
    try {
      final berkas = _berkasByte(pemilik, nama);
      return berkas.existsSync() ? berkas.readAsBytesSync() : null;
    } on Object {
      return null;
    }
  }

  /// Menghapus berkas biner [pemilik] yang tidak ada di [dipakai] dan terakhir
  /// ditulis sebelum [sebelum].
  void pangkasByte(
    String pemilik,
    Set<String> dipakai, {
    required DateTime sebelum,
  }) {
    final simpan = {for (final n in dipakai) 'g_${namaAman(n)}'};
    try {
      final folder = _folder(pemilik);
      if (!folder.existsSync()) return;
      for (final berkas in folder.listSync().whereType<File>()) {
        final nama = berkas.uri.pathSegments.last;
        if (nama.startsWith('g_') &&
            !simpan.contains(nama) &&
            berkas.lastModifiedSync().isBefore(sebelum)) {
          _hapusDiam(berkas);
        }
      }
    } on Object {
      // Disapu lagi pada pembacaan berikutnya.
    }
  }

  /// Menghapus satu berkas biner.
  void hapusByte(String pemilik, String nama) =>
      _hapusDiam(_berkasByte(pemilik, nama));

  /// Menghapus seluruh cache (keluar akun). Melempar bila berkas tidak bisa
  /// dihapus, supaya tidak dianggap sudah bersih.
  void hapusSemua() {
    _generasi++;
    if (akar.existsSync()) akar.deleteSync(recursive: true);
  }
}
