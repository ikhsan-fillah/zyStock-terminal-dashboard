/// Kapan data dikirim ulang (CH8a) dan susunan pesan (CH8b). Murni Dart.
library;

import 'konstanta_chat.dart';
import 'penyusun_data_chat.dart';

const String _awalanDiperbarui = 'DATA DIPERBARUI';

/// Sidik data yang terakhir dikirim: cukup untuk tahu apa yang berubah tanpa
/// menyimpan dua salinan.
class SidikData {
  /// Membuat sidik.
  const SidikData({
    required this.inti,
    required this.level,
    required this.tanggalAcuan,
  });

  /// Membaca dari JSON. Melempar [FormatException] bila bentuknya salah.
  factory SidikData.fromJson(Map<String, dynamic> json) {
    if (json case {
      'inti': final String inti,
      'level': final String level,
      'tanggal_acuan': final String tanggal,
    }) {
      return SidikData(inti: inti, level: level, tanggalAcuan: tanggal);
    }
    throw const FormatException('Sidik data tidak lengkap.');
  }

  /// Sidik semua teks selain level.
  final String inti;

  /// Sidik bagian level.
  final String level;

  /// Tanggal acuan saat dikirim.
  final String tanggalAcuan;

  /// Bentuk JSON.
  Map<String, dynamic> toJson() => {
    'inti': inti,
    'level': level,
    'tanggal_acuan': tanggalAcuan,
  };
}

/// FNV-1a 32 bit plus panjang teks. Bukan untuk keamanan, hanya untuk tahu
/// teksnya berubah.
String _sidikTeks(String teks) {
  var h = 0x811c9dc5;
  for (final u in teks.codeUnits) {
    h = ((h ^ u) * 0x01000193) & 0xffffffff;
  }
  return '${h.toRadixString(16)}-${teks.length}';
}

/// Sidik [d].
SidikData sidikData(DataChatTersusun d) => SidikData(
  inti: _sidikTeks('${d.awal}\n${d.akhir}'),
  level: _sidikTeks(d.level ?? ''),
  tanggalAcuan: d.tanggalAcuan,
);

/// Apa yang dikirim.
enum JenisKirimData {
  /// Semua data (pesan pertama atau sesi baru).
  penuh,

  /// Semua data, diawali "DATA DIPERBARUI".
  diperbarui,

  /// Hanya bagian level, diawali "DATA DIPERBARUI".
  hanyaLevel,

  /// Tidak ada yang berubah.
  tidakAda,
}

/// Keputusan untuk satu kiriman.
class KeputusanData {
  /// Membuat keputusan.
  const KeputusanData({
    required this.jenis,
    required this.sidik,
    this.teks,
    this.pemisah = false,
  });

  /// Jenisnya.
  final JenisKirimData jenis;

  /// Teks data yang disertakan; null bila tidak ada.
  final String? teks;

  /// CH8a: garis pemisah di layar, hanya bila tanggal acuan berubah.
  final bool pemisah;

  /// Sidik yang disimpan setelah kiriman ini.
  final SidikData sidik;
}

/// CH8a. [sesiBaru] benar berarti claude belum punya data apa pun (pesan
/// pertama atau sesi pengganti).
KeputusanData tentukanKirimData({
  required DataChatTersusun data,
  required SidikData? terakhir,
  required bool sesiBaru,
}) {
  final sidik = sidikData(data);
  final pemisah =
      terakhir != null && terakhir.tanggalAcuan != sidik.tanggalAcuan;
  KeputusanData hasil(JenisKirimData jenis, String? teks) =>
      KeputusanData(jenis: jenis, sidik: sidik, teks: teks, pemisah: pemisah);
  if (sesiBaru || terakhir == null) {
    return hasil(JenisKirimData.penuh, data.teks);
  }
  if (terakhir.inti == sidik.inti) {
    if (terakhir.level == sidik.level) {
      return hasil(JenisKirimData.tidakAda, null);
    }
    final level = data.level;
    if (level != null) {
      return hasil(JenisKirimData.hanyaLevel, '$_awalanDiperbarui\n\n$level');
    }
  }
  return hasil(JenisKirimData.diperbarui, '$_awalanDiperbarui\n\n${data.teks}');
}

/// CH8b: isi dan panjang pertanyaan.
bool pertanyaanSah(String pertanyaan) {
  final t = pertanyaan.trim();
  return t.isNotEmpty && t.length <= batasHurufPertanyaan;
}

/// CH8b: data, lalu percakapan sebelumnya, lalu pertanyaan di bagian akhir
/// setelah baris "Pertanyaan:". Dari tombol "Tanya", nama [panel] (dan
/// [isiPanel] yang belum ada di data) disebut sebelum pertanyaan. Melempar [ArgumentError] bila pertanyaan tidak
/// sah.
String susunPesanChat({
  required String pertanyaan,
  KeputusanData? data,
  String? riwayat,
  String? panel,
  String? isiPanel,
  List<String> tambahan = const [],
}) {
  if (!pertanyaanSah(pertanyaan)) {
    // Isi pertanyaan sengaja tidak dimasukkan ke galat (CH16).
    throw ArgumentError('Pertanyaan kosong atau terlalu panjang.');
  }
  return [
    ?data?.teks,
    ?riwayat,
    ...tambahan,
    ?isiPanel,
    if (panel != null) 'Pertanyaan tentang panel: $panel',
    'Pertanyaan:\n${pertanyaan.trim()}',
  ].join('\n\n');
}
