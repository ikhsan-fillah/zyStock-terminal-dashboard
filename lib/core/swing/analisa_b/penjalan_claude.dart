/// Port untuk menjalankan `claude` lokal pada analisa swing versi B (tahap B3).
///
/// Dart murni (tanpa dart:io, Flutter, Riverpod, atau Supabase) supaya bisa
/// dipakai di lib/core. Implementasi nyata ada di
/// `lib/data/analisa_b/penjalan_claude_live.dart`; tiruan untuk tes dan mode
/// sample ada di `lib/data/analisa_b/penjalan_claude_contoh.dart`.
///
/// Port ini HANYA menjalankan proses dan mengembalikan keluaran mentah.
/// Penguraian JSON, pemetaan penyebab gagal (G13), dan validasi isi (G14)
/// dikerjakan pemanggil (B5 lewat `baca_keluaran` dan `validasi_hasil`).
library;

import 'dart:async';

/// Penanda pembatalan satu jalan (G12). Pemanggil menyimpan token yang sama
/// untuk memeriksanya sebelum menyimpan hasil: hasil yang sudah dibatalkan
/// tidak pernah disimpan, meskipun prosesnya sempat keluar.
class TokenBatalClaude {
  final Completer<void> _selesai = Completer<void>();

  /// Benar setelah [batal] dipanggil.
  bool get dibatalkan => _selesai.isCompleted;

  /// Selesai saat [batal] dipanggil.
  Future<void> get saatBatal => _selesai.future;

  /// Membatalkan. Aman dipanggil berulang.
  void batal() {
    if (!_selesai.isCompleted) _selesai.complete();
  }
}

/// Cara satu jalan berakhir.
enum AkhirJalanClaude {
  /// Proses keluar sendiri (kode keluar bisa 0 atau bukan 0).
  selesai,

  /// Melewati batas waktu (G11); proses dibunuh. Penyebab "waktu".
  waktuHabis,

  /// Dibatalkan lewat [TokenBatalClaude] atau penutupan app (G12).
  dibatalkan,

  /// `claude.exe` tidak ditemukan. Penyebab "tidakada".
  tidakAda,

  /// Proses gagal dimulai (galat sistem) atau folder kerja gagal disiapkan.
  gagalMulai,
}

/// Permintaan satu jalan `claude`.
class PermintaanClaude {
  /// Membuat permintaan.
  const PermintaanClaude({
    required this.prompt,
    required this.teksSistem,
    required this.teksSkema,
    this.batasWaktu,
    this.token,
    this.perluUlang,
  });

  /// Prompt data; dikirim lewat stdin sebagai UTF-8 (G10).
  final String prompt;

  /// Isi prompt sistem (aset `sistem_swing.v1.txt`). Dibaca pemanggil lewat
  /// penyedia aset, lalu ditulis ke folder kerja oleh implementasi live.
  final String teksSistem;

  /// Isi skema JSON (aset `skema_swing.v1.json`).
  final String teksSkema;

  /// Batas waktu per percobaan. Null = `batasWaktuAnalisaB` (3 menit). Tes
  /// memberi batas pendek di sini.
  final Duration? batasWaktu;

  /// Token pembatalan (G12). Null = tidak bisa dibatalkan.
  final TokenBatalClaude? token;

  /// Dipanggil dengan stdout mentah bila proses keluar dengan kode 0. Bila
  /// mengembalikan true, jalan diulang SEKALI (G13: `structured_output` null).
  /// Penguraian JSON-nya urusan pemanggil; port tidak tahu bentuk keluaran.
  final bool Function(String stdout)? perluUlang;
}

/// Keluaran mentah satu jalan. Tidak berisi hasil penguraian.
class HasilMentahClaude {
  /// Membuat hasil.
  const HasilMentahClaude({
    required this.akhir,
    this.kodeKeluar,
    this.stdout = '',
    this.stderr = '',
    this.durasi = Duration.zero,
    this.percobaan = 1,
    this.galat,
  });

  /// Cara jalan berakhir.
  final AkhirJalanClaude akhir;

  /// Kode keluar proses; null bila proses tidak sempat keluar sendiri (dibunuh
  /// karena waktu habis atau dibatalkan) atau tidak pernah mulai.
  final int? kodeKeluar;

  /// Stdout mentah (UTF-8).
  final String stdout;

  /// Stderr mentah.
  final String stderr;

  /// Lama jalan percobaan terakhir.
  final Duration durasi;

  /// 1, atau 2 bila diulang karena [PermintaanClaude.perluUlang].
  final int percobaan;

  /// Keterangan singkat bila [akhir] adalah tidakAda atau gagalMulai. Tidak
  /// memuat isi prompt maupun token.
  final String? galat;

  /// Benar bila waktu habis (G11).
  bool get waktuHabis => akhir == AkhirJalanClaude.waktuHabis;

  /// Benar bila dibatalkan (G12).
  bool get dibatalkan => akhir == AkhirJalanClaude.dibatalkan;

  /// Benar bila proses keluar sendiri dengan kode 0.
  bool get berhasilKeluar =>
      akhir == AkhirJalanClaude.selesai && kodeKeluar == 0;

  /// Salinan dengan [percobaan] diganti.
  HasilMentahClaude denganPercobaan(int n) => HasilMentahClaude(
    akhir: akhir,
    kodeKeluar: kodeKeluar,
    stdout: stdout,
    stderr: stderr,
    durasi: durasi,
    percobaan: n,
    galat: galat,
  );
}

/// Port penjalan `claude`.
abstract class PenjalanClaude {
  /// Menjalankan satu analisa. Tidak melempar untuk kegagalan yang bisa
  /// diperkirakan (tidak ada, waktu habis, batal, keluar != 0); semuanya
  /// dilaporkan lewat [HasilMentahClaude.akhir]. Mengulang sekali bila
  /// [PermintaanClaude.perluUlang] true (lihat [jalankanDenganUlang]).
  Future<HasilMentahClaude> jalankan(PermintaanClaude permintaan);

  /// Membunuh proses yang sedang berjalan (penutupan app, G12). Aman dipanggil
  /// tanpa proses aktif.
  Future<void> hentikanSemua();
}

/// Menjalankan [sekali] dan mengulangnya SEKALI bila hasil pertama keluar
/// dengan kode 0 dan [perluUlang] menyatakan stdout-nya tidak dapat dipakai
/// (G13). Hasil yang waktu habis, dibatalkan, atau keluar != 0 tidak diulang.
/// Dipakai bersama oleh implementasi live dan tiruan.
Future<HasilMentahClaude> jalankanDenganUlang(
  Future<HasilMentahClaude> Function() sekali,
  bool Function(String stdout)? perluUlang, {
  TokenBatalClaude? token,
}) async {
  final pertama = await sekali();
  if (perluUlang == null ||
      !pertama.berhasilKeluar ||
      (token?.dibatalkan ?? false) ||
      !perluUlang(pertama.stdout)) {
    return pertama.denganPercobaan(1);
  }
  final kedua = await sekali();
  return kedua.denganPercobaan(2);
}
