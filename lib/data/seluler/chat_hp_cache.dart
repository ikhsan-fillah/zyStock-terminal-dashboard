/// Simpanan chat di HP supaya tetap terbaca saat offline (CP27). Berkasnya ada
/// di folder cache per akun, jadi ikut terhapus saat keluar akun. Isi chat
/// tidak dicatat di log galat (CP28).
library;

import 'dart:async';
import 'dart:typed_data';

import '../../core/chat_hp/model_chat_hp.dart';
import '../../core/swing/analisa_b/penyebab_gagal.dart';
import '../repositories/chat_hp_repository.dart';
import 'lapisan_cache.dart';

/// Repositori chat dengan simpanan. Server tetap sumbernya; kegagalan server
/// diteruskan apa adanya supaya layar tahu sedang offline.
class ChatHpRepositoryCache implements ChatHpRepository {
  /// Membungkus [asal].
  const ChatHpRepositoryCache(this.asal, this.lapisan);

  /// Repositori live.
  final ChatHpRepository asal;

  /// Lapisan cache (dipakai pemilik dan berkasnya).
  final LapisanCache lapisan;

  static const String _kunci = 'chat_hp';

  void _simpan(String akun, List<ChatHp> daftar, int generasi) => unawaited(
    lapisan.cache.tulisAsync(
      akun,
      _kunci,
      [for (final c in daftar) c.keJson()],
      diambilPada: DateTime.now().toUtc(),
      generasi: generasi,
    ),
  );

  @override
  List<ChatHp>? tersimpan() {
    final akun = lapisan.pemilik();
    if (akun == null) return null;
    final isi = lapisan.cache.baca(akun, _kunci)?.data;
    if (isi is! List) return null;
    return [
      for (final c in isi)
        if (c is Map) ?ChatHp.dariJson(Map<String, dynamic>.from(c)),
    ];
  }

  @override
  Future<List<ChatHp>> daftar() async {
    final akun = lapisan.pemilik();
    // Diambil SEBELUM meminta: keluar akun di tengah jalan membatalkan tulisan.
    final generasi = lapisan.cache.generasi;
    final hasil = await asal.daftar();
    if (akun != null && lapisan.pemilik() == akun) {
      _simpan(akun, hasil, generasi);
    }
    return hasil;
  }

  @override
  Future<void> hapusChat(String chatId) async {
    await asal.hapusChat(chatId);
    final akun = lapisan.pemilik();
    final lama = tersimpan();
    if (akun == null || lama == null) return;
    _simpan(akun, [
      for (final c in lama)
        if (c.id != chatId) c,
    ], lapisan.cache.generasi);
  }

  @override
  Future<bool> tersedia() => asal.tersedia();

  @override
  Future<ChatHp?> satu(String chatId) => asal.satu(chatId);

  @override
  Future<String> buatChat(String kode) => asal.buatChat(kode);

  @override
  Future<String> kirim(
    String chatId,
    String pertanyaan, {
    String? gambar,
    bool? sertakanData,
  }) => asal.kirim(
    chatId,
    pertanyaan,
    gambar: gambar,
    sertakanData: sertakanData,
  );

  @override
  Future<void> unggahGambar(String nama, Uint8List png) =>
      asal.unggahGambar(nama, png);

  @override
  Future<Uint8List> unduhGambar(String nama) => asal.unduhGambar(nama);

  @override
  Future<void> hapusGambar(List<String> nama) => asal.hapusGambar(nama);

  @override
  Future<List<String>> gambarLama(DateTime sebelum) => asal.gambarLama(sebelum);

  // CG7: salinan ada di folder cache akun, jadi ikut terhapus saat keluar.
  @override
  Uint8List? salinanGambar(String nama) {
    final akun = lapisan.pemilik();
    return akun == null ? null : lapisan.cache.bacaByte(akun, nama);
  }

  @override
  Future<void> simpanSalinanGambar(String nama, Uint8List png) async {
    final akun = lapisan.pemilik();
    if (akun != null) lapisan.cache.tulisByte(akun, nama, png);
  }

  @override
  Future<void> hapusSalinanGambar(String nama) async {
    final akun = lapisan.pemilik();
    if (akun != null) lapisan.cache.hapusByte(akun, nama);
  }

  // Salinan yang baru ditulis dibiarkan: barisnya mungkin belum terbaca.
  @override
  Future<void> pangkasSalinanGambar(Set<String> dipakai) async {
    final akun = lapisan.pemilik();
    if (akun == null) return;
    lapisan.cache.pangkasByte(
      akun,
      dipakai,
      sebelum: DateTime.now().subtract(const Duration(hours: 1)),
    );
  }

  @override
  Future<bool> batalkan(String id) => asal.batalkan(id);

  @override
  Future<bool> hentikan(String id) => asal.hentikan(id);

  @override
  Future<void> hapusPesan(String id) => asal.hapusPesan(id);

  @override
  Future<List<PesanChatHp>> antrean() => asal.antrean();

  @override
  Future<bool> ambil(String id) => asal.ambil(id);

  @override
  Future<bool> perbarui(
    String id, {
    required TahapChatHp tahap,
    String? jawaban,
  }) => asal.perbarui(id, tahap: tahap, jawaban: jawaban);

  @override
  Future<bool> tutup(
    String id,
    StatusChatHp status, {
    String? jawaban,
    String? tanggalAcuan,
    List<String>? perluDicek,
    PenyebabGagal? penyebab,
    String? alasan,
  }) => asal.tutup(
    id,
    status,
    jawaban: jawaban,
    tanggalAcuan: tanggalAcuan,
    perluDicek: perluDicek,
    penyebab: penyebab,
    alasan: alasan,
  );

  @override
  Stream<void> pertanyaanBaru() => asal.pertanyaanBaru();
}
