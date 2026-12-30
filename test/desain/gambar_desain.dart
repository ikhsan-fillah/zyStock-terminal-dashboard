// Pembuat gambar halaman dengan font asli app (bukan Ahem), untuk dibandingkan
// dengan acuan kanvas. IBM Plex sudah dimuat flutter_test_config.dart; di sini
// ditambah font simbol (▲▼◆●) dan ikon.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Memuat font simbol dan ikon dari Windows dan SDK Flutter.
Future<void> muatFontAsli(WidgetTester tester) async {
  final sdk = Platform.environment['FLUTTER_ROOT']!;
  Future<void> muat(String keluarga, String jalur) {
    final bytes = File(jalur).readAsBytesSync();
    return (FontLoader(
      keluarga,
    )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
  }

  await tester.runAsync(() async {
    await muat('Segoe UI Symbol', r'C:\Windows\Fonts\seguisym.ttf');
    await muat('Segoe UI', r'C:\Windows\Fonts\segoeui.ttf');
    await muat(
      'MaterialIcons',
      '$sdk/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  });
}

/// Menyimpan isi [kunci] (sebuah RepaintBoundary) sebagai PNG di [jalur],
/// dua kali ukuran logisnya seperti gambar acuan.
Future<void> simpanGambar(
  WidgetTester tester,
  GlobalKey kunci,
  String jalur,
) async {
  await tester.runAsync(() async {
    final batas =
        kunci.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final gambar = await batas.toImage(pixelRatio: 2);
    final data = await gambar.toByteData(format: ui.ImageByteFormat.png);
    File(jalur)
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}
