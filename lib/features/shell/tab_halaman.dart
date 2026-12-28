import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/format_angka.dart' show teksKosong;
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../bar_saham/data_bar_saham.dart';
import 'rute.dart';

/// Baris tab 36 px (DD25, DD26): IHSG | kelompok saham (Detail saham, Analisa
/// swing, Berita, Fundamental) | Belajar teknikal | Orbit.
class TabHalaman extends StatelessWidget {
  /// Membuat tab halaman. [lokasi] adalah rute yang sedang aktif.
  const TabHalaman({required this.lokasi, super.key});

  /// Rute aktif.
  final String lokasi;

  /// Tinggi bar tab.
  static const double tinggi = 36;

  _Tab _tab(String label, String rute, {double bantalan = 14, Key? key}) =>
      _Tab(
        key: key,
        label: label,
        rute: rute,
        aktif: lokasi == rute,
        bantalan: bantalan,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      height: tinggi,
      decoration: const BoxDecoration(
        color: ZyColors.bg1,
        border: Border(
          top: BorderSide(color: ZyColors.rowLine),
          bottom: BorderSide(color: ZyColors.line),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Kelompok(
            children: [
              _tab(
                'IHSG',
                rutIhsg,
                bantalan: 20,
                key: const ValueKey('tab-IHSG'),
              ),
            ],
          ),
          // DD25: tempat tab BUY SELL (paket Catatan maju).
          _Kelompok(
            key: const ValueKey('kelompok-saham'),
            latar: ZyColors.panel,
            children: [
              const _SahamDipakai(),
              _tab(
                'Detail saham',
                rutDetail,
                key: const ValueKey('tab-Detail saham'),
              ),
              _tab('Analisa swing', rutSwing),
              _tab('Berita', rutBerita),
              _tab('Fundamental', rutFundamental),
            ],
          ),
          _Kelompok(
            key: const ValueKey('tab-Belajar teknikal'),
            // Nama "Belajar teknikal" USULAN (DD25).
            children: [_tab('Belajar teknikal', rutTeknikal, bantalan: 18)],
          ),
          _Kelompok(
            key: const ValueKey('tab-Orbit'),
            children: [_tab('Orbit', rutOrbit, bantalan: 18)],
          ),
        ],
      ),
    );
  }
}

/// Sekelompok tab yang ditutup garis kanan 1 px.
class _Kelompok extends StatelessWidget {
  const _Kelompok({required this.children, this.latar, super.key});

  final List<Widget> children;
  final Color? latar;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: latar,
      border: const Border(right: BorderSide(color: ZyColors.line)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// Kata "Saham" dan kode saham yang dipakai halaman saham (DD26). DD41: tidak
/// pernah menulis IHSG.
class _SahamDipakai extends ConsumerWidget {
  const _SahamDipakai();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamHalamanProvider);
    return Padding(
      key: const ValueKey('saham-dipakai'),
      padding: const EdgeInsets.only(left: 14, right: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Saham', style: ZyText.keterangan),
          const SizedBox(width: 7),
          Text(
            kode ?? teksKosong,
            style: ZyText.isiTabelAngka.copyWith(
              color: ZyColors.accent,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.rute,
    required this.aktif,
    required this.bantalan,
    super.key,
  });

  final String label;
  final String rute;
  final bool aktif;
  final double bantalan;

  @override
  Widget build(BuildContext context) {
    return ZyFocusable(
      selected: aktif,
      radius: 0,
      onTap: aktif ? () {} : () => context.go(rute),
      builder: (context, hover, fokus) => Container(
        height: double.infinity,
        padding: EdgeInsets.symmetric(horizontal: bantalan),
        decoration: BoxDecoration(
          color: hover && !aktif ? ZyColors.rowSel : Colors.transparent,
          border: Border(
            bottom: BorderSide(
              color: aktif ? ZyColors.accent : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Center(
          widthFactor: 1,
          child: Text(
            label,
            style: aktif ? ZyText.tabTerpilih : ZyText.tab,
          ),
        ),
      ),
    );
  }
}
