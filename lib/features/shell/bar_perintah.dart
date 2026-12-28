import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:window_manager/window_manager.dart' show DragToMoveArea;

import '../../core/config/app_config.dart';
import '../../core/format/format_tanggal.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_command_bar.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/data_utama.dart';
import '../../bersama/auth_provider.dart';
import 'bingkai_jendela.dart';
import 'kontrol_zoom.dart';
import 'logo_zystock.dart';
import 'perintah_service.dart';
import 'tombol_jendela.dart';
import 'tombol_kepala.dart';

/// Bar perintah 40 px: nama, kolom perintah, tanggal penutupan (dari
/// `ref_date`, bukan jam komputer), zoom, dan Keluar (DD22).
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
      // Garis pemisah ada di tepi atas baris tab.
      color: ZyColors.bg1,
      // Ruang kosong di bar menggeser jendela; kolom dan tombol di atasnya
      // tetap menerima ketukan sendiri.
      child: _AreaGeserJendela(
        aktif: bingkai,
        child: Row(
          children: [
            if (bingkai) ...[const LogoZyStock(), const SizedBox(width: 8)],
            const SizedBox(
              width: 78,
              child: Text('zyStock', style: ZyText.namaApp),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: ConstrainedBox(
                      key: const ValueKey('kolom-perintah'),
                      constraints: const BoxConstraints(maxWidth: 470),
                      child: ZyCommandBar(
                        controller: _teks,
                        focusNode: widget.fokus,
                        placeholder:
                            'Kode atau perintah, mis. BBCA atau SWING BBCA',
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
            _Penutupan(tanggal: tanggal),
            const SizedBox(width: 14),
            const KontrolZoom(),
            const SizedBox(width: 14),
            if (mode == ModeData.sample)
              const ZyTag(ZyTagVarian.sebagian, label: 'DATA CONTOH · MOCKUP')
            else
              TombolKepala(
                key: const ValueKey('tombol-keluar'),
                teks: 'Keluar',
                onTap: () => ref.read(authProvider.notifier).keluar(),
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

/// "Penutupan Rab 23 Des 2026" (DD24, USULAN): tanggal acuan kesegaran IHSG,
/// "-" bila belum ada.
class _Penutupan extends StatelessWidget {
  const _Penutupan({required this.tanggal});

  final DateTime? tanggal;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Data akhir hari, bukan harga berjalan.',
      child: MergeSemantics(
        child: Row(
          key: const ValueKey('penutupan'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Penutupan',
              style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
            ),
            const SizedBox(width: 3), // satu spasi, seperti di kanvas
            Text(formatTanggalHari(tanggal), style: ZyText.isiTabelAngka),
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
