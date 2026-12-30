/// Pekerja chat dari HP di app desktop (PUTUSAN Ikhsan 25 Des 2026, `sql/026`;
/// CP5 sampai CP12). HP mengantrekan pertanyaan; pekerja ini, selama app
/// terbuka, pengguna masuk, dan saklar "Terima permintaan dari HP" menyala,
/// mengambil yang tertua, menjawabnya lewat alur chat desktop yang sama, dan
/// menulis kemajuan serta hasilnya. Isi pertanyaan dan jawaban tidak pernah
/// dicatat ke log (CP28).
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/auth_provider.dart';
import '../../core/chat/gambar_chat.dart';
import '../../core/chat/model_chat.dart';
import '../../core/chat_hp/model_chat_hp.dart';
import '../../core/swing/analisa_b/penyebab_gagal.dart';
import '../../data/analisa_b/pengaturan_claude.dart';
import '../../data/chat/providers_chat.dart';
import '../../data/repositories/chat_hp_repository.dart';
import '../../data/repositories/providers_chat_hp.dart';
import '../chat/chat_notifier.dart';

/// CP6: selang periksa bila Realtime tidak berbunyi.
const Duration selangPeriksaChatHp = Duration(seconds: 10);

/// CP11: selang tanda hidup selama menjawab.
const Duration selangKabarChatHp = Duration(seconds: 2);

/// CP12: ulangan update terakhir bila jaringan putus.
const int _ulanganTutup = 3;

/// Batas tunggu hasil terakhir ditulis saat app keluar.
const Duration _batasKeluar = Duration(seconds: 10);

/// Benar selama Claude berjalan atas pertanyaan dari HP; dipakai penanda
/// "DARI HP" di bar status.
final chatHpBerjalanProvider = NotifierProvider<ChatHpBerjalanNotifier, bool>(
  ChatHpBerjalanNotifier.new,
);

/// Notifier penanda chat dari HP.
class ChatHpBerjalanNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Mengatur penanda.
  // ignore: use_setters_to_change_properties
  void atur({required bool berjalan}) => state = berjalan;
}

/// Pekerja. Satu per app; dibuat lewat [pekerjaChatHpProvider].
class PekerjaChatHp {
  /// Membuat pekerja. [mulaiPewaktu] false untuk tes ([periksa] dan
  /// [kirimKabar] dipanggil langsung); [tunda] mengganti jeda ulangan.
  PekerjaChatHp(
    this._ref, {
    bool mulaiPewaktu = true,
    Future<void> Function(Duration)? tunda,
  }) : _pakaiPewaktu = mulaiPewaktu,
       _tunda = tunda ?? Future<void>.delayed {
    final repo = _ref.read(chatHpRepositoryProvider);
    if (mulaiPewaktu && repo != null) {
      _pewaktu = Timer.periodic(selangPeriksaChatHp, (_) => periksa());
      _sinyal = repo.pertanyaanBaru().listen(
        (_) => periksa(),
        onError: (Object _) {},
      );
    }
    _ref.onDispose(() {
      _berhenti = true;
      _pewaktu?.cancel();
      _kabar?.cancel();
      unawaited(_sinyal?.cancel());
    });
  }

  final Ref _ref;
  final bool _pakaiPewaktu;
  final Future<void> Function(Duration) _tunda;
  Timer? _pewaktu;
  Timer? _kabar;
  StreamSubscription<void>? _sinyal;
  Future<void>? _putaran;
  bool _berhenti = false;

  // Pertanyaan yang sedang dijawab.
  PesanChatHp? _aktif;
  bool _dicabut = false;
  Future<void>? _kabarJalan;

  /// Satu putaran: menjawab yang antre satu per satu. Aman dipanggil berulang;
  /// tidak pernah melempar.
  Future<void> periksa() {
    if (_putaran != null || _berhenti) return Future<void>.value();
    return _putaran = _periksa()
        .catchError((Object _) {
          // Dipanggil dari pewaktu: galat tidak boleh lolos ke zona.
        })
        .whenComplete(() => _putaran = null);
  }

  /// App akan keluar: tidak mengambil lagi, dan menunggu hasil yang sedang
  /// berjalan ditulis.
  Future<void> akhiri() {
    _berhenti = true;
    _pewaktu?.cancel();
    return _putaran?.timeout(_batasKeluar, onTimeout: () {}) ??
        Future<void>.value();
  }

  bool get _boleh =>
      !_berhenti &&
      _ref.read(authProvider) is AuthMasuk &&
      // Saklar mati: Claude tidak pernah jalan atas permintaan HP.
      _ref.read(terimaDariHpProvider);

  // CP6: satu jawaban dalam satu waktu, sama dengan chat di laptop.
  bool get _sibuk => _ref.read(chatProvider).kodeMenjawab != null;

  Future<void> _periksa() async {
    final repo = _ref.read(chatHpRepositoryProvider);
    if (repo == null) return;
    while (_boleh && !_sibuk) {
      final antre = await repo.antrean();
      if (antre.isEmpty) return;
      var dikerjakan = false;
      for (final p in antre) {
        if (!_boleh || _sibuk) return;
        // Dibaca SEBELUM diambil, supaya sesudah mengambil langsung jalan.
        final server = await repo.satu(p.chatId);
        if (server == null) continue;
        final chat = await _chatLaptop(server, p);
        if (!await repo.ambil(p.id)) continue;
        dikerjakan = true;
        await _jawab(repo, p, chat);
      }
      if (!dikerjakan) return;
    }
  }

  /// CP5 dan CP9: chat laptop ber-id sama; dibangun dari server bila hilang.
  Future<Chat> _chatLaptop(ChatHp server, PesanChatHp baru) async {
    final dimuat = _ref.read(chatProvider).chat[server.id];
    if (dimuat != null) return dimuat;
    final tersimpan = await _ref.read(riwayatChatProvider).baca(server.id);
    if (tersimpan != null) return tersimpan;
    final kosong = Chat.baru(
      id: server.id,
      kode: server.kode,
      waktu: server.dibuat.toLocal(),
    );
    final pesan = <PesanChat>[
      for (final p in server.pesan)
        if (p.id != baru.id && p.status == StatusChatHp.selesai) ...[
          PesanChat(
            jenis: JenisPesanChat.pengguna,
            status: StatusPesanChat.selesai,
            teks: p.pertanyaan,
            waktu: p.dibuat.toLocal(),
          ),
          PesanChat(
            jenis: JenisPesanChat.claude,
            status: StatusPesanChat.selesai,
            teks: p.jawaban ?? '-',
            waktu: (p.selesai ?? p.dibuat).toLocal(),
            tanggalAcuan: p.tanggalAcuan,
            perluDicek: p.perluDicek,
          ),
        ],
    ];
    return pesan.isEmpty
        ? kosong
        : kosong.dengan(pesan: pesan, diubah: pesan.last.waktu);
  }

  /// CG5: gambar dari HP, atau null bila tidak bisa diunduh atau bukan gambar.
  Future<LampiranKirim?> _unduhGambar(
    ChatHpRepository repo,
    PesanChatHp p,
  ) async {
    final nama = p.gambar!;
    try {
      final byte = await repo.unduhGambar(nama);
      if (!berkasGambarDidukung(byte)) return null;
      return LampiranKirim(
        png: byte,
        sertakanData: p.sertakanData ?? false,
        nama: nama,
      );
    } on Object {
      return null;
    }
  }

  /// Bucket hanya tempat singgah. Gagal menghapus tidak menahan jawaban: HP
  /// menghapus sisanya sendiri (CG8).
  Future<void> _hapusSinggahan(ChatHpRepository repo, String nama) async {
    try {
      await repo.hapusGambar([nama]);
    } on Object {
      // Lihat komentar di atas.
    }
  }

  Future<void> _jawab(ChatHpRepository repo, PesanChatHp p, Chat chat) async {
    LampiranKirim? gambar;
    if (p.gambar case final nama?) {
      gambar = await _unduhGambar(repo, p);
      if (!_ref.mounted) return;
      if (gambar == null) {
        await _hapusSinggahan(repo, nama);
        return _tutup(
          repo,
          p.id,
          StatusChatHp.gagal,
          alasan: 'gambar tidak terbaca di laptop',
        );
      }
    }
    // Saklar bisa dimatikan, atau pengguna laptop mengirim, tepat saat diambil.
    if (!_boleh) {
      return _tutup(
        repo,
        p.id,
        StatusChatHp.gagal,
        alasan: 'Laptop tidak menerima permintaan dari HP.',
      );
    }
    final jalan = _ref
        .read(chatProvider.notifier)
        .jawabDariHp(
          chat,
          p.pertanyaan,
          gambar: gambar,
          sesudahGambarTersimpan: gambar == null
              ? null
              : () => _hapusSinggahan(repo, gambar!.nama!),
        );
    if (jalan == null) {
      return _tutup(
        repo,
        p.id,
        StatusChatHp.gagal,
        alasan: 'Laptop belum bisa menjawab pertanyaan ini. Kirim ulang.',
      );
    }
    _aktif = p;
    _dicabut = false;
    final penanda = _ref.read(chatHpBerjalanProvider.notifier)
      ..atur(berjalan: true);
    if (_pakaiPewaktu) {
      _kabar = Timer.periodic(selangKabarChatHp, (_) => kirimKabar());
    }
    try {
      await jalan;
    } finally {
      _kabar?.cancel();
      _aktif = null;
      // Kabar yang masih terbang ditunggu supaya tidak menyusul hasil akhir.
      await _kabarJalan;
      if (_ref.mounted) penanda.atur(berjalan: false);
    }
    if (_dicabut || !_ref.mounted) return;
    await _tutupDari(repo, p.id, chat.id);
  }

  /// CP11: tahap dan teks sejauh ini. 0 baris berarti dibatalkan, dihentikan,
  /// atau dihapus dari HP: claude dihentikan.
  Future<void> kirimKabar() {
    final p = _aktif;
    if (p == null || _dicabut || _kabarJalan != null) {
      return _kabarJalan ?? Future<void>.value();
    }
    return _kabarJalan = _kirimKabar(p).whenComplete(() => _kabarJalan = null);
  }

  Future<void> _kirimKabar(PesanChatHp p) async {
    final repo = _ref.read(chatHpRepositoryProvider);
    if (repo == null) return;
    final terakhir = _ref.read(chatProvider).chat[p.chatId]?.pesan.lastOrNull;
    var tahap = TahapChatHp.ambilData;
    String? teks;
    if (terakhir != null && terakhir.jenis == JenisPesanChat.claude) {
      teks = terakhir.teks.isEmpty ? null : terakhir.teks;
      tahap = teks == null ? TahapChatHp.berpikir : TahapChatHp.menulis;
    }
    final bool ada;
    try {
      ada = await repo.perbarui(p.id, tahap: tahap, jawaban: teks);
    } on Object {
      // Jaringan putus sesaat: dicoba lagi pada kabar berikutnya.
      return;
    }
    if (ada || !identical(_aktif, p) || !_ref.mounted) return;
    _dicabut = true;
    if (_ref.read(chatProvider).idMenjawab == p.chatId) {
      _ref.read(chatProvider.notifier).berhenti();
    }
  }

  /// CP12: hasil akhir dibaca dari chat laptop.
  Future<void> _tutupDari(ChatHpRepository repo, String id, String chatId) {
    final akhir = _ref.read(chatProvider).chat[chatId]?.pesan.lastOrNull;
    if (akhir?.jenis == JenisPesanChat.claude) {
      final selesai = akhir!.status == StatusPesanChat.selesai;
      if (selesai || akhir.teks.isNotEmpty) {
        return _tutup(
          repo,
          id,
          selesai ? StatusChatHp.selesai : StatusChatHp.dihentikan,
          jawaban: akhir.teks,
          tanggalAcuan: akhir.tanggalAcuan,
          perluDicek: akhir.perluDicek,
        );
      }
      return _tutup(
        repo,
        id,
        StatusChatHp.gagal,
        alasan: 'Dihentikan di laptop sebelum ada jawaban.',
      );
    }
    final gagal = akhir?.jenis == JenisPesanChat.gagal ? akhir : null;
    return _tutup(
      repo,
      id,
      StatusChatHp.gagal,
      penyebab: gagal?.penyebab,
      alasan: gagal?.teks ?? 'Laptop tidak menghasilkan jawaban.',
    );
  }

  Future<void> _tutup(
    ChatHpRepository repo,
    String id,
    StatusChatHp status, {
    String? jawaban,
    String? tanggalAcuan,
    List<String>? perluDicek,
    PenyebabGagal? penyebab,
    String? alasan,
  }) async {
    for (var i = 0; ; i++) {
      try {
        await repo.tutup(
          id,
          status,
          jawaban: jawaban,
          tanggalAcuan: tanggalAcuan,
          perluDicek: perluDicek,
          penyebab: penyebab,
          alasan: alasan,
        );
        return;
      } on GalatChatHp catch (e) {
        // Sesudah menyerah, penyapu server menutupnya dalam 5 menit.
        if (e.jenis != JenisGalatChatHp.jaringan || i >= _ulanganTutup) return;
        await _tunda(Duration(seconds: 2 << i));
      }
    }
  }
}

/// Pekerja chat dari HP. Dibaca di `app.dart` supaya hidup selama app.
final pekerjaChatHpProvider = Provider<PekerjaChatHp>(PekerjaChatHp.new);
