/// Riwayat di memori untuk mode sample dan tes. Tidak menyentuh disk.
library;

import 'dart:typed_data';

import '../../core/chat/model_chat.dart';
import 'riwayat_chat.dart';

/// Riwayat yang hilang saat app ditutup.
class RiwayatChatMemori implements RiwayatChat {
  final Map<String, Chat> _chat = {};
  final Map<String, Uint8List> _gambar = {};

  @override
  Future<void> simpanGambar(String nama, List<int> byte) async =>
      _gambar[nama] = Uint8List.fromList(byte);

  @override
  Future<Uint8List?> bacaGambar(String nama) async => _gambar[nama];

  void _buang(Chat? c) {
    for (final p in c?.pesan ?? const <PesanChat>[]) {
      _gambar.remove(p.gambar);
    }
  }

  @override
  Future<List<Chat>> daftar(String kode) async => [
    for (final c in _chat.values)
      if (c.kode == kode) c,
  ]..sort((a, b) => b.diubah.compareTo(a.diubah));

  @override
  Future<Chat?> baca(String id) async => _chat[id];

  @override
  Future<void> simpan(Chat chat) async => _chat[chat.id] = chat;

  @override
  Future<HasilHapus> hapus(String id) async {
    _buang(_chat.remove(id));
    return const HasilHapus();
  }

  @override
  Future<HasilHapus> hapusSemua(String kode) async {
    for (final c in await daftar(kode)) {
      _buang(_chat.remove(c.id));
    }
    return const HasilHapus();
  }

  // CH15: tidak ada berkas, jadi ukurannya "-", bukan 0.
  @override
  Future<int?> ukuran(String kode) async => null;
}
