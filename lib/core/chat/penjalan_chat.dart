/// Port penjalan claude untuk chat. Implementasi nyata ada di luar lib/core.
/// Murni Dart.
library;

import '../swing/analisa_b/penjalan_claude.dart' show TokenBatalClaude;
import 'konstanta_chat.dart';
import 'pembaca_stream.dart';

export '../swing/analisa_b/penjalan_claude.dart' show TokenBatalClaude;

/// Satu permintaan jawaban.
class PermintaanChat {
  /// Membuat permintaan.
  const PermintaanChat({
    required this.teks,
    required this.teksSistem,
    required this.idSesi,
    required this.lanjutkan,
    this.gambarPng,
    this.model = ModelClaudeChat.sonnet,
    this.batasWaktu = batasWaktuChat,
    this.namaBerkasSistem = namaBerkasSistemChat,
  });

  /// Pesan untuk stdin (lihat `susunPesanChat`).
  final String teks;

  /// Isi prompt sistem; penjalan menulisnya ke berkas untuk
  /// `--system-prompt-file`.
  final String teksSistem;

  /// Nomor sesi.
  final String idSesi;

  /// Memakai `--resume`.
  final bool lanjutkan;

  /// Gambar PNG yang dilampirkan (CH12).
  final List<int>? gambarPng;

  /// Model yang dipilih pengguna.
  final ModelClaudeChat model;

  /// CH4: batas waktu.
  final Duration batasWaktu;

  /// Nama berkas tempat [teksSistem] ditulis di folder kerja.
  final String namaBerkasSistem;

  /// CH1: argumen proses.
  List<String> argumen(String berkasSistem) => argumenClaudeChat(
    berkasSistem: berkasSistem,
    idSesi: idSesi,
    lanjutkan: lanjutkan,
    model: model,
  );
}

/// Menjalankan satu jawaban.
abstract class PenjalanChat {
  /// Kejadian satu jawaban. Stream selalu berakhir dengan [ChatSelesai] atau
  /// [ChatGagal], kecuali dibatalkan lewat [batal] (CH5). CH4: hanya satu
  /// jawaban boleh berjalan.
  Stream<KejadianChat> jalankan(
    PermintaanChat permintaan, {
    TokenBatalClaude? batal,
  });

  /// CH5: menghentikan jawaban yang berjalan dan menunggu prosesnya mati
  /// (dipakai saat app benar-benar keluar).
  Future<void> hentikanSemua();
}
