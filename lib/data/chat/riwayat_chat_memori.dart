/// Riwayat di memori untuk mode sample dan tes. Tidak menyentuh disk.
library;

import '../../core/chat/model_chat.dart';
import 'riwayat_chat.dart';

/// Riwayat yang hilang saat app ditutup.
class RiwayatChatMemori implements RiwayatChat {
  final Map<String, Chat> _chat = {};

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
    _chat.remove(id);
    return const HasilHapus();
  }

  @override
  Future<HasilHapus> hapusSemua(String kode) async {
    _chat.removeWhere((_, c) => c.kode == kode);
    return const HasilHapus();
  }

  // CH15: tidak ada berkas, jadi ukurannya "-", bukan 0.
  @override
  Future<int?> ukuran(String kode) async => null;
}
