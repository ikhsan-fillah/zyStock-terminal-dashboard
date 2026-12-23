import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:window_manager/window_manager.dart' show DragToMoveArea;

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
import 'bingkai_jendela.dart';
import 'logo_zystock.dart';
import 'perintah_service.dart';
import 'tombol_jendela.dart';

/// Bar perintah 40 px: nama, kolom perintah, tag data akhir hari, tanggal
/// penutupan (dari `ref_date`, bukan jam komputer), dan Keluar.
///
/// Di app desktop dengan bingkai jendela sendiri (opsi B, PUTUSAN Ikhsan
/// 21 Des 2026) bar ini juga menjadi bilah judul: logo di kiri, ruang kosong
/// di dalamnya menggeser jendela, tombol jendela di kanan.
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
  BingkaiJendelaScope? _bingkai;

  @override
  void initState() {
    super.initState();
    _bingkai = BingkaiJendelaScope.maybeOf(context);
    final bingkai = _bingkai;
    if (bingkai != null) {
      // Bar tipis cadangan disembunyikan setelah frame ini.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        bingkai.barShellAda.value = true;
      });
    }
  }

  @override
  void dispose() {
    final bingkai = _bingkai;
    if (bingkai != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        bingkai.barShellAda.value = false;
      });
    }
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
    final bingkai = _bingkai != null;
    return Container(
      height: BarPerintah.tinggi,
      padding: EdgeInsets.only(left: 12, right: bingkai ? 0 : 12),
      decoration: const BoxDecoration(
        color: ZyColors.bg1,
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      // Ruang kosong di bar menggeser jendela; kolom dan tombol di atasnya
      // tetap menerima ketukan sendiri.
      child: _AreaGeserJendela(
        aktif: bingkai,
        child: Row(
        children: [
          if (bingkai) ...[const LogoZyStock(), const SizedBox(width: 8)],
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
          if (bingkai) ...[
            const SizedBox(width: 12),
            const SizedBox(
              height: 18,
              child: VerticalDivider(
                width: 1,
                thickness: 1,
                color: ZyColors.line,
              ),
            ),
            const TombolJendelaZy(),
          ],
        ],
      ),
      ),
    );
  }
}

/// Bila [aktif], membentangkan area geser jendela di belakang [child]. Bagian
/// bar yang kosong (tanpa widget) meneruskan sentuhan ke area ini.
class _AreaGeserJendela extends StatelessWidget {
  const _AreaGeserJendela({required this.aktif, required this.child});

  final bool aktif;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!aktif) return child;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Tanpa const: kompilator menolak DragToMoveArea di konteks const,
        // walau penganalisis menganjurkannya.
        // ignore: prefer_const_constructors
        Positioned.fill(
          // ignore: prefer_const_constructors
          child: DragToMoveArea(child: SizedBox.expand()),
        ),
        child,
      ],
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
