/// Mengambil gambar dari Galeri atau Kamera HP (CG1), lewat `image_picker`.
library;

import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Sumber gambar.
enum SumberGambarHp {
  /// Galeri.
  galeri,

  /// Kamera.
  kamera,
}

/// Pemilih gambar, bisa diganti di tes.
abstract interface class PemilihGambarHp {
  /// Isi berkas yang dipilih, atau null bila dibatalkan.
  Future<Uint8List?> ambil(SumberGambarHp sumber);

  /// CG1: hasil yang belum diterima karena Android mematikan app selama
  /// kamera terbuka, atau null.
  Future<Uint8List?> yangTertinggal();
}

/// Lewat paket `image_picker`.
class PemilihGambarHpPaket implements PemilihGambarHp {
  /// Membuat pemilih.
  const PemilihGambarHpPaket();

  @override
  Future<Uint8List?> ambil(SumberGambarHp sumber) async {
    final berkas = await ImagePicker().pickImage(
      source: sumber == SumberGambarHp.kamera
          ? ImageSource.camera
          : ImageSource.gallery,
      // Data lokasi tidak diminta; hasil olahan juga membuangnya (CG2).
      requestFullMetadata: false,
    );
    return berkas?.readAsBytes();
  }

  @override
  Future<Uint8List?> yangTertinggal() async {
    try {
      final hilang = await ImagePicker().retrieveLostData();
      return await hilang.file?.readAsBytes();
    } on Object {
      // Hanya Android yang punya ini.
      return null;
    }
  }
}

/// Pemilih yang dipakai layar chat.
final pemilihGambarHpProvider = Provider<PemilihGambarHp>(
  (_) => const PemilihGambarHpPaket(),
);
