// Pengolah gambar sungguhan (dart:ui), tanpa claude dan tanpa papan klip.
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/gambar_chat.dart';
import 'package:zystock/data/chat/olah_gambar_chat.dart';

/// BMP 32 bit seperti yang diberikan papan klip Windows.
Uint8List _bmp(int lebar, int tinggi, {bool acak = false}) {
  final piksel = lebar * tinggi * 4;
  final b = ByteData(54 + piksel);
  b
    ..setUint8(0, 0x42)
    ..setUint8(1, 0x4D)
    ..setUint32(2, 54 + piksel, Endian.little)
    ..setUint32(10, 54, Endian.little)
    ..setUint32(14, 40, Endian.little)
    ..setInt32(18, lebar, Endian.little)
    ..setInt32(22, tinggi, Endian.little)
    ..setUint16(26, 1, Endian.little)
    ..setUint16(28, 32, Endian.little)
    ..setUint32(34, piksel, Endian.little);
  final hasil = b.buffer.asUint8List();
  if (acak) {
    final r = Random(1);
    for (var i = 54; i < hasil.length; i++) {
      hasil[i] = r.nextInt(256);
    }
  }
  return hasil;
}

Future<(int, int)> _ukuran(Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  final gambar = (await codec.getNextFrame()).image;
  final hasil = (gambar.width, gambar.height);
  gambar.dispose();
  codec.dispose();
  return hasil;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('BMP dari papan klip disimpan ulang sebagai PNG', () async {
    final hasil = await olahGambarChat(_bmp(40, 30));
    final png = (hasil as GambarSiap).png;
    expect(berkasGambarDidukung(png), isTrue);
    expect(png[0], 0x89);
    expect(await _ukuran(png), (40, 30));
  });

  test('CH12: gambar lebar diperkecil ke 1.568', () async {
    final hasil = await olahGambarChat(_bmp(3136, 200));
    expect(await _ukuran((hasil as GambarSiap).png), (1568, 100));
  });

  test('CH12: di atas batas sesudah diolah ditolak', () async {
    final hasil = await olahGambarChat(_bmp(100, 100, acak: true), batas: 1000);
    expect((hasil as GambarDitolak).pesan, pesanGambarTerlaluBesar);
  });

  test('bukan gambar ditolak', () async {
    final hasil = await olahGambarChat(Uint8List.fromList('halo'.codeUnits));
    expect((hasil as GambarDitolak).pesan, pesanBukanGambar);
  });
}
