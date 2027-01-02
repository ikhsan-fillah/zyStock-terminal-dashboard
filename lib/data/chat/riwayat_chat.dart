/// Riwayat chat (CH13-CH15). Aksesnya lewat interface ini supaya tempat
/// simpannya bisa diganti nanti.
library;

import 'dart:typed_data';

import '../../core/chat/model_chat.dart';

/// Hasil menghapus.
class HasilHapus {
  /// Membuat hasil.
  const HasilHapus({this.tersisa = const []});

  /// CH14: yang gagal dihapus (mis. `sesi <id>`, `gambar <nama>`, `riwayat`).
  final List<String> tersisa;

  /// Semua terhapus.
  bool get bersih => tersisa.isEmpty;
}

/// Penyimpanan chat.
abstract class RiwayatChat {
  /// Chat saham [kode], terbaru dulu. Berkas rusak dilewati.
  Future<List<Chat>> daftar(String kode);

  /// Satu chat; null bila tidak ada atau rusak.
  Future<Chat?> baca(String id);

  /// Menyimpan atau menimpa.
  Future<void> simpan(Chat chat);

  /// CH12: menyimpan lampiran PNG. [nama] tanpa folder.
  Future<void> simpanGambar(String nama, List<int> byte);

  /// Lampiran [nama]; null bila tidak ada.
  Future<Uint8List?> bacaGambar(String nama);

  /// CH14: menghapus riwayat, gambar, dan sesi claude milik chat [id].
  Future<HasilHapus> hapus(String id);

  /// U4 (USULAN): menghapus semua chat saham [kode] saja.
  Future<HasilHapus> hapusSemua(String kode);

  /// CH15: byte di disk untuk saham [kode]; null bila tidak bisa dihitung
  /// (ditampilkan "-").
  Future<int?> ukuran(String kode);
}
