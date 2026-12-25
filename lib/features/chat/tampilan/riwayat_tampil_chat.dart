/// Riwayat chat satu saham: daftar, ukuran, buka, dan hapus.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chat/model_chat.dart';
import '../../../core/chat/teks_tampilan_chat.dart';
import '../../../data/chat/riwayat_chat.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../chat_notifier.dart';
import 'kepala_chat.dart';
import 'keadaan_tampilan_chat.dart';
import 'konfirmasi_hapus_chat.dart';

final TextStyle _kecil = ZyText.catatan.copyWith(
  fontSize: 11,
  height: 1.5,
  color: ZyColors.chatTeksRedup,
);

/// Yang menunggu konfirmasi: satu chat, atau semua ([chat] null).
class _Sasaran {
  const _Sasaran(this.chat);

  final Chat? chat;
}

/// Daftar riwayat saham [kode].
class RiwayatTampilChat extends ConsumerStatefulWidget {
  /// Membuat daftar riwayat.
  const RiwayatTampilChat({required this.kode, super.key});

  final String kode;

  @override
  ConsumerState<RiwayatTampilChat> createState() => _RiwayatTampilChatState();
}

class _RiwayatTampilChatState extends ConsumerState<RiwayatTampilChat> {
  _Sasaran? _sasaran;
  String? _galat;

  @override
  void didUpdateWidget(RiwayatTampilChat lama) {
    super.didUpdateWidget(lama);
    // Konfirmasi milik saham lain tidak boleh ikut pindah.
    if (lama.kode != widget.kode) {
      _sasaran = null;
      _galat = null;
    }
  }

  // CH14: hanya dipanggil dari tombol "Hapus" di konfirmasi.
  Future<void> _hapus(_Sasaran s) async {
    setState(() {
      _sasaran = null;
      _galat = null;
    });
    final alur = ref.read(chatProvider.notifier);
    String? galat;
    try {
      final HasilHapus hasil = s.chat == null
          ? await alur.hapusSemua(widget.kode)
          : await alur.hapus(s.chat!.id);
      if (!hasil.bersih) {
        galat =
            'Sebagian belum terhapus: ${hasil.tersisa.join(', ')}. Coba hapus '
            'lagi.';
      }
    } on Object {
      galat = 'Gagal menghapus. Coba lagi.';
    }
    if (mounted) setState(() => _galat = galat);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.kode == kodeChatUmum
        ? null
        : labelKodeChat(widget.kode);
    final tentang = label == null ? 'umum' : 'tentang $label';
    final daftar = ref.watch(daftarChatProvider(widget.kode));
    final chat = daftar.asData?.value ?? const <Chat>[];
    final ukuran = ref.watch(ukuranChatProvider(widget.kode)).asData?.value;
    final sasaran = _sasaran;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: 36,
          padding: const EdgeInsets.only(left: 12, right: 8),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: ZyColors.chatGaris)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  daftar.hasValue ? infoRiwayat(chat.length, ukuran) : '-',
                  style: _kecil,
                ),
              ),
              if (chat.isNotEmpty)
                ZyFocusable(
                  onTap: () => setState(() => _sasaran = const _Sasaran(null)),
                  builder: (context, hover, fokus) => Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      border: Border.all(color: ZyColors.chatHapusGaris),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Center(
                      widthFactor: 1,
                      child: Text(
                        'Hapus semua',
                        style: _kecil.copyWith(color: ZyColors.tagNegFg),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (sasaran != null)
          KonfirmasiHapusChat(
            judul: sasaran.chat == null
                ? 'Hapus semua chat ${label ?? 'umum'}?'
                : 'Hapus "${judulRiwayat(sasaran.chat!)}"?',
            onHapus: () => _hapus(sasaran),
            onBatal: () => setState(() => _sasaran = null),
          ),
        if (_galat != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Text(_galat!, style: _kecil.copyWith(color: ZyColors.warn)),
          ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              if (daftar.hasError)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('Riwayat gagal dibaca.', style: _kecil),
                )
              else if (daftar.hasValue && chat.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 16, 12, 4),
                  child: Text(
                    'Belum ada chat $tentang.',
                    style: ZyText.isiTabel,
                  ),
                ),
              for (final c in chat)
                _BarisRiwayat(
                  chat: c,
                  onBuka: () {
                    ref.read(chatProvider.notifier).buka(c);
                    ref.read(tampilanChatProvider.notifier).lihatPercakapan();
                  },
                  onHapus: () => setState(() => _sasaran = _Sasaran(c)),
                ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  'Hanya chat $tentang. Riwayatnya disimpan di laptop '
                  'ini.',
                  style: _kecil.copyWith(color: ZyColors.chatTeksPudar),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BarisRiwayat extends StatelessWidget {
  const _BarisRiwayat({
    required this.chat,
    required this.onBuka,
    required this.onHapus,
  });

  final Chat chat;
  final VoidCallback onBuka;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.only(right: 8),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: ZyColors.chatGaris)),
    ),
    child: Row(
      children: [
        Expanded(
          child: ZyFocusable(
            onTap: onBuka,
            radius: 0,
            builder: (context, hover, fokus) => Container(
              color: hover ? ZyColors.chatSorotBaris : Colors.transparent,
              padding: const EdgeInsets.fromLTRB(12, 10, 0, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 3,
                children: [
                  Text(
                    judulRiwayat(chat),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.isiTabel,
                  ),
                  Text(
                    rincianRiwayat(chat),
                    style: ZyText.catatan.copyWith(
                      fontFamily: ZyText.mono,
                      color: ZyColors.chatTeksPudar,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        TombolIkonChat(
          ikon: Icons.delete_outline,
          label: 'Hapus chat ini',
          onTap: onHapus,
        ),
      ],
    ),
  );
}
