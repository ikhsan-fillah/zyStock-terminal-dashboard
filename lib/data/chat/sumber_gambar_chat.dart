/// Asal lampiran gambar: papan klip dan pilih berkas. Hanya desktop; kode HP
/// tidak mengimpor berkas ini.
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pasteboard/pasteboard.dart';

import 'olah_gambar_chat.dart';

/// Port; tes menimpanya.
abstract class SumberGambarChat {
  /// Gambar di papan klip; null bila tidak ada.
  Future<Uint8List?> gambarPapanKlip();

  /// Berkas di papan klip (disalin dari Explorer).
  Future<List<String>> berkasPapanKlip();

  /// Berkas pilihan pengguna; null bila dibatalkan.
  Future<String?> pilihBerkas();

  /// Isi berkas [path].
  Future<Uint8List> baca(String path);
}

/// Papan klip dan dialog berkas Windows.
class SumberGambarChatLive implements SumberGambarChat {
  /// Membuat sumber.
  const SumberGambarChatLive();

  // Plugin menulis BMP sementara lalu menghapusnya setelah dibaca.
  @override
  Future<Uint8List?> gambarPapanKlip() => Pasteboard.image;

  @override
  Future<List<String>> berkasPapanKlip() => Pasteboard.files();

  @override
  Future<String?> pilihBerkas() async {
    final berkas = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(label: 'Gambar', extensions: ['png', 'jpg', 'jpeg']),
      ],
    );
    return berkas?.path;
  }

  @override
  Future<Uint8List> baca(String path) => File(path).readAsBytes();
}

/// Sumber gambar chat.
final sumberGambarChatProvider = Provider<SumberGambarChat>(
  (_) => const SumberGambarChatLive(),
);

/// Pengolah gambar; tes widget menimpanya.
final pengolahGambarChatProvider =
    Provider<Future<HasilGambar> Function(Uint8List)>((_) => olahGambarChat);
