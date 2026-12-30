/// Chat dari HP di memori, untuk mode data contoh dan tes (CP3): tanpa
/// jaringan, dengan aturan peralihan status yang sama dengan `sql/026`.
library;

import 'dart:async';
import 'dart:typed_data';

import '../../core/chat_hp/model_chat_hp.dart';
import '../../core/swing/analisa_b/penyebab_gagal.dart';
import 'chat_hp_repository.dart';

/// Repositori contoh.
class ChatHpRepositoryContoh implements ChatHpRepository {
  /// Membuat repositori kosong. [sekarang] bisa diganti di tes.
  ChatHpRepositoryContoh({DateTime Function()? sekarang})
    : _sekarang = sekarang ?? DateTime.now;

  final DateTime Function() _sekarang;
  final Map<String, ChatHp> _chat = {};
  final _baru = StreamController<void>.broadcast();
  int _nomor = 0;

  /// Isi bucket tiruan, per nama berkas, beserta waktu unggahnya.
  final Map<String, ({Uint8List png, DateTime dibuat})> bucket = {};

  /// Salinan gambar di perangkat.
  final Map<String, Uint8List> salinan = {};

  DateTime get _kini => _sekarang().toUtc();

  @override
  Future<bool> tersedia() async => true;

  @override
  Future<List<ChatHp>> daftar() async =>
      _chat.values.toList()..sort((a, b) => b.terakhir.compareTo(a.terakhir));

  @override
  List<ChatHp>? tersimpan() => null;

  @override
  Future<ChatHp?> satu(String chatId) async => _chat[chatId];

  @override
  Future<String> buatChat(String kode) async {
    final id = 'contoh-chat-${++_nomor}';
    _chat[id] = ChatHp(id: id, kode: kode, dibuat: _kini);
    return id;
  }

  @override
  Future<String> kirim(
    String chatId,
    String pertanyaan, {
    String? gambar,
    bool? sertakanData,
  }) async {
    final chat = _chat[chatId];
    if (chat == null) throw const GalatChatHp(JenisGalatChatHp.ditolak);
    if (chat.pesan.any((p) => p.status.aktif)) {
      throw const GalatChatHp(JenisGalatChatHp.masihAktif);
    }
    final id = 'contoh-pesan-${++_nomor}';
    _ganti(chat, [
      ...chat.pesan,
      PesanChatHp(
        id: id,
        chatId: chatId,
        pertanyaan: pertanyaan.trim(),
        status: StatusChatHp.antre,
        dibuat: _kini,
        gambar: gambar,
        sertakanData: gambar == null ? null : sertakanData ?? false,
      ),
    ]);
    _baru.add(null);
    return id;
  }

  @override
  Future<bool> batalkan(String id) async => _ubah(
    id,
    (p) => p.status.aktif,
    (p) => _salin(p, status: StatusChatHp.batal),
  );

  @override
  Future<bool> hentikan(String id) async => _ubah(
    id,
    (p) => p.status == StatusChatHp.berjalan,
    (p) => _salin(p, status: StatusChatHp.dihentikan),
  );

  @override
  Future<void> hapusChat(String chatId) async => _chat.remove(chatId);

  @override
  Future<void> hapusPesan(String id) async {
    for (final chat in _chat.values.toList()) {
      _ganti(chat, [
        for (final p in chat.pesan)
          if (p.id != id ||
              !(p.status == StatusChatHp.gagal ||
                  p.status == StatusChatHp.batal ||
                  p.status == StatusChatHp.kedaluwarsa))
            p,
      ]);
    }
  }

  @override
  Future<List<PesanChatHp>> antrean() async => [
    for (final chat in _chat.values)
      for (final p in chat.pesan)
        if (p.status == StatusChatHp.antre) p,
  ]..sort((a, b) => a.dibuat.compareTo(b.dibuat));

  @override
  Future<bool> ambil(String id) async => _ubah(
    id,
    (p) => p.status == StatusChatHp.antre,
    (p) => _salin(
      p,
      status: StatusChatHp.berjalan,
      tahap: TahapChatHp.ambilData,
      mulai: _kini,
    ),
  );

  @override
  Future<bool> perbarui(
    String id, {
    required TahapChatHp tahap,
    String? jawaban,
  }) async => _ubah(
    id,
    (p) => p.status == StatusChatHp.berjalan,
    (p) => _salin(p, tahap: tahap, jawaban: jawaban),
  );

  @override
  Future<bool> tutup(
    String id,
    StatusChatHp status, {
    String? jawaban,
    String? tanggalAcuan,
    List<String>? perluDicek,
    PenyebabGagal? penyebab,
    String? alasan,
  }) async => _ubah(
    id,
    (p) => p.status == StatusChatHp.berjalan,
    (p) => _salin(
      p,
      status: status,
      jawaban: jawaban,
      tanggalAcuan: tanggalAcuan,
      perluDicek: perluDicek,
      penyebab: penyebab,
      alasan: alasan,
      selesai: _kini,
    ),
  );

  @override
  Stream<void> pertanyaanBaru() => _baru.stream;

  @override
  Future<void> unggahGambar(String nama, Uint8List png) async {
    if (!namaGambarChatHpSah(nama) || bucket.containsKey(nama)) {
      throw const GalatChatHp(JenisGalatChatHp.ditolak);
    }
    bucket[nama] = (png: png, dibuat: _kini);
  }

  @override
  Future<Uint8List> unduhGambar(String nama) async =>
      bucket[nama]?.png ?? (throw const GalatChatHp(JenisGalatChatHp.ditolak));

  @override
  Future<void> hapusGambar(List<String> nama) async {
    nama.forEach(bucket.remove);
  }

  @override
  Future<List<String>> gambarLama(DateTime sebelum) async => [
    for (final e in bucket.entries)
      if (e.value.dibuat.isBefore(sebelum)) e.key,
  ];

  @override
  Uint8List? salinanGambar(String nama) => salinan[nama];

  @override
  Future<void> simpanSalinanGambar(String nama, Uint8List png) async {
    salinan[nama] = png;
  }

  @override
  Future<void> hapusSalinanGambar(String nama) async {
    salinan.remove(nama);
  }

  @override
  Future<void> pangkasSalinanGambar(Set<String> dipakai) async {
    salinan.removeWhere((nama, _) => !dipakai.contains(nama));
  }

  void _ganti(ChatHp c, List<PesanChatHp> pesan) => _chat[c.id] = ChatHp(
    id: c.id,
    kode: c.kode,
    dibuat: c.dibuat,
    pesan: pesan,
  );

  bool _ubah(
    String id,
    bool Function(PesanChatHp) boleh,
    PesanChatHp Function(PesanChatHp) ubah,
  ) {
    for (final chat in _chat.values.toList()) {
      final i = chat.pesan.indexWhere((p) => p.id == id);
      if (i < 0) continue;
      if (!boleh(chat.pesan[i])) return false;
      _ganti(chat, [...chat.pesan]..[i] = ubah(chat.pesan[i]));
      return true;
    }
    return false;
  }

  PesanChatHp _salin(
    PesanChatHp p, {
    StatusChatHp? status,
    TahapChatHp? tahap,
    String? jawaban,
    String? tanggalAcuan,
    List<String>? perluDicek,
    PenyebabGagal? penyebab,
    String? alasan,
    DateTime? mulai,
    DateTime? selesai,
  }) => PesanChatHp(
    gambar: p.gambar,
    sertakanData: p.sertakanData,
    id: p.id,
    chatId: p.chatId,
    pertanyaan: p.pertanyaan,
    status: status ?? p.status,
    dibuat: p.dibuat,
    tahap: tahap ?? p.tahap,
    jawaban: jawaban ?? p.jawaban,
    tanggalAcuan: tanggalAcuan ?? p.tanggalAcuan,
    perluDicek: perluDicek ?? p.perluDicek,
    penyebab: penyebab ?? p.penyebab,
    alasan: alasan ?? p.alasan,
    mulai: mulai ?? p.mulai,
    kabar: _kini,
    selesai: selesai ?? p.selesai,
  );
}
