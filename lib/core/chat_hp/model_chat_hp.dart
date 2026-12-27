/// Chat dari HP lewat laptop (tabel `chat_hp` dan `chat_hp_pesan`, `sql/026`
/// di repo ML; PUTUSAN Ikhsan 25 Des 2026). Murni Dart.
library;

import '../swing/analisa_b/penyebab_gagal.dart';

/// Kolom `status` satu pertanyaan.
enum StatusChatHp {
  /// Menunggu laptop mengambil.
  antre,

  /// Sedang dikerjakan laptop.
  berjalan,

  /// Jawaban lengkap.
  selesai,

  /// Dihentikan dari HP; teks yang sudah datang disimpan.
  dihentikan,

  /// Gagal.
  gagal,

  /// Dibatalkan sebelum ada jawaban.
  batal,

  /// Laptop tidak mengambilnya dalam 12 jam.
  kedaluwarsa;

  /// Masih menunggu atau dikerjakan.
  bool get aktif => this == antre || this == berjalan;
}

/// Kolom `tahap` selama berjalan (CP11).
enum TahapChatHp {
  /// Laptop menyusun data.
  ambilData('ambil_data'),

  /// Claude jalan, belum ada huruf.
  berpikir('berpikir'),

  /// Huruf sudah mengalir.
  menulis('menulis');

  const TahapChatHp(this.kolom);

  /// Nilai di database.
  final String kolom;
}

/// Batas `check` kolom `jawaban`.
const int batasHurufJawabanHp = 20000;

/// Memotong jawaban yang melebihi batas tabel (CP12).
String potongJawaban(String teks) {
  if (teks.length <= batasHurufJawabanHp) return teks;
  const tanda = '\n(jawaban dipotong)';
  return '${teks.substring(0, batasHurufJawabanHp - tanda.length)}$tanda';
}

String? _teks(Object? v) => v is String ? v : null;

DateTime? _waktu(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toUtc() : null;

T? _dari<T extends Enum>(List<T> nilai, Object? v, [String Function(T)? nama]) {
  for (final n in nilai) {
    if ((nama == null ? n.name : nama(n)) == v) return n;
  }
  return null;
}

/// Satu pertanyaan beserta jawabannya.
class PesanChatHp {
  /// Membuat pesan.
  const PesanChatHp({
    this.gambar,
    this.sertakanData,
    required this.id,
    required this.chatId,
    required this.pertanyaan,
    required this.status,
    required this.dibuat,
    this.tahap,
    this.jawaban,
    this.tanggalAcuan,
    this.perluDicek,
    this.penyebab,
    this.alasan,
    this.mulai,
    this.kabar,
    this.selesai,
  });

  /// Membaca satu baris. Null bila bentuknya tidak dikenal (mis. status baru),
  /// supaya satu baris tidak merusak daftar.
  static PesanChatHp? dariJson(Map<String, dynamic> j) {
    final id = _teks(j['id']);
    final chatId = _teks(j['chat_id']);
    final pertanyaan = _teks(j['pertanyaan']);
    final status = _dari(StatusChatHp.values, j['status']);
    final dibuat = _waktu(j['dibuat']);
    if (id == null ||
        chatId == null ||
        pertanyaan == null ||
        status == null ||
        dibuat == null) {
      return null;
    }
    final cek = j['perlu_dicek'];
    return PesanChatHp(
      id: id,
      chatId: chatId,
      pertanyaan: pertanyaan,
      status: status,
      dibuat: dibuat,
      tahap: _dari(TahapChatHp.values, j['tahap'], (t) => t.kolom),
      jawaban: _teks(j['jawaban']),
      tanggalAcuan: _teks(j['tanggal_acuan']),
      // Null (tidak dicek) dan kosong (semua angka ada di data) dibedakan.
      perluDicek: cek is List ? [for (final c in cek) '$c'] : null,
      penyebab: _dari(PenyebabGagal.values, j['penyebab']),
      alasan: _teks(j['alasan']),
      mulai: _waktu(j['mulai']),
      kabar: _waktu(j['kabar']),
      selesai: _waktu(j['selesai']),
      gambar: _teks(j['gambar']),
      sertakanData: j['sertakan_data'] is bool
          ? j['sertakan_data'] as bool
          : null,
    );
  }

  /// Nama berkas gambar (`<uuid>.png`), atau null bila tanpa gambar.
  final String? gambar;

  /// Bersama gambar: apakah data saham ikut dikirim. Null tanpa gambar.
  final bool? sertakanData;

  /// Id baris.
  final String id;

  /// Id chat.
  final String chatId;

  /// Pertanyaan pengguna.
  final String pertanyaan;

  /// Status.
  final StatusChatHp status;

  /// Waktu dikirim (UTC, jam server).
  final DateTime dibuat;

  /// Tahap selama berjalan.
  final TahapChatHp? tahap;

  /// Jawaban; boleh sebagian. Null = belum ada tulisan.
  final String? jawaban;

  /// Tanggal acuan data (yyyy-mm-dd).
  final String? tanggalAcuan;

  /// Angka yang perlu dicek; null = tidak dicek.
  final List<String>? perluDicek;

  /// Penyebab gagal; null bila tidak dikenali.
  final PenyebabGagal? penyebab;

  /// Alasan gagal atau kedaluwarsa.
  final String? alasan;

  /// Waktu diambil laptop.
  final DateTime? mulai;

  /// Tanda hidup terakhir dari laptop.
  final DateTime? kabar;

  /// Waktu berakhir.
  final DateTime? selesai;

  /// Bentuk kolom, juga dipakai cache.
  Map<String, dynamic> keJson() => {
    'id': id,
    'chat_id': chatId,
    'pertanyaan': pertanyaan,
    'status': status.name,
    'dibuat': dibuat.toIso8601String(),
    'tahap': tahap?.kolom,
    'jawaban': jawaban,
    'tanggal_acuan': tanggalAcuan,
    'perlu_dicek': perluDicek,
    'penyebab': penyebab?.name,
    'alasan': alasan,
    'mulai': mulai?.toIso8601String(),
    'kabar': kabar?.toIso8601String(),
    'selesai': selesai?.toIso8601String(),
    'gambar': gambar,
    'sertakan_data': sertakanData,
  };
}

/// Satu chat beserta pesannya (lama ke baru).
class ChatHp {
  /// Membuat chat.
  const ChatHp({
    required this.id,
    required this.kode,
    required this.dibuat,
    this.pesan = const [],
  });

  /// Membaca baris `chat_hp` dengan `chat_hp_pesan` di dalamnya. Null bila
  /// bentuknya tidak dikenal.
  static ChatHp? dariJson(Map<String, dynamic> j) {
    final id = _teks(j['id']);
    final kode = _teks(j['kode']);
    final dibuat = _waktu(j['dibuat']);
    if (id == null || kode == null || dibuat == null) return null;
    final isi = j['chat_hp_pesan'];
    final pesan = <PesanChatHp>[
      if (isi is List)
        for (final p in isi)
          if (p is Map) ?PesanChatHp.dariJson(Map<String, dynamic>.from(p)),
    ]..sort((a, b) => a.dibuat.compareTo(b.dibuat));
    return ChatHp(id: id, kode: kode, dibuat: dibuat, pesan: pesan);
  }

  /// Id; juga id chat di riwayat laptop (CP5).
  final String id;

  /// '*' = Umum, '^JKSE' = IHSG, selain itu kode saham.
  final String kode;

  /// Waktu chat dibuat (UTC).
  final DateTime dibuat;

  /// Pertanyaan, dari yang lama.
  final List<PesanChatHp> pesan;

  /// Kegiatan terakhir (urutan Riwayat, CP23).
  DateTime get terakhir => pesan.isEmpty ? dibuat : pesan.last.dibuat;

  /// Bentuk kolom, dipakai cache.
  Map<String, dynamic> keJson() => {
    'id': id,
    'kode': kode,
    'dibuat': dibuat.toIso8601String(),
    'chat_hp_pesan': [for (final p in pesan) p.keJson()],
  };
}

/// Jenis kegagalan server.
enum JenisGalatChatHp {
  /// Tabel belum ada (SQL 026 belum diterapkan).
  belumAktif('Chat dari HP belum aktif di server. Tidak ada yang dikirim.'),

  /// Sesi login habis.
  sesiHabis('Sesi login habis. Masuk lagi, lalu coba lagi.'),

  /// Chat itu masih punya pertanyaan aktif.
  masihAktif('Tunggu jawaban sebelumnya dulu.'),

  /// Batas 50 per hari (USULAN, sql/026).
  batasHarian(
    'Batas 50 pertanyaan per hari sudah tercapai. Dibuka lagi besok 00.00 WIB.',
  ),

  /// Server tidak terjangkau.
  jaringan('Server tidak terjangkau. Cek koneksi, lalu coba lagi.'),

  /// Ditolak karena sebab lain.
  ditolak('Server menolak permintaan.');

  const JenisGalatChatHp(this.pesan);

  /// Kalimat untuk pengguna.
  final String pesan;
}

/// Galat chat dari HP. Tidak membawa isi pertanyaan atau jawaban (CP28).
class GalatChatHp implements Exception {
  /// Membuat galat.
  const GalatChatHp(this.jenis);

  /// Jenisnya.
  final JenisGalatChatHp jenis;

  /// Kalimat yang boleh ditampilkan.
  String get pesan => jenis.pesan;

  @override
  String toString() => pesan;
}
