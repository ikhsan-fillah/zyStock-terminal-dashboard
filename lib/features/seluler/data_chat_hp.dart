/// Keadaan chat di HP (CP13 sampai CP22): membaca berkala, mengirim,
/// membatalkan, dan tanda jawaban yang belum dibuka.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/jam.dart';
import '../../core/chat/uuid.dart';
import '../../core/chat_hp/model_chat_hp.dart';
import '../../core/chat_hp/tampilan_chat_hp.dart';
import '../../data/repositories/chat_hp_repository.dart';
import '../../data/repositories/providers_chat_hp.dart';
import '../../data/seluler/providers_seluler.dart';
import '../utama/data_utama.dart';

/// CP13: selang baca selama ada pertanyaan yang belum berakhir.
const Duration selangBacaChatHp = Duration(seconds: 2);

/// Selang coba lagi selama HP offline dan layar chat terbuka (U).
const Duration selangCobaChatHp = Duration(seconds: 10);

/// CP24: jeda sebelum chat yang dihapus benar-benar dihapus di server; sama
/// dengan lama tombol "Urungkan".
const Duration tundaHapusChatHp = Duration(seconds: 5);

/// CG8: berkas di server yang lebih tua dari ini dihapus saat app dibuka.
const Duration umurGambarTertinggal = Duration(days: 1);

/// Satu pertanyaan bergambar yang sedang diunggah, atau gagal terunggah (CG4).
class UnggahanChatHp {
  /// Membuat unggahan.
  const UnggahanChatHp({
    required this.kode,
    required this.pertanyaan,
    required this.png,
    required this.sertakanData,
    this.chatId,
    this.ulangDari,
    this.gagal = false,
  });

  /// Subjek chat.
  final String kode;

  /// Chat tujuan, atau null untuk chat baru.
  final String? chatId;

  /// Pertanyaannya.
  final String pertanyaan;

  /// Gambar hasil olahan.
  final Uint8List png;

  /// Data saham ikut dikirim.
  final bool sertakanData;

  /// Baris lama yang digantikan ("Kirim ulang"), dihapus sesudah yang baru.
  final PesanChatHp? ulangDari;

  /// Unggahannya gagal.
  final bool gagal;

  /// Salinan dengan [gagal] lain.
  UnggahanChatHp dengan({required bool gagal}) => UnggahanChatHp(
    kode: kode,
    chatId: chatId,
    pertanyaan: pertanyaan,
    png: png,
    sertakanData: sertakanData,
    ulangDari: ulangDari,
    gagal: gagal,
  );
}

/// Semua yang dibutuhkan layar chat dan tombol Tanya.
class KeadaanChatHp {
  /// Membuat keadaan.
  const KeadaanChatHp({
    this.semua = const [],
    this.disembunyikan = const {},
    this.termuat = false,
    this.offline = false,
    this.mengirim = false,
    this.dibaca,
    this.unggahan,
  });

  /// Gambar yang sedang atau gagal diunggah.
  final UnggahanChatHp? unggahan;

  /// Chat milik sendiri menurut server, kegiatan terbaru dulu.
  final List<ChatHp> semua;

  /// Chat yang dihapus pengguna (menunggu "Urungkan" atau sudah terhapus).
  final Set<String> disembunyikan;

  /// Chat yang tampil.
  List<ChatHp> get daftar => disembunyikan.isEmpty
      ? semua
      : [
          for (final c in semua)
            if (!disembunyikan.contains(c.id)) c,
        ];

  /// Server (atau simpanan HP) sudah pernah terbaca.
  final bool termuat;

  /// Bacaan terakhir gagal karena jaringan.
  final bool offline;

  /// Sedang mengirim; kirim berikutnya diabaikan (CP17).
  final bool mengirim;

  /// Id jawaban terakhir yang sudah dibuka (CP22).
  final String? dibaca;

  /// Chat terbaru untuk [kode], atau null.
  ChatHp? chatUntuk(String kode) {
    for (final c in daftar) {
      if (c.kode == kode) return c;
    }
    return null;
  }

  /// Chat ber-id [id], atau null.
  ChatHp? chatBerId(String? id) {
    for (final c in daftar) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Salinan dengan perubahan.
  KeadaanChatHp salin({
    List<ChatHp>? semua,
    Set<String>? disembunyikan,
    bool? termuat,
    bool? offline,
    bool? mengirim,
    String? dibaca,
    ValueGetter<UnggahanChatHp?>? unggahan,
  }) => KeadaanChatHp(
    semua: semua ?? this.semua,
    disembunyikan: disembunyikan ?? this.disembunyikan,
    termuat: termuat ?? this.termuat,
    offline: offline ?? this.offline,
    mengirim: mengirim ?? this.mengirim,
    dibaca: dibaca ?? this.dibaca,
    unggahan: unggahan == null ? this.unggahan : unggahan(),
  );
}

class _PengamatHidup with WidgetsBindingObserver {
  _PengamatHidup(this.onUbah);

  final void Function(AppLifecycleState) onUbah;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => onUbah(state);
}

/// Pengelola chat HP.
class ChatHpNotifier extends Notifier<KeadaanChatHp> {
  ChatHpRepository? _repo;
  Timer? _pewaktu;
  Future<void>? _sedangBaca;
  bool _terlihat = true;
  int _layar = 0;

  /// Hapus yang masih bisa diurungkan, per id chat.
  final Map<String, Timer> _hapusTertunda = {};

  /// Menandai unggahan yang berlaku; dinaikkan saat dibatalkan.
  int _giliranUnggah = 0;

  /// Berkas server yang sudah diminta dihapus pada sesi ini.
  final Set<String> _sudahDibersihkan = {};

  @override
  KeadaanChatHp build() {
    final repo = ref.watch(chatHpRepositoryProvider);
    _repo = repo;
    _sedangBaca = null;
    _layar = 0;
    _terlihat = true;
    if (repo == null) return const KeadaanChatHp();

    final pengamat = _PengamatHidup(_ubahHidup);
    WidgetsBinding.instance.addObserver(pengamat);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(pengamat);
      _pewaktu?.cancel();
      // CP24: app atau sesi berakhir sebelum jedanya habis, chat tidak jadi
      // terhapus.
      for (final t in _hapusTertunda.values) {
        t.cancel();
      }
      _hapusTertunda.clear();
    });
    scheduleMicrotask(() {
      if (!ref.mounted) return;
      unawaited(baca());
      unawaited(_sapuGambarLama(repo));
    });
    final lama = repo.tersimpan(); // CP14: terbaca walau offline
    return KeadaanChatHp(
      semua: lama ?? const [],
      termuat: lama != null,
      dibaca: ref.read(pengaturanSelulerProvider)?.chatDibaca,
    );
  }

  void _ubahHidup(AppLifecycleState hidup) {
    switch (hidup) {
      case AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        _terlihat = false;
        _pewaktu?.cancel();
      case AppLifecycleState.resumed:
        if (_terlihat) return;
        _terlihat = true;
        unawaited(baca());
      case AppLifecycleState.inactive:
        break;
    }
  }

  /// Membaca daftar sekali. Panggilan selagi membaca ikut menunggu yang sama.
  Future<void> baca() =>
      _sedangBaca ??= _bacaSekali().whenComplete(() => _sedangBaca = null);

  Future<void> _bacaSekali() async {
    final repo = _repo;
    if (repo == null) return;
    _pewaktu?.cancel();
    try {
      final daftar = await repo.daftar();
      if (!ref.mounted) return;
      state = state.salin(semua: daftar, termuat: true, offline: false);
      _bersihkanUsai(repo, daftar);
      _pangkasSalinan(repo, daftar);
    } on GalatChatHp catch (e) {
      if (!ref.mounted) return;
      state = state.salin(offline: e.jenis == JenisGalatChatHp.jaringan);
    } on Object {
      if (!ref.mounted) return;
      state = state.salin(offline: true);
    }
    _jadwalkan();
  }

  /// CG8: pertanyaan yang tidak akan dijawab tidak butuh berkasnya lagi.
  void _bersihkanUsai(ChatHpRepository repo, List<ChatHp> daftar) {
    final usai = [
      for (final c in daftar)
        for (final p in c.pesan)
          if (p.gambar case final nama?)
            if ((p.status == StatusChatHp.batal ||
                    p.status == StatusChatHp.gagal ||
                    p.status == StatusChatHp.kedaluwarsa) &&
                _sudahDibersihkan.add(nama))
              nama,
    ];
    if (usai.isNotEmpty) unawaited(_buangBerkas(repo, usai));
  }

  /// CG7: salinan milik chat yang sudah tidak ada dibuang. Tidak dijalankan
  /// selagi mengirim, karena salinannya sudah ada sebelum barisnya.
  void _pangkasSalinan(ChatHpRepository repo, List<ChatHp> daftar) {
    if (state.mengirim) return;
    unawaited(
      repo.pangkasSalinanGambar({
        for (final c in daftar)
          for (final p in c.pesan) ?p.gambar,
      }),
    );
  }

  /// Gagal menghapus tidak mengganggu pemakai; disapu lagi saat app dibuka.
  Future<void> _buangBerkas(ChatHpRepository repo, List<String> nama) async {
    try {
      await repo.hapusGambar(nama);
    } on Object {
      // Lihat komentar di atas.
    }
  }

  Future<void> _sapuGambarLama(ChatHpRepository repo) async {
    final sebelum = ref
        .read(sumberJamProvider)()
        .toUtc()
        .subtract(umurGambarTertinggal);
    try {
      final lama = await repo.gambarLama(sebelum);
      if (lama.isNotEmpty) await repo.hapusGambar(lama);
    } on Object {
      // Offline atau belum masuk: dicoba lagi saat app dibuka berikutnya.
    }
  }

  /// Server dan salinan di HP untuk [nama] yang barisnya sudah dihapus.
  Future<void> _buangGambar(ChatHpRepository repo, List<String> nama) async {
    if (nama.isEmpty) return;
    for (final n in nama) {
      await repo.hapusSalinanGambar(n);
    }
    await _buangBerkas(repo, nama);
  }

  /// CP13: berkala hanya selama ada yang aktif dan app terlihat.
  void _jadwalkan() {
    _pewaktu?.cancel();
    if (!_terlihat) return;
    final aktif = state.daftar.any((c) => c.pesan.any((p) => p.status.aktif));
    final selang = aktif
        ? selangBacaChatHp
        : (state.offline && _layar > 0 ? selangCobaChatHp : null);
    if (selang == null) return;
    _pewaktu = Timer(selang, () => unawaited(baca()));
  }

  /// Bacaan yang pasti dimulai sesudah penulisan terakhir.
  Future<void> _segarkan() async {
    await _sedangBaca;
    if (ref.mounted) await baca();
  }

  /// Layar chat terbuka: baca sekali.
  void layarDibuka() {
    _layar++;
    unawaited(_segarkan());
  }

  /// Layar chat tertutup.
  void layarDitutup() {
    if (_layar > 0) _layar--;
  }

  /// CP17: mengantrekan [pertanyaan] ke chat [chatId], atau membuat chat baru
  /// untuk [kode]. Hasil: id chat, atau null bila diabaikan karena masih
  /// mengirim. Melempar [GalatChatHp] bila ditolak.
  Future<String?> kirim({
    required String kode,
    required String pertanyaan,
    String? chatId,
  }) => _sekaliSaja((repo) async {
    final id = await _chatTujuan(repo, kode, chatId);
    await repo.kirim(id, pertanyaan);
    return id;
  });

  Future<String> _chatTujuan(
    ChatHpRepository repo,
    String kode,
    String? chatId,
  ) async {
    if (chatId != null) return chatId;
    // Chat kosong sisa kiriman yang gagal dipakai lagi.
    for (final c in state.daftar) {
      if (c.kode == kode && c.pesan.isEmpty) return c.id;
    }
    return repo.buatChat(kode);
  }

  /// CG4: unggah dulu, baru barisnya. Hasil: id chat; null bila gagal
  /// terunggah (lihat [KeadaanChatHp.unggahan]), dibatalkan, atau masih
  /// mengirim. Melempar [GalatChatHp] bila server menolak barisnya.
  Future<String?> kirimGambar(UnggahanChatHp u) async {
    final repo = _repo;
    if (repo == null || state.mengirim) return null;
    final giliran = ++_giliranUnggah;
    bool berlaku() => ref.mounted && giliran == _giliranUnggah;
    state = state.salin(mengirim: true, unggahan: () => u.dengan(gagal: false));
    final nama = '${uuidV4()}.png';
    var gagal = false;
    try {
      try {
        await repo.unggahGambar(nama, u.png);
      } on Object {
        gagal = true;
        return null;
      }
      // Dibatalkan selagi mengunggah: berkasnya tidak dipakai.
      if (!berlaku()) {
        await _buangBerkas(repo, [nama]);
        return null;
      }
      try {
        final id = await _chatTujuan(repo, u.kode, u.chatId);
        await repo.simpanSalinanGambar(nama, u.png);
        await repo.kirim(
          id,
          u.pertanyaan,
          gambar: nama,
          sertakanData: u.sertakanData,
        );
        if (u.ulangDari case final lama?) {
          await repo.hapusPesan(lama.id);
          await _buangGambar(repo, [?lama.gambar]);
        }
        return id;
      } on Object {
        await _buangGambar(repo, [nama]);
        rethrow;
      }
    } finally {
      if (berlaku()) {
        await _segarkan();
        if (berlaku()) {
          state = state.salin(
            mengirim: false,
            unggahan: () => gagal ? u.dengan(gagal: true) : null,
          );
        }
      }
    }
  }

  /// Membatalkan unggahan yang berjalan; hasilnya isian yang dikembalikan ke
  /// kotak tulis.
  UnggahanChatHp? batalUnggah() {
    final u = state.unggahan;
    if (u == null) return null;
    _giliranUnggah++;
    state = state.salin(mengirim: false, unggahan: () => null);
    return u;
  }

  /// Salinan gambar di HP, atau null (CG7).
  Uint8List? salinanGambar(String nama) => _repo?.salinanGambar(nama);

  /// CP16: baris baru dulu, baru yang gagal dihapus.
  Future<String?> kirimUlang(PesanChatHp pesan) => _sekaliSaja((repo) async {
    await repo.kirim(pesan.chatId, pesan.pertanyaan);
    await repo.hapusPesan(pesan.id);
    return pesan.chatId;
  });

  Future<T?> _sekaliSaja<T>(
    Future<T> Function(ChatHpRepository repo) kerja,
  ) async {
    final repo = _repo;
    if (repo == null || state.mengirim) return null;
    state = state.salin(mengirim: true);
    try {
      return await kerja(repo);
    } finally {
      if (ref.mounted) {
        await _segarkan();
        if (ref.mounted) state = state.salin(mengirim: false);
      }
    }
  }

  /// CP15: membatalkan sebelum ada huruf. Salah bila sudah berakhir.
  Future<bool> batalkan(String id) => _tulis((repo) => repo.batalkan(id));

  /// CP15: menghentikan sesudah ada huruf.
  Future<bool> hentikan(String id) => _tulis((repo) => repo.hentikan(id));

  /// Menghapus pertanyaan yang tidak terjawab.
  Future<bool> hapusPesan(String id) => _tulis((repo) async {
    final gambar = [
      for (final c in state.semua)
        for (final p in c.pesan)
          if (p.id == id) ?p.gambar,
    ];
    await repo.hapusPesan(id);
    await _buangGambar(repo, gambar);
    return true;
  });

  Future<bool> _tulis(
    Future<bool> Function(ChatHpRepository repo) kerja,
  ) async {
    final repo = _repo;
    if (repo == null) return false;
    try {
      return await kerja(repo);
    } finally {
      if (ref.mounted) await _segarkan();
    }
  }

  void _sembunyikan(Iterable<String> id) =>
      state = state.salin(disembunyikan: {...state.disembunyikan, ...id});

  void _tampilkanLagi(Iterable<String> id) => state = state.salin(
    disembunyikan: state.disembunyikan.difference(id.toSet()),
  );

  /// CP24: chat langsung hilang, dihapus di server sesudah
  /// [tundaHapusChatHp]. [onGagal] dipanggil bila server menolak.
  void hapusChat(String id, {required void Function() onGagal}) {
    if (_repo == null || _hapusTertunda.containsKey(id)) return;
    _sembunyikan([id]);
    _hapusTertunda[id] = Timer(tundaHapusChatHp, () {
      _hapusTertunda.remove(id);
      unawaited(_hapusKini([id], onGagal));
    });
  }

  /// Membatalkan hapus yang jedanya belum habis.
  void urungkanHapus(String id) {
    final pewaktu = _hapusTertunda.remove(id);
    if (pewaktu == null) return;
    pewaktu.cancel();
    _tampilkanLagi([id]);
    _jadwalkan();
  }

  /// CP25: menghapus semua chat sekarang juga, termasuk yang tidak tersaring.
  Future<void> hapusSemua({required void Function() onGagal}) async {
    if (_repo == null) return;
    for (final t in _hapusTertunda.values) {
      t.cancel();
    }
    _hapusTertunda.clear();
    final id = [for (final c in state.semua) c.id];
    _sembunyikan(id);
    await _hapusKini(id, onGagal);
  }

  Future<void> _hapusKini(List<String> id, void Function() onGagal) async {
    final repo = _repo;
    if (repo == null) return;
    final gagal = <String>[];
    for (final satu in id) {
      final gambar = [
        for (final c in state.semua)
          if (c.id == satu)
            for (final p in c.pesan) ?p.gambar,
      ];
      try {
        await repo.hapusChat(satu);
        await _buangGambar(repo, gambar);
      } on Object {
        gagal.add(satu);
      }
      if (!ref.mounted) return;
    }
    if (gagal.isNotEmpty) {
      _tampilkanLagi(gagal);
      onGagal();
    }
    await _segarkan();
  }

  /// CP22: jawaban terbaru di [chatId] sudah terlihat.
  void tandaiDibaca(String? chatId) {
    final terbaru = jawabanTerbaruHp(state.daftar);
    if (terbaru == null || terbaru.chat.id != chatId) return;
    final id = terbaru.pesan.id;
    if (id == state.dibaca) return;
    state = state.salin(dibaca: id);
    ref
        .read(pengaturanSelulerProvider)
        ?.aturChatDibaca(id)
        .catchError((Object _) {});
  }
}

/// Keadaan chat HP.
final chatHpHpProvider = NotifierProvider<ChatHpNotifier, KeadaanChatHp>(
  ChatHpNotifier.new,
);

/// Tanggal bar terakhir untuk keping "Data penutupan"; chat umum memakai
/// IHSG. Null bila belum ada datanya.
final tanggalDataChatHpProvider = Provider.family<DateTime?, String>((
  ref,
  kode,
) {
  final bar = ref.watch(barUtamaProvider(kode)).value;
  return bar == null || bar.isEmpty ? null : bar.last.tradeDate;
});
