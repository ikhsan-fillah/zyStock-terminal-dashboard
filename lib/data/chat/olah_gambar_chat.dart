/// Mengolah lampiran gambar (CH12): diperkecil dan disimpan ulang sebagai PNG,
/// sehingga metadata berkas asal tidak ikut terkirim.
library;

import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/chat/gambar_chat.dart';
import '../../core/chat/konstanta_chat.dart';

/// Hasil olahan.
sealed class HasilGambar {
  const HasilGambar();
}

/// Siap dikirim.
final class GambarSiap extends HasilGambar {
  /// Membuat hasil.
  const GambarSiap(this.png);

  /// PNG.
  final Uint8List png;
}

/// Ditolak, dengan alasan untuk ditampilkan.
final class GambarDitolak extends HasilGambar {
  /// Membuat hasil.
  const GambarDitolak(this.pesan);

  /// Alasan.
  final String pesan;
}

/// Mengolah [byte] berformat apa pun yang dikenali Flutter (papan klip Windows
/// memberi BMP).
Future<HasilGambar> olahGambarChat(
  Uint8List byte, {
  int batas = batasByteGambarChat,
}) async {
  try {
    final sumber = await ui.ImmutableBuffer.fromUint8List(byte);
    final info = await ui.ImageDescriptor.encoded(sumber);
    final ukuran = ukuranGambarDiperkecil(info.width, info.height);
    final codec = await info.instantiateCodec(
      targetWidth: ukuran.lebar,
      targetHeight: ukuran.tinggi,
    );
    final gambar = (await codec.getNextFrame()).image;
    final data = await gambar.toByteData(format: ui.ImageByteFormat.png);
    gambar.dispose();
    codec.dispose();
    info.dispose();
    sumber.dispose();
    if (data == null) return const GambarDitolak(pesanBukanGambar);
    if (data.lengthInBytes > batas) {
      return const GambarDitolak(pesanGambarTerlaluBesar);
    }
    return GambarSiap(data.buffer.asUint8List());
  } on Object {
    return const GambarDitolak(pesanBukanGambar);
  }
}

/// Pengolah gambar; tes widget menimpanya.
final pengolahGambarChatProvider =
    Provider<Future<HasilGambar> Function(Uint8List)>((_) => olahGambarChat);
