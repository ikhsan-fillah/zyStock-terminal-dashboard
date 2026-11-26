/// Bilah sub tab Teknikal (Chart | Stoch RSI | MACD). Meniru gaya dan
/// perilaku `BilahTabDetail` di `lib/features/detail/tab_detail.dart` tanpa
/// mengubah file Detail: tinggi 30, latar bg1, garis bawah 2 px accent untuk
/// tab aktif, petunjuk di kanan, panah kiri/kanan berpindah tab. USULAN:
/// pola yang sama baru diangkat ke `lib/ui/komponen` bila dipakai di tiga
/// tempat (tanya Ikhsan dulu).
library;

import 'dart:ui' show SemanticsRole;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/komponen/zy_focusable.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'data_teknikal.dart';
import 'model_contoh.dart';

/// Tinggi bilah sub tab.
const double tinggiBarSubTab = 30;

/// Bilah sub tab dengan petunjuk di kanan.
class BarSubTab extends ConsumerStatefulWidget {
  /// Membuat bilah sub tab.
  const BarSubTab({super.key});

  @override
  ConsumerState<BarSubTab> createState() => _BarSubTabState();
}

class _BarSubTabState extends ConsumerState<BarSubTab> {
  final List<FocusNode> _fokus = [
    for (final s in SubTabTeknikal.values)
      FocusNode(debugLabel: 'sub tab ${s.label}'),
  ];

  @override
  void dispose() {
    for (final f in _fokus) {
      f.dispose();
    }
    super.dispose();
  }

  /// Pindah [arah] langkah dari sub tab yang berfokus, berputar di ujung.
  void _geser(int arah) {
    final berfokus = _fokus.indexWhere((f) => f.hasFocus);
    final dari = berfokus >= 0
        ? berfokus
        : ref.read(subTabTeknikalProvider).index;
    final n = SubTabTeknikal.values.length;
    final ke = (dari + arah + n) % n;
    ref.read(subTabTeknikalProvider.notifier).pilih(SubTabTeknikal.values[ke]);
    _fokus[ke].requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final aktif = ref.watch(subTabTeknikalProvider);
    return Container(
      height: tinggiBarSubTab,
      decoration: const BoxDecoration(
        color: ZyColors.bg1,
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                  _geser(-1),
              const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                  _geser(1),
            },
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              role: SemanticsRole.tabBar,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final s in SubTabTeknikal.values)
                    _TombolSubTab(
                      sub: s,
                      aktif: s == aktif,
                      fokus: _fokus[s.index],
                      onTap: () {
                        // Klik juga memberi fokus supaya panah langsung jalan.
                        _fokus[s.index].requestFocus();
                        ref.read(subTabTeknikalProvider.notifier).pilih(s);
                      },
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              aktif.petunjuk,
              key: const ValueKey('petunjuk-sub-tab-teknikal'),
              textAlign: TextAlign.right,
              softWrap: false,
              overflow: TextOverflow.clip,
              style: ZyText.catatan,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

class _TombolSubTab extends StatelessWidget {
  const _TombolSubTab({
    required this.sub,
    required this.aktif,
    required this.fokus,
    required this.onTap,
  });

  final SubTabTeknikal sub;
  final bool aktif;
  final FocusNode fokus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ZyFocusable(
      key: ValueKey('sub-tab-teknikal-${sub.kode}'),
      selected: aktif,
      peran: SemanticsRole.tab,
      focusNode: fokus,
      radius: 0,
      onTap: onTap,
      builder: (context, hover, _) => Container(
        height: tinggiBarSubTab - 1,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: hover && !aktif ? ZyColors.rowSel : null,
          border: Border(
            bottom: BorderSide(
              color: aktif ? ZyColors.accent : ZyColors.bg1,
              width: 2,
            ),
          ),
        ),
        child: Text(
          sub.label,
          style: ZyText.isiTabel.copyWith(
            color: aktif ? ZyColors.text : ZyColors.dim,
            fontWeight: aktif ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}
