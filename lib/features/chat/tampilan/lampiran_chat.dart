/// Lampiran gambar dan chip panel di kolom tulis, serta tampilannya di
/// percakapan (CH12, artboard 8c dan 8d).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chat/gambar_chat.dart';
import '../../../core/chat/teks_tampilan_chat.dart';
import '../../../data/chat/providers_chat.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'keadaan_tampilan_chat.dart';
import 'kepala_chat.dart';

/// Gambar tersimpan yang tampil di percakapan.
final gambarChatProvider = FutureProvider.autoDispose
    .family<Uint8List?, String>(
      (ref, nama) => ref.watch(riwayatChatProvider).bacaGambar(nama),
      retry: (_, _) => null,
    );

Widget _gambar(Uint8List byte, double lebar, double tinggi) => Image.memory(
  byte,
  width: lebar,
  height: tinggi,
  fit: BoxFit.cover,
  gaplessPlayback: true,
  semanticLabel: 'Gambar yang ditempel',
  errorBuilder: (context, galat, jejak) => SizedBox(
    width: lebar,
    height: tinggi,
    child: const Center(child: Text('-', style: ZyText.catatan)),
  ),
);

/// Gambar kecil di dalam pertanyaan.
class GambarPesan extends ConsumerWidget {
  /// Membuat gambar berkas [nama].
  const GambarPesan(this.nama, {super.key});

  /// Nama berkas.
  final String nama;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final byte = ref.watch(gambarChatProvider(nama)).asData?.value;
    return Padding(
      key: const Key('gambar-pesan'),
      padding: const EdgeInsets.only(bottom: 7),
      child: byte == null
          ? const Text('Gambar: -', style: ZyText.catatan)
          : ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: _gambar(byte, 150, 85),
            ),
    );
  }
}

/// Tag jawaban dari gambar.
class TagDariGambar extends StatelessWidget {
  /// Membuat tag.
  const TagDariGambar({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      color: ZyColors.chatUnguLatar,
      borderRadius: BorderRadius.circular(2),
    ),
    child: Text(
      'DARI GAMBAR',
      style: ZyText.catatan.copyWith(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: ZyColors.chatUngu,
      ),
    ),
  );
}

/// Ctrl+V di kolom tulis: gambar dulu, bila tidak ada teks seperti biasa.
class TempelGambar extends ConsumerStatefulWidget {
  /// Membungkus kolom tulis saham [kode].
  const TempelGambar({required this.kode, required this.child, super.key});

  /// Saham.
  final String kode;

  /// Kolom tulis.
  final Widget child;

  @override
  ConsumerState<TempelGambar> createState() => _TempelGambarState();
}

class _TempelGambarState extends ConsumerState<TempelGambar> {
  late final _aksi = _AksiTempel(
    () => ref.read(tampilanChatProvider.notifier).tempelGambar(widget.kode),
  );

  @override
  Widget build(BuildContext context) =>
      Actions(actions: {PasteTextIntent: _aksi}, child: widget.child);
}

/// Menimpa tempel teks bawaan (yang dibuat `Action.overridable`).
class _AksiTempel extends Action<PasteTextIntent> {
  _AksiTempel(this.ambil);

  final Future<bool> Function() ambil;

  @override
  void invoke(PasteTextIntent intent) {
    // Dipegang sebelum menunggu: hanya terisi selama invoke.
    final teks = callingAction;
    unawaited(
      ambil().then((adaGambar) {
        if (!adaGambar) teks?.invoke(intent);
      }),
    );
  }
}

/// Tombol lampirkan di kiri kolom tulis.
class TombolLampirkan extends ConsumerWidget {
  /// Membuat tombol.
  const TombolLampirkan({required this.kode, required this.mati, super.key});

  /// Saham.
  final String kode;

  /// Chat dimatikan.
  final bool mati;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TombolIkonChat(
    ikon: Icons.image_outlined,
    label: 'Lampirkan gambar (atau tempel dengan Ctrl+V)',
    ukuran: 30,
    onTap: mati
        ? null
        : () => unawaited(
            ref.read(tampilanChatProvider.notifier).pilihGambar(kode),
          ),
  );
}

/// Lampiran, sebab penolakan, dan chip panel di atas kolom tulis.
class LampiranChat extends ConsumerWidget {
  /// Membuat bagian lampiran saham [kode].
  const LampiranChat({required this.kode, super.key});

  /// Saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tampilan = ref.watch(tampilanChatProvider);
    final notifier = ref.read(tampilanChatProvider.notifier);
    final gambar = tampilan.gambar[kode];
    final galat = tampilan.galatGambar[kode];
    final panel = tampilan.panel[kode];
    if (gambar == null && galat == null && panel == null) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 6,
      children: [
        if (galat != null)
          Text(galat, style: ZyText.catatan.copyWith(color: ZyColors.warn)),
        if (gambar != null)
          Container(
            key: const Key('chip-gambar'),
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: ZyColors.chatBadan,
              border: Border.all(color: ZyColors.chatKolomGaris),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: _gambar(gambar.png, 88, 50),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 5,
                    children: [
                      Text(
                        peringatanKirimGambar,
                        style: ZyText.catatan.copyWith(
                          color: ZyColors.chatTeksRedup,
                        ),
                      ),
                      _Centang(
                        label: kode == kodeChatUmum
                            ? 'Sertakan data zyStock'
                            : 'Sertakan data ${labelKodeChat(kode)}',
                        dicentang: gambar.sertakanData,
                        onTap: () => notifier.alihSertakanData(kode),
                      ),
                    ],
                  ),
                ),
                TombolIkonChat(
                  ikon: Icons.close,
                  label: 'Lepas gambar',
                  ukuran: 22,
                  onTap: () => notifier.lepasGambar(kode),
                ),
              ],
            ),
          ),
        if (panel != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.only(left: 8, right: 2),
              decoration: BoxDecoration(
                color: ZyColors.chatUnguLatar,
                borderRadius: BorderRadius.circular(3),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  Text(
                    'Panel ${panel.nama}',
                    style: ZyText.catatan.copyWith(color: ZyColors.chatUngu),
                  ),
                  TombolIkonChat(
                    ikon: Icons.close,
                    label: 'Lepas panel',
                    ukuran: 22,
                    onTap: () => notifier.lepasPanel(kode),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Kotak centang dengan tanda teks, bukan warna saja.
class _Centang extends StatelessWidget {
  const _Centang({
    required this.label,
    required this.dicentang,
    required this.onTap,
  });

  final String label;
  final bool dicentang;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ZyFocusable(
    onTap: onTap,
    semanticLabel: '$label, ${dicentang ? 'dicentang' : 'tidak dicentang'}',
    builder: (context, hover, fokus) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(
          dicentang ? Icons.check_box : Icons.check_box_outline_blank,
          size: 14,
          color: ZyColors.chatUngu,
        ),
        Flexible(child: Text(label, style: ZyText.catatan)),
      ],
    ),
  );
}
