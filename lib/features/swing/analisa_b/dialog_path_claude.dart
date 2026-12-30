/// Dialog kecil pengisian lokasi `claude.exe` (B5, cangkang).
///
/// USULAN (laporan B0 bagian 5 nomor 7): desktop belum punya layar Pengaturan,
/// jadi path diisi lewat dialog ini dan disimpan di komputer ini. Tanpa paket
/// pemilih berkas (tanpa paket baru), jadi path diketik atau ditempel.
/// Dialog ini juga memuat saklar "Terima permintaan dari HP" (antrean ke
/// laptop, PUTUSAN Ikhsan 18 Des 2026; sejak 25 Des juga chat dari HP), mati
/// bawaannya.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/analisa_b/deteksi_claude.dart';
import '../../../data/analisa_b/pengaturan_claude.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_text_field.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';

/// Membuka dialog lokasi `claude.exe`. [context] harus berada di bawah
/// Navigator aplikasi.
Future<void> bukaDialogPathClaude(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const DialogPathClaude(),
);

/// Isi dialog lokasi `claude.exe`.
class DialogPathClaude extends ConsumerStatefulWidget {
  /// Membuat dialog.
  const DialogPathClaude({super.key});

  @override
  ConsumerState<DialogPathClaude> createState() => _DialogPathClaudeState();
}

class _DialogPathClaudeState extends ConsumerState<DialogPathClaude> {
  late final TextEditingController _isian;
  String? _galat;

  @override
  void initState() {
    super.initState();
    _isian = TextEditingController(
      text: ref.read(pengaturanClaudeProvider) ?? '',
    );
  }

  @override
  void dispose() {
    _isian.dispose();
    super.dispose();
  }

  void _simpan() {
    final hasil = periksaPathClaude(
      _isian.text,
      ref.read(adaBerkasClaudeProvider),
    );
    final galat = switch (hasil) {
      HasilPeriksaPathClaude.bukanExe =>
        'Harus berkas .exe (claude.exe), bukan .cmd atau .bat.',
      HasilPeriksaPathClaude.bukanClaudeExe =>
        'Nama berkasnya harus claude.exe.',
      HasilPeriksaPathClaude.tidakAda => 'Berkas tidak ditemukan.',
      HasilPeriksaPathClaude.kosong || HasilPeriksaPathClaude.ada => null,
    };
    if (galat != null) {
      setState(() => _galat = galat);
      return;
    }
    ref.read(pengaturanClaudeProvider.notifier).atur(_isian.text);
    ref.invalidate(infoClaudeProvider);
    Navigator.of(context).pop();
  }

  void _hapus() {
    ref.read(pengaturanClaudeProvider.notifier).hapus();
    _isian.clear();
    setState(() => _galat = null);
  }

  @override
  Widget build(BuildContext context) {
    final diatur = ref.watch(pengaturanClaudeProvider);
    final info = ref.watch(infoClaudeProvider);
    final dipakai = info.isLoading
        ? 'memeriksa…'
        : switch (info.value) {
            InfoClaude(:final path?, :final versi?) => '$path (v$versi)',
            InfoClaude(:final path?) => '$path (versi tidak terbaca)',
            _ => '-',
          };
    return Dialog(
      backgroundColor: ZyColors.bg1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: const BorderSide(color: ZyColors.lineControl),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Lokasi Claude Code', style: ZyText.judulIsi),
              const SizedBox(height: 8),
              const Text(
                'Kosongkan supaya aplikasi mencari claude.exe sendiri.',
                style: ZyText.catatan,
              ),
              const SizedBox(height: 4),
              Text('Dipakai sekarang: $dipakai', style: ZyText.catatan),
              const SizedBox(height: 12),
              ZyTextField(
                label: 'Lokasi claude.exe',
                controller: _isian,
                autofocus: true,
                hint: r'C:\Users\nama\.local\bin\claude.exe',
                onChanged: (_) {
                  if (_galat != null) setState(() => _galat = null);
                },
                onSubmitted: (_) => _simpan(),
              ),
              if (_galat != null) ...[
                const SizedBox(height: 6),
                Text(
                  '✗ $_galat',
                  style: ZyText.catatan.copyWith(color: ZyColors.tagNegFg),
                ),
              ],
              const SizedBox(height: 12),
              CheckboxListTile(
                key: const ValueKey('saklar-terima-hp'),
                value: ref.watch(terimaDariHpProvider),
                onChanged: (v) => ref
                    .read(terimaDariHpProvider.notifier)
                    .atur(terima: v ?? false),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
                title: const Text(
                  'Terima permintaan dari HP',
                  style: ZyText.isiTabelRapat,
                ),
                subtitle: const Text(
                  'Menyala: selagi app ini terbuka dan Anda masuk, permintaan '
                  'analisa versi B, naik tinggi, dan chat dari HP dikerjakan '
                  'di laptop ini dan memakai langganan Claude Code Anda. Mati '
                  '(bawaan): permintaan HP dibiarkan antre. Berlaku langsung '
                  'tanpa Simpan; yang sedang berjalan diselesaikan dulu.',
                  style: ZyText.catatan,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  ZyButton(
                    label: 'Hapus',
                    onPressed: diatur == null ? null : _hapus,
                  ),
                  const SizedBox(width: 8),
                  ZyButton(
                    label: 'Periksa ulang',
                    onPressed: () => ref.invalidate(infoClaudeProvider),
                  ),
                  const Spacer(),
                  ZyButton(
                    label: 'Batal',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 8),
                  ZyButton(
                    label: 'Simpan',
                    varian: ZyButtonVarian.utama,
                    onPressed: _simpan,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
