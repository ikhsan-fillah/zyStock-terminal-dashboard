/// Layar chat dengan Claude lewat laptop (CP13 sampai CP22), di luar kerangka
/// tab, tanpa dock.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/jam.dart';
import '../../bersama/saham_terpilih.dart';
import '../../core/chat/gambar_chat.dart';
import '../../core/chat/konstanta_chat.dart' show batasHurufPertanyaan;
import '../../core/chat/model_chat.dart' show rincianGagalChat;
import '../../core/chat/perubahan_data.dart' show pertanyaanSah;
import '../../core/chat/teks_tampilan_chat.dart';
import '../../core/chat_hp/model_chat_hp.dart';
import '../../core/chat_hp/tampilan_chat_hp.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../data/chat/olah_gambar_chat.dart';
import '../../data/seluler/sumber_gambar_hp.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_chat_hp.dart';
import 'gerak_getar.dart';
import 'isi_chat_hp.dart';
import 'komponen_ihsg.dart' show teksBesar;
import 'lembar_seluler.dart';
import 'rute_seluler.dart';

/// Kunci kotak tulis chat.
const Key kunciKotakChat = Key('kotak-chat');

/// Jarak dari dasar yang masih dianggap "di dasar".
const double _ambangDasar = 40;

/// Layar chat.
class LayarChatHp extends ConsumerStatefulWidget {
  /// Membuat layar untuk [kode]; null berarti chat umum.
  const LayarChatHp({this.kode, super.key});

  /// Subjek awal chat.
  final String? kode;

  @override
  ConsumerState<LayarChatHp> createState() => _LayarChatState();
}

class _LayarChatState extends ConsumerState<LayarChatHp> {
  late String _kode = _kodeSah(widget.kode);
  late final ChatHpNotifier _chat;
  final _teks = TextEditingController();
  final _gulir = ScrollController();

  /// Chat yang ditampilkan; null berarti chat terbaru untuk [_kode].
  String? _chatId;

  /// Tombol "+" ditekan: tampilan kosong sampai kiriman pertama.
  bool _baru = false;

  /// Daftar mengikuti dasar, kecuali pengguna sedang membaca ke atas.
  bool _ikuti = true;

  String? _galat;

  /// Gambar terpasang di kotak tulis (hasil olahan, CG2).
  Uint8List? _lampiran;

  /// CG3: mati bawaannya.
  bool _sertakan = false;

  /// Salinan gambar yang sudah dibaca dari HP, supaya tidak dibaca ulang tiap
  /// menggambar.
  final Map<String, Uint8List> _salinan = {};

  static String _kodeSah(String? kode) =>
      kode != null && (isIndeks(kode) || RegExp(r'^[A-Z]{4}$').hasMatch(kode))
      ? kode
      : kodeChatUmum;

  @override
  void initState() {
    super.initState();
    _chat = ref.read(chatHpHpProvider.notifier)..layarDibuka();
    unawaited(_ambilTertinggal());
  }

  /// CG1: kamera ditutup sistem, hasilnya diambil saat chat dibuka lagi.
  Future<void> _ambilTertinggal() async {
    final byte = await ref.read(pemilihGambarHpProvider).yangTertinggal();
    if (byte != null && mounted) await _pasang(byte);
  }

  /// CG2: hanya hasil olahan yang dipakai.
  Future<void> _pasang(Uint8List byte) async {
    if (!berkasGambarDidukung(byte)) {
      setState(() => _galat = pesanBukanGambar);
      return;
    }
    final hasil = await ref.read(pengolahGambarChatProvider)(byte);
    if (!mounted) return;
    setState(() {
      switch (hasil) {
        case GambarSiap(:final png):
          _lampiran = png;
          _sertakan = false;
          _galat = null;
        case GambarDitolak(:final pesan):
          _galat = pesan;
      }
    });
  }

  Future<void> _lampirkan() async {
    FocusScope.of(context).unfocus();
    final sumber = await bukaLembarSeluler<SumberGambarHp>(
      context,
      builder: (_) => const _LembarSumberGambar(),
    );
    if (sumber == null || !mounted) return;
    final Uint8List? byte;
    try {
      byte = await ref.read(pemilihGambarHpProvider).ambil(sumber);
    } on Object {
      if (mounted) setState(() => _galat = 'Gambar tidak bisa dibuka.');
      return;
    }
    if (byte != null && mounted) await _pasang(byte);
  }

  Uint8List? _gambarPesan(String? nama) {
    if (nama == null) return null;
    final ada = _salinan[nama];
    if (ada != null) return ada;
    final byte = _chat.salinanGambar(nama);
    if (byte != null) _salinan[nama] = byte;
    return byte;
  }

  /// Isian kembali ke kotak tulis (dibatalkan, ditolak, atau "Ubah dulu").
  void _kembalikan(UnggahanChatHp u) {
    setState(() {
      _lampiran = u.png;
      _sertakan = u.sertakanData;
    });
    final teks = u.pertanyaan == pertanyaanBawaanGambar ? '' : u.pertanyaan;
    _teks.value = TextEditingValue(
      text: teks,
      selection: TextSelection.collapsed(offset: teks.length),
    );
  }

  Future<void> _kirimGambar(UnggahanChatHp u) async {
    setState(() => _ikuti = true);
    final id = await _coba(() => _chat.kirimGambar(u));
    if (!mounted) return;
    if (id != null) {
      ref.read(getarProvider)(JenisGetar.jadi);
      setState(() => _chatId = id);
      return;
    }
    // Ditolak server (bukan gagal unggah, yang punya kartunya sendiri).
    if (_galat != null) _kembalikan(u);
  }

  @override
  void dispose() {
    _chat.layarDitutup();
    _teks.dispose();
    _gulir.dispose();
    super.dispose();
  }

  void _keDasar() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_ikuti || !_gulir.hasClients) return;
      final dasar = _gulir.position.maxScrollExtent;
      if (_gulir.offset != dasar) _gulir.jumpTo(dasar);
    });
  }

  /// Menjalankan [kerja]; penolakan server ditulis di atas kotak tulis.
  Future<T?> _coba<T>(Future<T> Function() kerja) async {
    if (_galat != null) setState(() => _galat = null);
    try {
      return await kerja();
    } on GalatChatHp catch (e) {
      if (mounted) setState(() => _galat = e.pesan);
      return null;
    }
  }

  Future<void> _kirim(String teks, ChatHp? chat, bool offline) async {
    var tanya = teks.trim();
    final lampiran = _lampiran;
    if (lampiran != null) {
      if (tanya.isEmpty) tanya = pertanyaanBawaanGambar;
      if (offline || !pertanyaanSah(tanya)) return;
      final u = UnggahanChatHp(
        kode: _kode,
        chatId: chat?.id,
        pertanyaan: tanya,
        png: lampiran,
        sertakanData: _sertakan,
      );
      _teks.clear();
      setState(() => _lampiran = null);
      return _kirimGambar(u);
    }
    if (offline || !pertanyaanSah(tanya)) return;
    final id = await _coba(
      () => _chat.kirim(kode: _kode, pertanyaan: tanya, chatId: chat?.id),
    );
    // CP17: teks tetap di kotak sampai server menerima.
    if (!mounted || id == null) return;
    ref.read(getarProvider)(JenisGetar.jadi);
    if (_teks.text.trim() == tanya) _teks.clear();
    setState(() {
      _chatId = id;
      _ikuti = true;
    });
  }

  Future<void> _kirimUlang(PesanChatHp p) async {
    _ikuti = true;
    final nama = p.gambar;
    if (nama == null) {
      await _coba(() => _chat.kirimUlang(p));
      return;
    }
    final png = _gambarPesan(nama);
    if (png == null) {
      setState(() => _galat = 'Gambar tidak ada di HP ini. Lampirkan lagi.');
      return;
    }
    await _kirimGambar(
      UnggahanChatHp(
        kode: _kode,
        chatId: p.chatId,
        pertanyaan: p.pertanyaan,
        png: png,
        sertakanData: p.sertakanData ?? false,
        ulangDari: p,
      ),
    );
  }

  /// CP15: sebelum ada huruf, pertanyaan kembali ke kotak tulis.
  Future<void> _batalkan(PesanChatHp p) async {
    final png = _gambarPesan(p.gambar);
    final jadi = await _coba(() => _chat.batalkan(p.id));
    if (!mounted || jadi != true || _teks.text.isNotEmpty) return;
    if (png != null && _lampiran == null) {
      _kembalikan(
        UnggahanChatHp(
          kode: _kode,
          pertanyaan: p.pertanyaan,
          png: png,
          sertakanData: p.sertakanData ?? false,
        ),
      );
      return;
    }
    _teks.value = TextEditingValue(
      text: p.pertanyaan,
      selection: TextSelection.collapsed(offset: p.pertanyaan.length),
    );
  }

  void _ganti() => setState(() {
    _kode = kodeBerikutnyaHp(_kode, ref.read(sahamTerpilihProvider));
    _chatId = null;
    _baru = false;
    _galat = null;
    _ikuti = true;
  });

  /// Riwayat mengembalikan id chat yang dipilih.
  Future<void> _bukaRiwayat() async {
    final id = await context.push<String>(rutRiwayatChatSeluler);
    if (!mounted) return;
    final chat = ref.read(chatHpHpProvider).chatBerId(id);
    if (chat == null) return;
    setState(() {
      _kode = chat.kode;
      _chatId = chat.id;
      _baru = false;
      _galat = null;
      _ikuti = true;
    });
  }

  void _tutup() =>
      context.canPop() ? context.pop() : context.go(rutIhsgSeluler);

  @override
  Widget build(BuildContext context) {
    final keadaan = ref.watch(chatHpHpProvider);
    final gerak = ref.watch(sakelarGerakPenuhProvider);
    final chat =
        keadaan.chatBerId(_chatId) ?? (_baru ? null : keadaan.chatUntuk(_kode));
    // CP15: yang dibatalkan tidak tampil.
    final pesan = [
      for (final p in chat?.pesan ?? const <PesanChatHp>[])
        if (p.status != StatusChatHp.batal) p,
    ];
    if (chat != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _chat.tandaiDibaca(chat.id);
      });
    }

    return Scaffold(
      backgroundColor: WarnaSeluler.dasar,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, batas) => Column(
            children: [
              _kepala(
                MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
              ),
              Expanded(child: _daftar(keadaan, chat, pesan, gerak)),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: batas.maxHeight * 0.6),
                child: SingleChildScrollView(
                  reverse: true,
                  child: _bawah(keadaan, chat, pesan),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Seperti bilah atas: teks sistem besar tidak boleh memakan layar chat.
  Widget _kepala(TextScaler skala) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
    child: Row(
      children: [
        TombolBulat(
          ikon: JenisIkon.turun,
          label: 'Tutup chat',
          latar: Colors.transparent,
          onTekan: _tutup,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Tanya Claude',
                  maxLines: 1,
                  textScaler: skala,
                  overflow: TextOverflow.ellipsis,
                  style: HurufSeluler.judul(20, warna: WarnaSeluler.teks),
                ),
              ),
              Text(
                'Sonnet, lewat laptop',
                maxLines: 1,
                textScaler: skala,
                overflow: TextOverflow.ellipsis,
                style: HurufSeluler.isi(
                  13,
                  berat: FontWeight.w600,
                  warna: WarnaSeluler.teks3,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        TombolBulat(
          ikon: JenisIkon.riwayat,
          label: 'Riwayat chat',
          onTekan: () => unawaited(_bukaRiwayat()),
        ),
        const SizedBox(width: 8),
        TombolBulat(
          ikon: JenisIkon.tambah,
          label: 'Chat baru',
          onTekan: () => setState(() {
            _baru = true;
            _chatId = null;
            _galat = null;
            _ikuti = true;
          }),
        ),
      ],
    ),
  );

  Widget _daftar(
    KeadaanChatHp keadaan,
    ChatHp? chat,
    List<PesanChatHp> pesan,
    bool gerak,
  ) => LayoutBuilder(
    builder: (context, batas) {
      // Gambar yang sedang diunggah belum punya baris.
      final u = keadaan.unggahan;
      final unggahan =
          u != null &&
              (u.chatId == null ? u.kode == _kode : u.chatId == chat?.id)
          ? u
          : null;
      final kosong = pesan.isEmpty && unggahan == null;
      // Chat kosong tidak diikutkan ke dasar: judulnya dibaca dulu.
      if (!kosong) _keDasar();
      final offline = keadaan.offline
          ? const KartuKeadaanChatHp(
              judul: 'HP sedang offline',
              isi:
                  'Chat lama tetap bisa dibaca. Pertanyaan baru bisa dikirim '
                  'setelah HP tersambung lagi.',
            )
          : null;
      return NotificationListener<ScrollUpdateNotification>(
        onNotification: (n) {
          if (n.dragDetails != null) {
            _ikuti = n.metrics.extentAfter < _ambangDasar;
          }
          return false;
        },
        child: SingleChildScrollView(
          controller: _gulir,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (batas.maxHeight - 28).clamp(0, double.infinity),
            ),
            child: Column(
              mainAxisAlignment: kosong
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 24,
              children: [
                if (kosong) _awal(chat, keadaan.offline),
                for (final p in pesan) ...[
                  GelembungTanyaHp(
                    p.pertanyaan,
                    adaGambar: p.gambar != null,
                    gambar: _gambarPesan(p.gambar),
                  ),
                  ?_isi(p, gerak),
                ],
                if (unggahan != null) ...[
                  GelembungTanyaHp(
                    unggahan.pertanyaan,
                    adaGambar: true,
                    gambar: unggahan.png,
                  ),
                  _isiUnggahan(unggahan, gerak),
                ],
                ?offline,
              ],
            ),
          ),
        ),
      );
    },
  );

  /// CG4: mengunggah, atau gagal.
  Widget _isiUnggahan(UnggahanChatHp u, bool gerak) => u.gagal
      ? KartuKeadaanChatHp(
          judul: 'Gambar gagal terkirim',
          isi:
              'Gambar dan pertanyaanmu masih ada di sini. Periksa koneksi, '
              'lalu kirim ulang.',
          tombol: [
            (
              label: 'Kirim ulang',
              utama: true,
              onTekan: () => unawaited(_kirimGambar(u)),
            ),
            (
              label: 'Ubah dulu',
              utama: false,
              onTekan: () {
                final isi = _chat.batalUnggah();
                if (isi != null) _kembalikan(isi);
              },
            ),
          ],
        )
      // Pustakanya tidak memberi kemajuan, jadi tanpa persen.
      : KemajuanChatHp(
          keadaan: KeadaanTanyaHp.terkirim,
          teks: 'Mengunggah gambar',
          gerak: gerak,
        );

  /// Yang tampil di bawah satu pertanyaan.
  Widget? _isi(PesanChatHp p, bool gerak) {
    final sekarang = ref.read(sumberJamProvider)();
    final tanya = keadaanTanyaHp(p, sekarang);
    final ada = (p.jawaban ?? '').isNotEmpty;
    final ulang = (
      label: 'Kirim ulang',
      utama: true,
      onTekan: () => unawaited(_kirimUlang(p)),
    );
    KemajuanChatHp kemajuan(String teks) =>
        KemajuanChatHp(keadaan: tanya, teks: teks, gerak: gerak);
    Widget denganJawaban(Widget kartu) => ada
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              JawabanChatHp(p, berjalan: false, dihentikan: true),
              kartu,
            ],
          )
        : kartu;

    return switch (tanya) {
      KeadaanTanyaHp.terkirim ||
      KeadaanTanyaHp.ambilData ||
      KeadaanTanyaHp.berpikir => kemajuan(teksTahapHp(tanya, _kode)),
      KeadaanTanyaHp.menulis =>
        ada
            ? JawabanChatHp(p, berjalan: true)
            : kemajuan(teksTahapHp(tanya, _kode)),
      KeadaanTanyaHp.belumDijawab => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          kemajuan(
            'Belum diambil laptop, sudah '
            '${sekarang.difference(p.dibuat).inMinutes} menit',
          ),
          KartuKeadaanChatHp(
            judul: 'Laptop belum menjawab',
            isi:
                'Pertanyaanmu tersimpan dan dijawab begitu laptop siap, '
                'paling lama 12 jam.',
            cek: const [
              'Laptop menyala dan tersambung internet',
              'App zyStock di laptop terbuka dan sudah login',
              'Saklar "Terima permintaan dari HP" menyala',
            ],
            tombol: [
              (
                label: 'Batalkan pertanyaan',
                utama: true,
                onTekan: () => unawaited(_batalkan(p)),
              ),
            ],
          ),
        ],
      ),
      KeadaanTanyaHp.selesai => JawabanChatHp(p, berjalan: false),
      KeadaanTanyaHp.dihentikan => JawabanChatHp(
        p,
        berjalan: false,
        dihentikan: true,
      ),
      KeadaanTanyaHp.langgananPenuh => denganJawaban(
        KartuKeadaanChatHp(
          judul: 'Batas langganan Claude penuh',
          isi:
              'Pertanyaanmu masih ada di sini. Kirim ulang setelah batasnya '
              'dibuka lagi.',
          tombol: [ulang],
        ),
      ),
      KeadaanTanyaHp.gagal => denganJawaban(
        KartuKeadaanChatHp(
          judul: 'Claude tidak menjawab', // (U)
          isi: p.alasan ?? rincianGagalChat(p.penyebab),
          tombol: [ulang],
        ),
      ),
      KeadaanTanyaHp.kedaluwarsa => KartuKeadaanChatHp(
        judul: 'Pertanyaan ini kedaluwarsa',
        isi:
            'Laptop tidak mengambilnya dalam 12 jam. Tidak ada yang '
            'dijalankan.',
        tombol: [
          ulang,
          (
            label: 'Hapus',
            utama: false,
            onTekan: () => unawaited(_coba(() => _chat.hapusPesan(p.id))),
          ),
        ],
      ),
      KeadaanTanyaHp.dibatalkan => null,
    };
  }

  /// Chat yang masih kosong.
  Widget _awal(ChatHp? chat, bool offline) {
    final umum = _kode == kodeChatUmum;
    final label = labelKodeChat(_kode);
    final skala = MediaQuery.textScalerOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Tanya soal ${umum ? 'saham' : label}',
            textScaler: skala.clamp(maxScaleFactor: 1.2),
            style: HurufSeluler.judul(
              60,
              warna: WarnaSeluler.teks,
              tinggi: 0.9,
            ),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Pertanyaanmu dijawab Claude di laptop, memakai data '
          '${umum ? 'zyStock' : label} di app.',
          style: HurufSeluler.isi(16, warna: WarnaSeluler.teks2),
        ),
        const SizedBox(height: 14),
        for (final saran in saranChat(_kode))
          InkWell(
            onTap: () => unawaited(_kirim(saran, chat, offline)),
            child: Container(
              constraints: const BoxConstraints(minHeight: 60),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: WarnaSeluler.garis)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      saran,
                      style: HurufSeluler.isi(
                        17,
                        berat: FontWeight.w700,
                        warna: WarnaSeluler.teks,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const IkonSeluler(
                    JenisIkon.sarankan,
                    ukuran: 20,
                    tebal: 2.4,
                    warna: WarnaSeluler.unguTerang,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  /// Keping konteks, kotak tulis, dan "Bukan saran investasi".
  Widget _bawah(KeadaanChatHp keadaan, ChatHp? chat, List<PesanChatHp> pesan) {
    final akhir = pesan.isEmpty ? null : pesan.last;
    final aktif = akhir != null && akhir.status.aktif ? akhir : null;
    final label = labelKodeChat(_kode);
    final tanggal = ref.watch(
      tanggalDataChatHpProvider(
        isIndeks(_kode) || _kode == kodeChatUmum ? kodeIhsgYahoo : _kode,
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                container: true,
                button: true,
                label: 'Chat tentang $label, ganti',
                excludeSemantics: true,
                onTap: _ganti,
                child: Material(
                  color: WarnaSeluler.unguIsi,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _ganti,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: BentukSeluler.sentuhMinimum,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              label,
                              style: HurufSeluler.isi(
                                14,
                                berat: FontWeight.w700,
                                warna: WarnaSeluler.unguTeks,
                                tinggi: 1.2,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const IkonSeluler(
                              JenisIkon.turun,
                              ukuran: 16,
                              tebal: 2.4,
                              warna: WarnaSeluler.unguTeks,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _lampiran != null && !_sertakan
                      ? 'Data app tidak ikut dikirim'
                      : 'Data penutupan ${formatTanggal(tanggal)}',
                  style: HurufSeluler.isi(
                    13,
                    berat: FontWeight.w600,
                    warna: WarnaSeluler.teks2,
                  ),
                ),
              ),
            ],
          ),
          if (_galat case final galat?) ...[
            const SizedBox(height: 10),
            Semantics(
              liveRegion: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: WarnaSeluler.latarPeringatan,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  galat,
                  style: HurufSeluler.isi(
                    14,
                    berat: FontWeight.w700,
                    warna: WarnaSeluler.kunyit,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          _kotak(keadaan, chat, pesan, aktif),
          const SizedBox(height: 8),
          Text(
            'Bukan saran investasi',
            textAlign: TextAlign.center,
            style: HurufSeluler.isi(
              12,
              berat: FontWeight.w600,
              warna: WarnaSeluler.teks3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kotak(
    KeadaanChatHp keadaan,
    ChatHp? chat,
    List<PesanChatHp> pesan,
    PesanChatHp? aktif,
  ) {
    final lampiran = _lampiran;
    final mengunggah = keadaan.unggahan != null && !keadaan.unggahan!.gagal;
    final petunjuk = keadaan.offline
        ? 'Menunggu koneksi'
        : lampiran != null
        ? 'Tanya soal gambar ini'
        : (pesan.isEmpty && !mengunggah ? 'Tulis pertanyaan' : 'Tanya lagi');
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            WarnaSeluler.unguTerang,
            WarnaSeluler.unguSedang,
            WarnaSeluler.unguTua,
          ],
          stops: [0, 0.45, 1],
        ),
        boxShadow: [
          BoxShadow(
            color: WarnaSeluler.unguSedang.withValues(alpha: 0.34),
            blurRadius: 26,
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          decoration: BoxDecoration(
            color: WarnaSeluler.permukaan,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (lampiran != null) _kartuLampiran(lampiran),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _Bulat(
                    label: 'Lampirkan gambar',
                    latar: Colors.transparent,
                    aktif:
                        aktif == null && !keadaan.mengirim && !keadaan.offline,
                    onTekan: () => unawaited(_lampirkan()),
                    anak: IkonSeluler(
                      JenisIkon.gambar,
                      tebal: 2.4,
                      warna:
                          aktif == null && !keadaan.mengirim && !keadaan.offline
                          ? WarnaSeluler.teks
                          : WarnaSeluler.teks3,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: TextField(
                      key: kunciKotakChat,
                      controller: _teks,
                      readOnly: keadaan.mengirim,
                      minLines: 1,
                      maxLines: 4,
                      maxLength: batasHurufPertanyaan,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (t) {
                        if (aktif == null) {
                          unawaited(_kirim(t, chat, keadaan.offline));
                        }
                      },
                      style: HurufSeluler.isi(
                        16,
                        berat: FontWeight.w600,
                        warna: WarnaSeluler.teks,
                        tinggi: 1.5,
                      ),
                      decoration: InputDecoration(
                        isDense: true,
                        border: InputBorder.none,
                        counterText: '',
                        hintText: petunjuk,
                        hintMaxLines: 1,
                        hintStyle: HurufSeluler.isi(
                          16,
                          berat: FontWeight.w600,
                          warna: WarnaSeluler.teks2,
                          tinggi: 1.5,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (mengunggah)
                    _Bulat(
                      label: 'Batalkan unggahan',
                      latar: WarnaSeluler.permukaan3,
                      onTekan: () {
                        final u = _chat.batalUnggah();
                        if (u != null) _kembalikan(u);
                      },
                      anak: const _Kotak(),
                    )
                  else if (aktif != null)
                    _Bulat(
                      label: (aktif.jawaban ?? '').isNotEmpty
                          ? 'Hentikan jawaban'
                          : 'Batalkan pertanyaan',
                      latar: WarnaSeluler.permukaan3,
                      onTekan: () => unawaited(
                        (aktif.jawaban ?? '').isNotEmpty
                            ? _coba(() => _chat.hentikan(aktif.id))
                            : _batalkan(aktif),
                      ),
                      anak: const _Kotak(),
                    )
                  else
                    ValueListenableBuilder(
                      valueListenable: _teks,
                      builder: (context, nilai, _) {
                        final bisa =
                            (nilai.text.trim().isNotEmpty ||
                                lampiran != null) &&
                            !keadaan.offline &&
                            !keadaan.mengirim;
                        return _Bulat(
                          label: 'Kirim',
                          latar: bisa
                              ? WarnaSeluler.ungu
                              : WarnaSeluler.permukaan3,
                          aktif: bisa,
                          onTekan: () => unawaited(
                            _kirim(_teks.text, chat, keadaan.offline),
                          ),
                          anak: IkonSeluler(
                            JenisIkon.keAtas,
                            tebal: 2.4,
                            warna: bisa
                                ? WarnaSeluler.dasar
                                : WarnaSeluler.teks2,
                          ),
                        );
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Gambar terpasang: peringatan (CG3) dan sakelar data.
  Widget _kartuLampiran(Uint8List png) {
    final gambar = ClipRRect(
      borderRadius: BorderRadius.circular(BentukSeluler.radiusDalam),
      child: Image.memory(
        png,
        width: 104,
        height: 78,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        semanticLabel: 'Gambar terpasang',
        errorBuilder: (_, _, _) => const SizedBox(width: 104, height: 78),
      ),
    );
    final peringatan = Text(
      peringatanKirimGambar,
      style: HurufSeluler.isi(
        14,
        berat: FontWeight.w600,
        warna: WarnaSeluler.teks,
      ),
    );
    final lepas = TombolBulat(
      ikon: JenisIkon.silang,
      label: 'Lepas gambar',
      latar: Colors.transparent,
      onTekan: () => setState(() => _lampiran = null),
    );
    final sertakan =
        'Sertakan data '
        '${_kode == kodeChatUmum ? 'app' : labelKodeChat(_kode)}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 2, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (teksBesar(context)) ...[
            Row(children: [gambar, const Spacer(), lepas]),
            const SizedBox(height: 8),
            peringatan,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                gambar,
                const SizedBox(width: 12),
                Expanded(child: peringatan),
                lepas,
              ],
            ),
          MergeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    sertakan,
                    style: HurufSeluler.isi(
                      15,
                      berat: FontWeight.w700,
                      warna: WarnaSeluler.teks,
                    ),
                  ),
                ),
                Switch(
                  value: _sertakan,
                  activeTrackColor: WarnaSeluler.ungu,
                  activeThumbColor: WarnaSeluler.dasar,
                  inactiveThumbColor: WarnaSeluler.teks2,
                  inactiveTrackColor: WarnaSeluler.permukaan3,
                  onChanged: (v) => setState(() => _sertakan = v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kotak "henti" di tombol bulat.
class _Kotak extends StatelessWidget {
  const _Kotak();

  @override
  Widget build(BuildContext context) => Container(
    width: 16,
    height: 16,
    decoration: BoxDecoration(
      color: WarnaSeluler.teks,
      borderRadius: BorderRadius.circular(4),
    ),
  );
}

/// CG1: pilih Galeri atau Kamera.
class _LembarSumberGambar extends StatelessWidget {
  const _LembarSumberGambar();

  Widget _petak(
    BuildContext context,
    SumberGambarHp sumber,
    JenisIkon ikon,
    String nama,
  ) => Semantics(
    container: true,
    button: true,
    child: Material(
      color: WarnaSeluler.permukaan2,
      borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).pop(sumber),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IkonSeluler(ikon, tebal: 2.4, warna: WarnaSeluler.unguTerang),
              const SizedBox(height: 22),
              Text(
                nama,
                style: HurufSeluler.isi(
                  16,
                  berat: FontWeight.w800,
                  warna: WarnaSeluler.teks,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final galeri = _petak(
      context,
      SumberGambarHp.galeri,
      JenisIkon.gambar,
      'Galeri',
    );
    final kamera = _petak(
      context,
      SumberGambarHp.kamera,
      JenisIkon.kamera,
      'Kamera',
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Lampirkan gambar',
              style: HurufSeluler.judul(24, warna: WarnaSeluler.teks),
            ),
          ),
          const SizedBox(height: 14),
          if (teksBesar(context)) ...[
            galeri,
            const SizedBox(height: 10),
            kamera,
          ] else
            Row(
              children: [
                Expanded(child: galeri),
                const SizedBox(width: 10),
                Expanded(child: kamera),
              ],
            ),
          const SizedBox(height: 14),
          Text(
            'Satu gambar per pesan, PNG atau JPG. Salinannya di server '
            'dihapus setelah laptop mengambilnya.',
            style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2),
          ),
        ],
      ),
    );
  }
}

/// Tombol bulat di dalam kotak tulis.
class _Bulat extends StatelessWidget {
  const _Bulat({
    required this.label,
    required this.latar,
    required this.onTekan,
    required this.anak,
    this.aktif = true,
  });

  final String label;
  final Color latar;
  final VoidCallback onTekan;
  final Widget anak;
  final bool aktif;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    enabled: aktif,
    label: label,
    excludeSemantics: true,
    onTap: aktif ? onTekan : null,
    child: Material(
      color: latar,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: aktif ? onTekan : null,
        child: SizedBox.square(dimension: 48, child: Center(child: anak)),
      ),
    ),
  );
}
