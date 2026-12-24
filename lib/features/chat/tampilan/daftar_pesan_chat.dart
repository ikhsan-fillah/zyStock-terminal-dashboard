/// Daftar pesan: kosong dengan saran, pertanyaan, jawaban, pemisah, dan gagal.
///
/// Jawaban Claude hanya ditampilkan sebagai teks (CH11): tidak ada tautan yang
/// bisa diklik dan tidak ada tindakan yang dijalankan dari isinya.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../utama/data_utama.dart';

import '../../../data/models/watchlist_item.dart';

import '../../../core/idx/kode_saham.dart';

import '../../../bersama/saham_terpilih.dart';

import '../../../core/chat/format_jawaban.dart';
import '../../../core/chat/model_chat.dart';
import '../../../core/chat/panel_chat.dart';
import '../../../core/chat/teks_tampilan_chat.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/swing/analisa_b/penyebab_gagal.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../swing/analisa_b/dialog_path_claude.dart';
import '../chat_notifier.dart';
import 'kepala_chat.dart';
import 'keadaan_tampilan_chat.dart';
import 'lampiran_chat.dart';

final TextStyle _isi = ZyText.isiTabel.copyWith(height: 1.55);
final TextStyle _kecil = ZyText.catatan.copyWith(
  fontSize: 11,
  height: 1.5,
  color: ZyColors.chatTeksRedup,
);

/// Jarak dari bawah yang masih dianggap "di bagian bawah".
const double _toleransiBawah = 24;

/// Percakapan saham [kode].
class DaftarPesanChat extends ConsumerStatefulWidget {
  /// Membuat daftar. [claudeMati] bila `claude.exe` tidak ada.
  const DaftarPesanChat({
    required this.kode,
    required this.claudeMati,
    super.key,
  });

  final String kode;
  final bool claudeMati;

  @override
  ConsumerState<DaftarPesanChat> createState() => _DaftarPesanChatState();
}

class _DaftarPesanChatState extends ConsumerState<DaftarPesanChat> {
  final _gulir = ScrollController();
  bool _diBawah = true;
  String? _chat;
  int _jumlah = 0;

  @override
  void initState() {
    super.initState();
    _gulir.addListener(() {
      final p = _gulir.position;
      _diBawah = p.pixels >= p.maxScrollExtent - _toleransiBawah;
    });
  }

  @override
  void dispose() {
    _gulir.dispose();
    super.dispose();
  }

  /// Mengikuti teks baru hanya bila pengguna sedang di bagian bawah.
  void _ikuti(Chat? chat) {
    final jumlah = chat?.pesan.length ?? 0;
    // Chat lain atau pertanyaan baru: selalu ke bawah.
    if (chat?.id != _chat ||
        (jumlah > _jumlah &&
            chat!.pesan.last.jenis == JenisPesanChat.pengguna)) {
      _diBawah = true;
    }
    _chat = chat?.id;
    _jumlah = jumlah;
    if (!_diBawah) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_gulir.hasClients) return;
      _gulir.jumpTo(_gulir.position.maxScrollExtent);
    });
  }

  /// Pertanyaan yang dijawab pesan ke-[i] membawa gambar.
  static bool _dariGambar(List<PesanChat> pesan, int i) {
    for (var j = i - 1; j >= 0; j--) {
      if (pesan[j].jenis == JenisPesanChat.pengguna) {
        return pesan[j].gambar != null;
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final keadaan = ref.watch(chatProvider);
    final chat = keadaan.chatUntuk(widget.kode);
    final pesan = chat?.pesan ?? const <PesanChat>[];
    final besar = ref.watch(letakChatProvider.select((l) => l.besar));

    final terakhir = pesan.lastOrNull;
    final menunggu =
        chat != null &&
        chat.id == keadaan.idMenjawab &&
        terakhir?.jenis == JenisPesanChat.pengguna;
    final mati =
        widget.claudeMati &&
        !(terakhir?.jenis == JenisPesanChat.gagal &&
            terakhir?.penyebab == PenyebabGagal.tidakada);

    final baris = <Widget>[
      for (var i = 0; i < pesan.length; i++)
        switch (pesan[i].jenis) {
          JenisPesanChat.pengguna => _Pertanyaan(
            pesan[i],
            lebar: besar ? 460 : 300,
          ),
          JenisPesanChat.claude => _Jawaban(
            pesan[i],
            kode: widget.kode,
            dariGambar: _dariGambar(pesan, i),
          ),
          JenisPesanChat.pemisah => _Pemisah(pesan[i]),
          JenisPesanChat.gagal => _KotakGagal(
            judul: pesan[i].penyebab?.judul ?? 'Gagal',
            teks: pesan[i].teks,
            pengaturan: pesan[i].penyebab == PenyebabGagal.tidakada,
            onKirimUlang: i == pesan.length - 1 && keadaan.kodeMenjawab == null
                ? () => unawaited(
                    ref.read(chatProvider.notifier).kirimUlang(widget.kode),
                  )
                : null,
          ),
        },
      if (menunggu) _Menunggu(_teksMenunggu(widget.kode)),
      if (mati)
        _KotakGagal(
          judul: PenyebabGagal.tidakada.judul,
          teks:
              'claude.exe tidak ada di laptop ini. Pasang Claude Code atau '
              'isi lokasinya di pengaturan. Bagian lain app tetap berjalan.',
          pengaturan: true,
        ),
      if (keadaan.galatSimpan)
        Text(
          'Riwayat chat tidak bisa disimpan di laptop.',
          style: _kecil.copyWith(color: ZyColors.warn),
        ),
    ];

    return LayoutBuilder(
      builder: (context, batas) {
        // Di sini supaya juga jalan saat tinggi areanya berubah (baris data
        // dibuka, kotak diperbesar).
        _ikuti(chat);
        return SingleChildScrollView(
          key: const Key('gulir-pesan-chat'),
          controller: _gulir,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          child: baris.isEmpty
              ? ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: batas.maxHeight > 28 ? batas.maxHeight - 28 : 0,
                  ),
                  child: _ChatKosong(kode: widget.kode),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: baris,
                ),
        );
      },
    );
  }
}

class _ChatKosong extends ConsumerWidget {
  const _ChatKosong({required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final umum = kode == kodeChatUmum;
    final label = labelKodeChat(kode);
    final sibuk = ref.watch(chatProvider.select((k) => k.kodeMenjawab != null));
    final PanelChat? panel = ref.watch(
      tampilanChatProvider.select((t) => t.panel[kode]),
    );
    void kirim(String saran) {
      final gambar = ref.read(tampilanChatProvider).gambar[kode];
      ref.read(tampilanChatProvider.notifier).terpakai(kode);
      unawaited(
        ref
            .read(chatProvider.notifier)
            .kirim(kode, saran, gambar: gambar, panel: panel),
      );
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Mau tanya apa soal '
          '${umum ? 'saham' : (panel == null ? label : 'panel ini')}?',
          style: ZyText.judulIsi.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          umum
              ? 'Chat ini tidak terikat ke saham mana pun. Sebut kodenya, '
                    'atau pilih di bawah. Pertanyaanmu dan data yang cocok '
                    'dengannya dikirim ke Claude memakai langgananmu. Claude '
                    'hanya bisa menjawab, tidak bisa mengubah apa pun.'
              : 'Pertanyaanmu dan data $label di atas dikirim ke Claude '
                    'memakai langgananmu. Sebut kode saham lain, atau tanya '
                    'soal watchlist dan fundamental, datanya ikut dikirim. '
                    'Claude hanya bisa menjawab, tidak bisa mengubah apa pun.',
          style: _kecil,
        ),
        if (umum) const _PilihSaham(),
        const SizedBox(height: 6),
        for (final saran in panel?.saran(kode) ?? saranChat(kode))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: ZyFocusable(
              onTap: sibuk ? null : () => kirim(saran),
              builder: (context, hover, fokus) => Container(
                constraints: const BoxConstraints(minHeight: 34),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: hover
                      ? ZyColors.chatSorotBaris
                      : ZyColors.chatSaranLatar,
                  border: Border.all(color: ZyColors.chatSaranGaris),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(saran, style: ZyText.isiTabel),
              ),
            ),
          ),
      ],
    );
  }
}

String _teksMenunggu(String kode) => kode == kodeChatUmum
    ? 'Menyiapkan jawaban…'
    : 'Membaca data ${labelKodeChat(kode)}…';

/// USULAN: paling banyak pilihan saham di chat umum.
const int _maksPilihan = 8;

/// CH8: pilihan saham di chat umum: IHSG, saham di layar, lalu watchlist.
class _PilihSaham extends ConsumerWidget {
  const _PilihSaham();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpilih = ref.watch(sahamTerpilihProvider);
    final watchlist = ref.watch(watchlistProvider).value;
    final pilihan = <String>{
      kodeIhsgYahoo,
      terpilih,
      for (final w in watchlist ?? const <WatchlistItem>[])
        if (w.aktif) w.ticker,
    }.take(_maksPilihan);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final kode in pilihan)
            ZyFocusable(
              key: Key('pilih-$kode'),
              semanticLabel: 'Bahas ${labelKodeChat(kode)}',
              onTap: () => ref.read(tampilanChatProvider.notifier).bahas(kode),
              builder: (context, hover, fokus) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: hover
                      ? ZyColors.chatSorotBaris
                      : ZyColors.chatSaranLatar,
                  border: Border.all(color: ZyColors.chatSaranGaris),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  labelKodeChat(kode),
                  style: ZyText.isiTabelAngka.copyWith(color: ZyColors.accent),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Pertanyaan extends ConsumerWidget {
  const _Pertanyaan(this.pesan, {required this.lebar});

  final PesanChat pesan;
  final double lebar;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Align(
    alignment: Alignment.centerRight,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: lebar),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: ZyColors.chatPenggunaLatar,
          border: Border.all(color: ZyColors.chatPenggunaGaris),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(6),
            topRight: Radius.circular(6),
            bottomLeft: Radius.circular(6),
            bottomRight: Radius.circular(2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (pesan.gambar case final nama?) GambarPesan(nama),
            if (pesan.panel case final panel?)
              Text(
                'Panel $panel',
                style: _kecil.copyWith(
                  fontSize: 10.5,
                  color: ZyColors.chatUngu,
                ),
              ),
            Text(pesan.teks, style: _isi),
            if (pesan.dataIkut case final nama? when nama.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Data ikut: ${nama.join(', ')}',
                  style: _kecil.copyWith(fontSize: 10.5),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _Pemisah extends StatelessWidget {
  const _Pemisah(this.pesan);

  final PesanChat pesan;

  @override
  Widget build(BuildContext context) {
    const garis = Expanded(
      child: Divider(height: 1, color: ZyColors.chatPemisahGaris),
    );
    return Row(
      spacing: 10,
      children: [
        garis,
        // CH8a: teks pesan pemisah adalah tanggal acuan baru.
        Text(
          'Data diperbarui · penutupan '
          '${formatTanggal(tanggalDariIso(pesan.teks))}',
          style: _kecil.copyWith(color: ZyColors.accent),
        ),
        garis,
      ],
    );
  }
}

class _Menunggu extends StatelessWidget {
  const _Menunggu(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) =>
      Text('◐  $teks', style: _kecil.copyWith(color: ZyColors.chatUngu));
}

class _Jawaban extends StatelessWidget {
  const _Jawaban(this.pesan, {required this.kode, required this.dariGambar});

  final PesanChat pesan;
  final String kode;

  /// CH12: diberi tag dan tidak dicek dengan data app.
  final bool dariGambar;

  /// CH9: angka yang perlu dicek diberi "?" berwarna warn (bukan ▲).
  List<InlineSpan> _spans(List<PotonganJawaban> potongan) => [
    for (final p in potongan)
      for (final c in tandaiAngka(p.teks, pesan.perluDicek ?? const []))
        TextSpan(
          text: c.ditandai ? '${c.teks} ?' : c.teks,
          style: TextStyle(
            fontWeight: p.tebal ? FontWeight.w600 : null,
            color: c.ditandai ? ZyColors.warn : null,
            decoration: c.ditandai ? TextDecoration.underline : null,
            decorationStyle: c.ditandai ? TextDecorationStyle.dashed : null,
            decorationColor: c.ditandai ? ZyColors.warn : null,
          ),
        ),
  ];

  Widget _blok(BlokJawaban blok) => switch (blok) {
    BlokParagraf(:final isi) => Text.rich(
      TextSpan(children: _spans(isi)),
      style: _isi,
    ),
    BlokDaftar(:final butir) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final b in butir)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 10,
                child: Text(
                  '·',
                  style: _isi.copyWith(color: ZyColors.chatTeksPudar),
                ),
              ),
              Expanded(
                child: Text.rich(TextSpan(children: _spans(b)), style: _isi),
              ),
            ],
          ),
      ],
    ),
  };

  @override
  Widget build(BuildContext context) {
    final berjalan = pesan.status == StatusPesanChat.berjalan;
    final perluDicek = pesan.perluDicek ?? const <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 7,
      children: [
        if (dariGambar)
          const Align(alignment: Alignment.centerLeft, child: TagDariGambar()),
        for (final blok in uraiJawaban(pesan.teks, masihBerjalan: berjalan))
          _blok(blok),
        if (berjalan)
          _Menunggu(
            pesan.teks.isEmpty ? _teksMenunggu(kode) : 'Menulis jawaban…',
          ),
        if (pesan.status == StatusPesanChat.dihentikan)
          Text(
            'Dihentikan. Jawaban di atas belum lengkap.',
            style: _kecil.copyWith(color: ZyColors.warn),
          ),
        if (!berjalan && perluDicek.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: ZyColors.chatCekLatar,
              border: Border.all(color: ZyColors.chatCekGaris),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              peringatanAngka(perluDicek),
              style: _kecil.copyWith(color: ZyColors.warn),
            ),
          ),
        if (dariGambar && !berjalan)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: ZyColors.chatCekLatar,
              border: Border.all(color: ZyColors.chatCekGaris),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              'Angka dari gambar bisa meleset. Cek chart aslinya.',
              style: _kecil.copyWith(color: ZyColors.warn),
            ),
          ),
        if (!berjalan)
          Row(
            children: [
              Expanded(
                child: Text(
                  metaJawaban(
                    pesan.tanggalAcuan,
                    pesan.perluDicek,
                    dariGambar: dariGambar,
                  ),
                  style: _kecil.copyWith(
                    fontSize: 10.5,
                    color: ZyColors.chatTeksPudar,
                  ),
                ),
              ),
              if (pesan.teks.isNotEmpty)
                TombolIkonChat(
                  ikon: Icons.copy_outlined,
                  label: 'Salin jawaban',
                  ukuran: 24,
                  onTap: () => unawaited(
                    Clipboard.setData(ClipboardData(text: pesan.teks)),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _KotakGagal extends StatelessWidget {
  const _KotakGagal({
    required this.judul,
    required this.teks,
    required this.pengaturan,
    this.onKirimUlang,
  });

  final String judul;
  final String teks;

  /// Tawarkan dialog lokasi claude.exe.
  final bool pengaturan;
  final VoidCallback? onKirimUlang;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: ZyColors.batalBg,
      border: Border.all(color: ZyColors.batalGaris),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        ZyTag(ZyTagVarian.basi, label: judul.toUpperCase()),
        Text(teks, style: _isi.copyWith(color: ZyColors.batalTeks)),
        if (pengaturan || onKirimUlang != null)
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (pengaturan)
                ZyButton(
                  label: 'Buka pengaturan',
                  onPressed: () => unawaited(bukaDialogPathClaude(context)),
                ),
              if (onKirimUlang != null)
                ZyButton(label: 'Kirim ulang', onPressed: onKirimUlang),
            ],
          ),
      ],
    ),
  );
}
