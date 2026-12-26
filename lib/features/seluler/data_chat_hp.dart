/// Keadaan chat di HP (CP13 sampai CP22): membaca berkala, mengirim,
/// membatalkan, dan tanda jawaban yang belum dibuka.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Semua yang dibutuhkan layar chat dan tombol Tanya.
class KeadaanChatHp {
  /// Membuat keadaan.
  const KeadaanChatHp({
    this.daftar = const [],
    this.termuat = false,
    this.offline = false,
    this.mengirim = false,
    this.dibaca,
  });

  /// Chat milik sendiri, kegiatan terbaru dulu.
  final List<ChatHp> daftar;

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
    List<ChatHp>? daftar,
    bool? termuat,
    bool? offline,
    bool? mengirim,
    String? dibaca,
  }) => KeadaanChatHp(
    daftar: daftar ?? this.daftar,
    termuat: termuat ?? this.termuat,
    offline: offline ?? this.offline,
    mengirim: mengirim ?? this.mengirim,
    dibaca: dibaca ?? this.dibaca,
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
    });
    scheduleMicrotask(() {
      if (ref.mounted) unawaited(baca());
    });
    final lama = repo.tersimpan(); // CP14: terbaca walau offline
    return KeadaanChatHp(
      daftar: lama ?? const [],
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
      state = state.salin(daftar: daftar, termuat: true, offline: false);
    } on GalatChatHp catch (e) {
      if (!ref.mounted) return;
      state = state.salin(offline: e.jenis == JenisGalatChatHp.jaringan);
    } on Object {
      if (!ref.mounted) return;
      state = state.salin(offline: true);
    }
    _jadwalkan();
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
    var id = chatId;
    if (id == null) {
      // Chat kosong sisa kiriman yang gagal dipakai lagi.
      for (final c in state.daftar) {
        if (c.kode == kode && c.pesan.isEmpty) {
          id = c.id;
          break;
        }
      }
      id ??= await repo.buatChat(kode);
    }
    await repo.kirim(id, pertanyaan);
    return id;
  });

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
    await repo.hapusPesan(id);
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
