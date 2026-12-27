/// Alur chat: kirim, berhenti, chat baru, riwayat, hapus, kirim ulang, pindah
/// saham.
///
/// Satu jawaban dalam satu waktu (CH4). Jawaban yang berjalan menempel pada
/// chatnya, bukan pada saham yang sedang tampil, jadi pindah saham tidak
/// memindahkannya. Isi pesan dan jawaban tidak pernah dicatat ke log (CH16).
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/jam.dart';
import '../../core/chat/cek_angka.dart';
import '../../core/chat/lanjut_sesi.dart';
import '../../core/chat/gambar_chat.dart';
import '../../core/chat/konstanta_chat.dart';
import '../../core/chat/model_chat.dart';
import '../../core/chat/panel_chat.dart';
import '../../core/chat/pembaca_stream.dart';
import '../../core/chat/penjalan_chat.dart';
import '../../core/chat/penyusun_data_chat.dart';
import '../../core/chat/perubahan_data.dart';
import '../../core/chat/teks_tampilan_chat.dart';
import '../../core/chat/uuid.dart';
import '../../core/swing/analisa_b/penyebab_gagal.dart';
import '../../data/analisa_b/providers_penjalan_claude.dart';
import '../../data/chat/providers_chat.dart';
import '../../data/chat/riwayat_chat.dart';
import 'isi_panel_chat.dart';
import 'konteks_chat.dart';
import 'pilihan_model.dart';
import 'tambahan_chat.dart';

/// Pembuat UUID; tes menimpanya.
final uuidChatProvider = Provider<String Function()>((ref) => uuidV4);

const String _gagalSimpan =
    'Riwayat chat tidak bisa disimpan di laptop, jadi Claude tidak dijalankan. '
    'Periksa ruang disk, lalu kirim ulang.';

/// Keadaan chat seluruh app.
class KeadaanChat {
  /// Membuat keadaan.
  const KeadaanChat({
    this.chat = const {},
    this.dipilih = const {},
    this.idMenjawab,
    this.kodeMenjawab,
    this.galatSimpan = false,
  });

  /// Chat yang sudah dimuat, per id.
  final Map<String, Chat> chat;

  /// Chat yang dibuka per kode saham; nilai null berarti chat baru yang masih
  /// kosong, kode yang tidak ada berarti riwayatnya belum dibaca.
  final Map<String, String?> dipilih;

  /// Chat yang sedang menjawab.
  final String? idMenjawab;

  /// CH4: saham yang sedang dijawab ("Masih menjawab chat BBCA").
  final String? kodeMenjawab;

  /// Riwayat terakhir gagal disimpan.
  final bool galatSimpan;

  /// Chat yang dibuka untuk [kode].
  Chat? chatUntuk(String kode) => chat[dipilih[kode]];
}

/// Gambar yang menyertai satu pertanyaan (CH12).
class LampiranKirim {
  /// Membuat lampiran. [nama] diisi saat kirim ulang, supaya berkas yang sama
  /// dipakai lagi dan tetap ikut terhapus bersama chatnya.
  const LampiranKirim({
    required this.png,
    this.sertakanData = false,
    this.nama,
  });

  /// Isi PNG.
  final Uint8List png;

  /// Data saham ikut dikirim.
  final bool sertakanData;

  /// Nama berkas yang sudah ada.
  final String? nama;
}

/// Daftar chat tersimpan satu saham, terbaru dulu.
final daftarChatProvider = FutureProvider.autoDispose
    .family<List<Chat>, String>(
      (ref, kode) => ref.watch(riwayatChatProvider).daftar(kode),
      retry: (_, _) => null,
    );

/// Notifier chat.
class ChatNotifier extends Notifier<KeadaanChat> {
  TokenBatalClaude? _token;
  Future<void>? _jalan;

  @override
  KeadaanChat build() {
    ref.onDispose(() => _token?.batal());
    return const KeadaanChat();
  }

  RiwayatChat get _riwayat => ref.read(riwayatChatProvider);
  DateTime _kini() => ref.read(sumberJamProvider)();
  String _uuid() => ref.read(uuidChatProvider)();

  /// Membuka chat terakhir [kode] bila riwayatnya belum pernah dibaca.
  Future<void> pindah(String kode) async {
    if (state.dipilih.containsKey(kode)) return;
    var daftar = const <Chat>[];
    try {
      daftar = await _riwayat.daftar(kode);
    } on Object {
      // Riwayat tidak terbaca: mulai dari chat baru.
    }
    if (!ref.mounted || state.dipilih.containsKey(kode)) return;
    final terbaru = daftar.firstOrNull;
    _ubah(
      // Yang sedang menjawab (mis. dari HP) lebih baru daripada salinan disk.
      chat: terbaru == null || terbaru.id == state.idMenjawab
          ? null
          : {...state.chat, terbaru.id: terbaru},
      dipilih: {...state.dipilih, kode: terbaru?.id},
    );
  }

  /// Memulai chat kosong untuk [kode]. Jawaban yang berjalan tidak berhenti.
  void chatBaru(String kode) => _ubah(dipilih: {...state.dipilih, kode: null});

  /// Membuka chat dari riwayat.
  void buka(Chat chat) {
    // Yang sedang menjawab sudah lebih baru daripada salinan di disk.
    final isi = chat.id == state.idMenjawab ? state.chat[chat.id]! : chat;
    _ubah(
      chat: {...state.chat, isi.id: isi},
      dipilih: {...state.dipilih, isi.kode: isi.id},
    );
  }

  /// Mengirim [pertanyaan] di chat [kode]. Salah bila pertanyaan tidak sah atau
  /// masih ada jawaban berjalan; benar setelah alurnya selesai. Dengan
  /// [gambar], tulisan boleh kosong.
  Future<bool> kirim(
    String kode,
    String pertanyaan, {
    LampiranKirim? gambar,
    PanelChat? panel,
  }) {
    final tanya = gambar != null && pertanyaan.trim().isEmpty
        ? pertanyaanBawaanGambar
        : pertanyaan.trim();
    if (!pertanyaanSah(tanya) || state.kodeMenjawab != null) {
      return Future.value(false);
    }
    // CH4: dikunci sebelum await pertama.
    final token = _token = TokenBatalClaude();
    _ubah(kodeMenjawab: () => kode);
    final jalan = _kirim(kode, tanya, token, gambar, panel);
    _jalan = jalan;
    return jalan.then((_) => true);
  }

  /// CP8: menjawab pertanyaan dari HP pada [awal] tanpa mengubah chat yang
  /// dibuka di laptop. Null bila sedang menjawab chat lain atau pertanyaannya
  /// tidak sah; selesai sesudah jawabannya tersimpan.
  ///
  /// [gambar] dari HP (CG5); [sesudahGambarTersimpan] dijalankan setelah
  /// gambarnya tersimpan di riwayat laptop dan sebelum claude berjalan.
  Future<void>? jawabDariHp(
    Chat awal,
    String pertanyaan, {
    LampiranKirim? gambar,
    Future<void> Function()? sesudahGambarTersimpan,
  }) {
    final tanya = pertanyaan.trim();
    if (!pertanyaanSah(tanya) || state.kodeMenjawab != null) return null;
    final token = _token = TokenBatalClaude();
    _ubah(kodeMenjawab: () => awal.kode, idMenjawab: () => awal.id);
    return _jalan = () async {
      try {
        await _tanya(
          awal,
          tanya,
          token,
          gambar,
          null,
          buka: false,
          dariHp: true,
          sesudahGambarTersimpan: sesudahGambarTersimpan,
        );
      } finally {
        _lepas(awal.kode);
      }
    }();
  }

  /// CH5: menghentikan jawaban; potongan yang sudah datang disimpan.
  void berhenti() => _token?.batal();

  /// CH5: dipakai saat app keluar; menunggu proses mati dan riwayat tersimpan.
  Future<void> berhentiDanTunggu() async {
    _token?.batal();
    await _jalan?.timeout(const Duration(seconds: 20), onTimeout: () {});
  }

  /// Mengirim ulang pertanyaan yang gagal.
  Future<bool> kirimUlang(String kode) {
    final chat = state.chatUntuk(kode);
    if (chat == null ||
        state.kodeMenjawab != null ||
        chat.pesan.lastOrNull?.jenis != JenisPesanChat.gagal) {
      return Future.value(false);
    }
    var i = chat.pesan.lastIndexWhere(
      (p) => p.jenis == JenisPesanChat.pengguna,
    );
    if (i < 0) return Future.value(false);
    final asal = chat.pesan[i];
    final tanya = asal.teks;
    // Garis "data diperbarui" di atasnya akan dibuat lagi oleh kiriman ulang.
    if (i > 0 && chat.pesan[i - 1].jenis == JenisPesanChat.pemisah) i--;
    final panel = PanelChat.values
        .where((p) => p.nama == asal.panel)
        .firstOrNull;
    Future<bool> ulang(LampiranKirim? gambar) {
      _terbit(chat.dengan(pesan: chat.pesan.sublist(0, i)));
      return kirim(kode, tanya, gambar: gambar, panel: panel);
    }

    final nama = asal.gambar;
    if (nama == null) return ulang(null);
    return _riwayat.bacaGambar(nama).then((png) {
      // Tanpa berkasnya, pertanyaan tentang gambar tidak dikirim.
      if (png == null || !ref.mounted || state.kodeMenjawab != null) {
        return Future.value(false);
      }
      return ulang(
        LampiranKirim(
          png: png,
          sertakanData: asal.denganData ?? false,
          nama: nama,
        ),
      );
    });
  }

  /// CH14: menghapus satu chat. Yang sedang menjawab dihentikan dulu.
  Future<HasilHapus> hapus(String id) async {
    if (state.idMenjawab == id) await berhentiDanTunggu();
    final hasil = await _riwayat.hapus(id);
    if (!ref.mounted) return hasil;
    final kode = state.chat[id]?.kode;
    if (hasil.bersih) _buang({id});
    if (kode != null) ref.invalidate(daftarChatProvider(kode));
    return hasil;
  }

  /// U4 (USULAN): menghapus semua chat saham [kode] saja.
  Future<HasilHapus> hapusSemua(String kode) async {
    if (state.kodeMenjawab == kode) await berhentiDanTunggu();
    final hasil = await _riwayat.hapusSemua(kode);
    final tersisa = hasil.bersih
        ? const <String>{}
        : {for (final c in await _riwayat.daftar(kode)) c.id};
    if (!ref.mounted) return hasil;
    _buang({
      for (final c in state.chat.values)
        if (c.kode == kode && !tersisa.contains(c.id)) c.id,
    });
    if (hasil.bersih) chatBaru(kode);
    ref.invalidate(daftarChatProvider(kode));
    return hasil;
  }

  void _buang(Set<String> id) => _ubah(
    chat: {
      for (final e in state.chat.entries)
        if (!id.contains(e.key)) e.key: e.value,
    },
    dipilih: {
      for (final e in state.dipilih.entries)
        e.key: id.contains(e.value) ? null : e.value,
    },
  );

  void _ubah({
    Map<String, Chat>? chat,
    Map<String, String?>? dipilih,
    String? Function()? idMenjawab,
    String? Function()? kodeMenjawab,
    bool? galatSimpan,
  }) {
    if (!ref.mounted) return;
    state = KeadaanChat(
      chat: chat ?? state.chat,
      dipilih: dipilih ?? state.dipilih,
      idMenjawab: idMenjawab == null ? state.idMenjawab : idMenjawab(),
      kodeMenjawab: kodeMenjawab == null ? state.kodeMenjawab : kodeMenjawab(),
      galatSimpan: galatSimpan ?? state.galatSimpan,
    );
  }

  /// Menaruh [chat] di keadaan tanpa mengubah chat mana yang dibuka.
  void _terbit(Chat chat) {
    if (ref.mounted) _ubah(chat: {...state.chat, chat.id: chat});
  }

  Future<bool> _simpan(Chat chat) async {
    if (!ref.mounted) return false;
    _terbit(chat);
    try {
      await _riwayat.simpan(chat);
      _ubah(galatSimpan: false);
      return true;
    } on Object {
      _ubah(galatSimpan: true);
      return false;
    }
  }

  PesanChat _pesan(
    JenisPesanChat jenis,
    String teks, {
    StatusPesanChat status = StatusPesanChat.selesai,
    String? tanggalAcuan,
    List<String>? perluDicek,
    PenyebabGagal? penyebab,
    String? gambar,
    String? panel,
    bool? denganData,
  }) => PesanChat(
    jenis: jenis,
    status: status,
    teks: teks,
    waktu: _kini(),
    tanggalAcuan: tanggalAcuan,
    perluDicek: perluDicek,
    penyebab: penyebab,
    gambar: gambar,
    panel: panel,
    denganData: denganData,
  );

  Chat _tambah(Chat chat, PesanChat p) =>
      chat.dengan(pesan: [...chat.pesan, p], diubah: p.waktu);

  Future<void> _gagalkan(Chat chat, PenyebabGagal? penyebab, {String? teks}) =>
      _simpan(
        _tambah(
          chat,
          _pesan(
            JenisPesanChat.gagal,
            teks ?? rincianGagalChat(penyebab),
            status: StatusPesanChat.gagal,
            penyebab: penyebab,
          ),
        ),
      );

  Future<void> _kirim(
    String kode,
    String tanya,
    TokenBatalClaude token,
    LampiranKirim? gambar,
    PanelChat? panel,
  ) async {
    try {
      await pindah(kode);
      if (!ref.mounted) return;
      final chat =
          state.chatUntuk(kode) ??
          Chat.baru(id: _uuid(), kode: kode, waktu: _kini());
      await _tanya(
        chat,
        tanya,
        token,
        gambar,
        panel,
        buka: true,
        dariHp: false,
      );
    } finally {
      _lepas(kode);
    }
  }

  /// Inti satu kiriman pada chat [awal]. [buka] menjadikannya chat yang tampil
  /// untuk sahamnya; [dariHp] memakai model dan teks sistem HP (CP10).
  Future<void> _tanya(
    Chat awal,
    String tanya,
    TokenBatalClaude token,
    LampiranKirim? gambar,
    PanelChat? panel, {
    required bool buka,
    required bool dariHp,
    Future<void> Function()? sesudahGambarTersimpan,
  }) async {
    final namaGambar = gambar == null ? null : gambar.nama ?? '${_uuid()}.png';
    final chat = _tambah(
      awal,
      _pesan(
        JenisPesanChat.pengguna,
        tanya,
        gambar: namaGambar,
        panel: panel?.nama,
        denganData: gambar?.sertakanData,
      ),
    );
    _ubah(
      chat: {...state.chat, chat.id: chat},
      dipilih: buka ? {...state.dipilih, chat.kode: chat.id} : null,
      idMenjawab: () => chat.id,
    );
    // Riwayat dulu, baru berkasnya: gambar tanpa catatan tidak bisa dihapus.
    if (gambar != null && await _simpan(chat)) {
      try {
        await _riwayat.simpanGambar(namaGambar!, gambar.png);
      } on Object {
        _ubah(galatSimpan: true);
      }
    }
    await sesudahGambarTersimpan?.call();
    if (!ref.mounted) return;
    await _jawab(chat, tanya, token, gambar, panel, dariHp: dariHp);
  }

  /// Membuka kunci "sedang menjawab" untuk [kode].
  void _lepas(String kode) {
    _token = null;
    _ubah(idMenjawab: () => null, kodeMenjawab: () => null);
    if (ref.mounted) ref.invalidate(daftarChatProvider(kode));
  }

  Future<void> _jawab(
    Chat awal,
    String tanya,
    TokenBatalClaude token,
    LampiranKirim? gambar,
    PanelChat? panel, {
    required bool dariHp,
  }) async {
    var chat = awal;
    // CH2: sama dengan analisa B.
    if (ref.read(peringatanEnvTerlarangProvider)) {
      return _gagalkan(chat, PenyebabGagal.kunci);
    }
    // CH12: bersama gambar, data saham hanya ikut bila dicentang.
    final tanpaData = gambar != null && !gambar.sertakanData;
    // CH8c: chat umum tidak punya saham sendiri, hanya data tambahan.
    final KonteksChat? konteks;
    final String sistem;
    String? isiPanel;
    var tambahan = const <TambahanChat>[];
    try {
      konteks = chat.kode == kodeChatUmum
          ? null
          : await ref.read(penyusunKonteksChatProvider)(chat.kode);
      sistem = await ref.read(
        (dariHp ? teksSistemChatHpProvider : teksSistemChatProvider).future,
      );
      if (panel != null) {
        isiPanel = await ref.read(isiPanelChatProvider)(panel);
      }
      // CH8c: saham yang disebut, watchlist, dan fundamental.
      if (!tanpaData) {
        tambahan = await ref.read(penyusunTambahanChatProvider)(
          tanya,
          chat.kode,
        );
      }
    } on Object {
      return _gagalkan(chat, null);
    }
    if (!ref.mounted) return;
    if (tambahan.isNotEmpty) chat = _catatTambahan(chat, tambahan);
    final data = konteks?.data;
    var sesi = tentukanSesi(chat, idBaru: _uuid());
    var kirim = tanpaData || data == null
        ? null
        : tentukanKirimData(
            data: data,
            terakhir: chat.sidik,
            sesiBaru: sesi is! SesiLanjut,
          );
    final tanggalData = tanpaData ? null : data?.tanggalAcuan;
    // CH8a: garisnya di atas pertanyaan yang membawa data baru.
    if (kirim != null && kirim.pemisah) {
      final pesan = [...chat.pesan];
      pesan.insert(
        pesan.length - 1,
        _pesan(JenisPesanChat.pemisah, data!.tanggalAcuan),
      );
      chat = chat.dengan(pesan: pesan);
    }
    final dasar = chat.pesan;

    while (true) {
      // CH14: sesi tercatat di disk SEBELUM claude dijalankan.
      chat = chat.catatSesi(sesi.idSesi).dengan(pesan: dasar);
      if (!await _simpan(chat)) {
        return _gagalkan(chat, null, teks: _gagalSimpan);
      }

      // Yang sama persis sudah ada di sesi yang dilanjutkan.
      final teksTambahan = [
        for (final t in tambahan)
          if (!sesi.lanjutkan || !chat.dataTerkirim.contains(t.teks)) t.teks,
      ];
      var berjalan = '';
      void tampil() => _terbit(
        chat.dengan(
          pesan: [
            ...dasar,
            _pesan(
              JenisPesanChat.claude,
              berjalan,
              status: StatusPesanChat.berjalan,
              tanggalAcuan: tanggalData,
            ),
          ],
        ),
      );

      ChatSelesai? selesai;
      ChatGagal? gagal;
      var dijalankan = false;
      if (!token.dibatalkan && ref.mounted) {
        dijalankan = true;
        tampil();
        final permintaan = PermintaanChat(
          teks: susunPesanChat(
            pertanyaan: tanya,
            data: kirim,
            riwayat: sesi.riwayat,
            panel: panel?.nama,
            isiPanel: isiPanel,
            tambahan: teksTambahan,
          ),
          teksSistem: sistem,
          idSesi: sesi.idSesi,
          lanjutkan: sesi.lanjutkan,
          gambarPng: gambar?.png,
          model: dariHp ? modelChatHp : ref.read(modelChatProvider),
          namaBerkasSistem: dariHp
              ? namaBerkasSistemChatHp
              : namaBerkasSistemChat,
        );
        try {
          await for (final k
              in ref
                  .read(penjalanChatProvider)
                  .jalankan(permintaan, batal: token)) {
            switch (k) {
              case ChatPotongan(:final teks):
                berjalan += teks;
                tampil();
              case ChatSelesai():
                selesai = k;
              case ChatGagal():
                gagal = k;
              case ChatMulai():
                break;
            }
          }
        } on Object {
          gagal = const ChatGagal(rincian: 'penjalan galat');
        }
      }

      // Notifier sudah dibuang (app ditutup): tidak ada lagi yang menampung.
      if (!ref.mounted) return;

      final terkirim = [
        ...chat.dataTerkirim,
        if (dijalankan) ...[?kirim?.teks, ...teksTambahan, ?isiPanel],
      ];
      if (selesai != null) {
        chat = chat
            .sahkanSesi(selesai.idSesi ?? sesi.idSesi)
            .dengan(sidik: kirim?.sidik, dataTerkirim: terkirim);
        chat = _tambah(
          chat,
          _pesan(
            JenisPesanChat.claude,
            selesai.teks,
            tanggalAcuan: tanggalData,
            // CH12: angka dari gambar tidak bisa dicek dengan data app.
            perluDicek: gambar == null
                ? _cek(selesai.teks, dasar, data, terkirim, chat.angkaLain)
                : null,
          ),
        );
        await _simpan(chat);
        return;
      }

      if (gagal != null && !token.dibatalkan) {
        // CH6: hanya sesi yang hilang, dan hanya sekali.
        final pulih = pulihkanSesi(
          sebelumnya: sesi,
          gagal: gagal,
          chat: chat,
          idBaru: _uuid(),
        );
        if (pulih == null) return _gagalkan(chat, gagal.penyebab);
        sesi = pulih;
        chat = chat.lupakanSesi();
        if (!tanpaData && data != null) {
          kirim = tentukanKirimData(
            data: data,
            terakhir: chat.sidik,
            sesiBaru: true,
          );
        }
        continue;
      }

      // CH5: dihentikan; yang sudah datang disimpan.
      chat = chat.dengan(dataTerkirim: terkirim);
      await _simpan(
        _tambah(
          chat,
          _pesan(
            JenisPesanChat.claude,
            berjalan,
            status: StatusPesanChat.dihentikan,
            tanggalAcuan: tanggalData,
            perluDicek: gambar == null
                ? _cek(berjalan, dasar, data, terkirim, chat.angkaLain)
                : null,
          ),
        ),
      );
      return;
    }
  }

  /// Mencatat nama data tambahan pada pertanyaan terakhir, dan nilai
  /// berlabelnya pada chat untuk cek angka.
  Chat _catatTambahan(Chat chat, List<TambahanChat> tambahan) {
    final i = chat.pesan.lastIndexWhere(
      (p) => p.jenis == JenisPesanChat.pengguna,
    );
    final angka = {...chat.angkaLain};
    for (final t in tambahan) {
      for (final e in t.angka.entries) {
        angka[e.key] = {...?angka[e.key], ...e.value}.toList();
      }
    }
    return chat.dengan(
      angkaLain: angka,
      pesan: [
        ...chat.pesan,
      ]..[i] = chat.pesan[i].denganDataIkut([for (final t in tambahan) t.nama]),
    );
  }

  /// CH9: angka yang tidak ada di data maupun di pertanyaan pengguna. Null bila
  /// tidak bisa dicek.
  List<String>? _cek(
    String jawaban,
    List<PesanChat> pesan,
    DataChatTersusun? data,
    List<String> terkirim,
    Map<String, List<double>> angkaLain,
  ) {
    final semuaTutup = [?data?.tutup, ...?angkaLain['tutup']];
    if (semuaTutup.isEmpty || jawaban.isEmpty) return null;
    // Harga terkecil menentukan apakah bilangan bulat kecil dianggap harga.
    final tutup = semuaTutup.reduce(math.min);
    final kolom = {...?data?.kolom};
    for (final e in angkaLain.entries) {
      if (e.key != 'tutup') kolom[e.key] = [...?kolom[e.key], ...e.value];
    }
    return angkaPerluDicek(
      jawaban,
      DataCek(
        teks: [
          ...terkirim,
          for (final p in pesan)
            if (p.jenis == JenisPesanChat.pengguna) p.teks,
        ].join('\n'),
        tutup: tutup,
        level: data?.angkaLevel ?? const {},
        kolom: kolom,
      ),
    );
  }
}

/// Chat app desktop.
final chatProvider = NotifierProvider<ChatNotifier, KeadaanChat>(
  ChatNotifier.new,
);
