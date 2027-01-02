import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/tema/zy_colors.dart';
import '../arti_label/data_arti_label.dart';
import '../arti_label/panel_arti_label.dart';
import '../chat/tampilan/lapisan_chat.dart';
import '../bar_saham/bar_saham.dart';
import 'bar_perintah.dart';
import 'bar_status.dart';
import '../../bersama/pembaru_live.dart';
import 'tab_halaman.dart';

/// Lebar minimum tata letak (piksel logis). Di bawahnya area digulir
/// horizontal (tidak overflow).
///
/// Jendela Windows berukuran minimum 1280 px (K9, 22 Nov 2026; sebelumnya
/// 1100) adalah ukuran LUAR; area
/// kliennya sekitar 1264 px karena bingkai. Batas 1080 dipertahankan sebagai
/// pengaman (jendela lebih sempit dari minimum, mis. layar kecil): tata letak
/// tetap muat tanpa gulir pada ukuran minimum baru.
const double lebarMinimumShell = 1080;

class _FokusPerintahIntent extends Intent {
  const _FokusPerintahIntent();
}

/// Memfokuskan bar perintah, kecuali fokus sedang berada di kolom teks (supaya
/// mengetik "/" tetap bisa).
class _FokusPerintahAction extends Action<_FokusPerintahIntent> {
  _FokusPerintahAction(this.fokus);

  final FocusNode fokus;

  @override
  bool isEnabled(_FokusPerintahIntent intent) {
    final konteks = FocusManager.instance.primaryFocus?.context;
    return konteks == null ||
        konteks.findAncestorWidgetOfExactType<EditableText>() == null;
  }

  @override
  Object? invoke(_FokusPerintahIntent intent) {
    fokus.requestFocus();
    return null;
  }
}

class _TutupArtiIntent extends Intent {
  const _TutupArtiIntent();
}

/// DD44. Esc menutup panel Arti label. Nonaktif saat panel tertutup supaya Esc
/// tetap sampai ke pemakai lain.
class _TutupArtiAction extends Action<_TutupArtiIntent> {
  _TutupArtiAction(this.wadah);

  final ProviderContainer Function() wadah;

  @override
  bool isEnabled(_TutupArtiIntent intent) =>
      wadah().read(artiLabelProvider) != null;

  @override
  Object? invoke(_TutupArtiIntent intent) {
    wadah().read(artiLabelProvider.notifier).tutup();
    return null;
  }
}

/// Kerangka aplikasi setelah login: bar perintah (40), tab halaman (30), isi
/// halaman, dan bar status (26). Tombol "/" memfokuskan bar perintah. Tombol
/// chat melayang di atas isi (CH17).
class ShellPage extends StatefulWidget {
  /// Membuat shell untuk halaman [child] pada rute [lokasi].
  const ShellPage({required this.lokasi, required this.child, super.key});

  /// Rute aktif (untuk menandai tab).
  final String lokasi;

  /// Halaman aktif.
  final Widget child;

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  final _fokusPerintah = FocusNode(debugLabel: 'bar perintah');

  @override
  void dispose() {
    _fokusPerintah.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isi = Column(
      children: [
        BarPerintah(fokus: _fokusPerintah),
        TabHalaman(lokasi: widget.lokasi),
        // DD30, DD20: bar saham di atas halaman saham, tidak ikut digulir.
        if (rutBarSaham.contains(widget.lokasi))
          BarSaham(key: const ValueKey('bar-saham'), lokasi: widget.lokasi),
        Expanded(key: const ValueKey('isi-halaman'), child: widget.child),
        const BarStatus(key: ValueKey('bar-status')),
      ],
    );

    return PembaruData(
      child: Shortcuts(
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.slash): _FokusPerintahIntent(),
          SingleActivator(LogicalKeyboardKey.escape): _TutupArtiIntent(),
        },
        child: Actions(
          actions: {
            _FokusPerintahIntent: _FokusPerintahAction(_fokusPerintah),
            _TutupArtiIntent: _TutupArtiAction(
              () => ProviderScope.containerOf(context, listen: false),
            ),
          },
          child: Scaffold(
            backgroundColor: ZyColors.bg0,
            body: Stack(
              children: [
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, batas) {
                      if (batas.maxWidth >= lebarMinimumShell) return isi;
                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: lebarMinimumShell,
                          height: batas.maxHeight,
                          child: isi,
                        ),
                      );
                    },
                  ),
                ),
                // DD44: menempel di kanan, di bawah kepala, sampai bar status.
                // Di halaman saham mulai di bawah bar saham (USULAN): kalau
                // menutupinya, sel yang sama tidak bisa ditekan lagi (DD35).
                Positioned(
                  top:
                      BarPerintah.tinggi +
                      TabHalaman.tinggi +
                      (rutBarSaham.contains(widget.lokasi)
                          ? UkuranBarSaham.tinggi
                          : 0),
                  right: 0,
                  bottom: BarStatus.tinggi,
                  child: const _TempatArtiLabel(),
                ),
                // CH17: di luar gulir horizontal, jadi ikut tepi jendela.
                const Positioned.fill(child: LapisanChat()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Memasang panel Arti label hanya saat terbuka.
class _TempatArtiLabel extends ConsumerWidget {
  const _TempatArtiLabel();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ref.watch(artiLabelProvider.select((s) => s != null))
      ? const Align(alignment: Alignment.topRight, child: PanelArtiLabel())
      : const SizedBox.shrink();
}
