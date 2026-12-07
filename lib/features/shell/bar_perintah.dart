import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/format/format_tanggal.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_command_bar.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/data_utama.dart';
import '../../bersama/auth_provider.dart';
import 'perintah_service.dart';

/// Bar perintah 40 px: nama, kolom perintah, tag data akhir hari, tanggal
/// penutupan (dari `ref_date`, bukan jam komputer), dan Keluar.
///
/// Tata bahasa perintah USULAN (belum diputuskan); lihat `uraiPerintah`.
class BarPerintah extends ConsumerStatefulWidget {
  /// Membuat bar perintah. [fokus] memungkinkan shell memfokuskan kolom
  /// dengan tombol "/".
  const BarPerintah({required this.fokus, super.key});

  /// Simpul fokus kolom perintah.
  final FocusNode fokus;

  /// Tinggi bar.
  static const double tinggi = 40;

  @override
  ConsumerState<BarPerintah> createState() => _BarPerintahState();
}

class _BarPerintahState extends ConsumerState<BarPerintah> {
  final _teks = TextEditingController();
  String? _galat;
  bool _sibuk = false;

  @override
  void dispose() {
    _teks.dispose();
    super.dispose();
  }

  Future<void> _kirim(String masukan) async {
    if (_sibuk) return;
    setState(() => _sibuk = true);
    final hasil = await ref.read(perintahServiceProvider).jalankan(masukan);
    if (!mounted) return;
    switch (hasil) {
      case PerintahBerhasil(:final rute):
        setState(() {
          _galat = null;
          _sibuk = false;
        });
        if (rute != null) {
          _teks.clear();
          context.go(rute);
        }
      case PerintahGagal(:final pesan):
        setState(() {
          _galat = pesan;
          _sibuk = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(appConfigProvider).mode;
    final tanggal = ref.watch(tanggalAcuanProvider);
    return Container(
      height: BarPerintah.tinggi,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: ZyColors.bg1,
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          const Text('zyStock', style: ZyText.judulIsi),
          const SizedBox(width: 6),
          Text('IDX', style: ZyText.isiTabel.copyWith(color: ZyColors.dim)),
          const SizedBox(width: 16),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: ZyCommandBar(
                      controller: _teks,
                      focusNode: widget.fokus,
                      placeholder:
                          'Ketik kode atau perintah — mis. BBCA, DETAIL BBCA, SWING BBCA',
                      onSubmitted: _kirim,
                      onChanged: (_) {
                        if (_galat != null) setState(() => _galat = null);
                      },
                    ),
                  ),
                ),
                if (_galat != null) ...[
                  const SizedBox(width: 8),
                  Flexible(child: _PesanGalat(pesan: _galat!)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          const ZyTag(ZyTagVarian.info, label: 'DATA AKHIR HARI'),
          const SizedBox(width: 8),
          Text(
            formatPenutupan(tanggal),
            style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
          ),
          const SizedBox(width: 12),
          if (mode == ModeData.sample)
            const ZyTag(ZyTagVarian.sebagian, label: 'DATA CONTOH · MOCKUP')
          else
            ZyButton(
              label: 'Keluar',
              kecil: true,
              onPressed: () => ref.read(authProvider.notifier).keluar(),
            ),
        ],
      ),
    );
  }
}

/// Pesan galat perintah dengan kata "GALAT" (bukan hanya warna).
class _PesanGalat extends StatelessWidget {
  const _PesanGalat({required this.pesan});

  final String pesan;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'Galat. $pesan',
      excludeSemantics: true,
      child: Text(
        'GALAT  $pesan',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: ZyText.isiTabelRapat.copyWith(color: ZyColors.tagNegFg),
      ),
    );
  }
}
