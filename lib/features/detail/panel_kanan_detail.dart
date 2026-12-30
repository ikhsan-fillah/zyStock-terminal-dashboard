import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/status/sumber_status.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../chat/tampilan/tombol_tanya.dart';
import '../utama/data_utama.dart';
import '../utama/teknikal/data_teknikal.dart';
import 'broker/panel_broker_summary.dart';
import 'panel_teknikal_detail.dart';
import 'tab_detail.dart';

/// DD65. Panel kanan baris 1: tab Teknikal dan Broker summary. Di kanan judul:
/// tag status harga (tab Teknikal) dan tombol Tanya (DD99).
class PanelKananDetail extends ConsumerWidget {
  /// Membuat panel.
  const PanelKananDetail({super.key});

  /// Tinggi judul (DD61).
  static const double tinggiJudul = 39;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(tabKananProvider);
    final kode = ref.watch(sahamTerpilihProvider);
    final baris = ref.watch(kesegaranProvider(kode)).value;
    final status = baris?.statusPanel;
    final ada = ref.watch(teknikalProvider(kode)).value != null;
    return ZyPanel(
      judul: tab.label,
      tanpaKepala: true,
      isiPenuh: true,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: tinggiJudul - 1,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: ZyColors.line)),
            ),
            child: Row(
              children: [
                for (final (i, t) in TabKanan.values.indexed) ...[
                  if (i > 0) const SizedBox(width: 20),
                  _Tab(
                    tab: t,
                    aktif: tab == t,
                    onTap: () =>
                        ref.read(tabKananProvider.notifier).pilih(t),
                  ),
                ],
                const SizedBox(width: 8),
                Expanded(
                  child: tab == TabKanan.teknikal && status != null && ada
                      ? Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: ZyStatusTag(
                              status,
                              label: labelTagHarga(
                                status,
                                hariTertinggal: baris?.hariBursaTertinggal,
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
                const SizedBox(width: 6),
                const TombolTanyaSaham(),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              key: ValueKey('dd-isi-kanan-${tab.name}'),
              child: switch (tab) {
                TabKanan.teknikal => const PanelTeknikalDetail(),
                TabKanan.broker => const PanelBrokerSummary(bingkai: false),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({required this.tab, required this.aktif, required this.onTap});

  final TabKanan tab;
  final bool aktif;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ZyFocusable(
    key: ValueKey('dd-tab-kanan-${tab.name}'),
    selected: aktif,
    semanticLabel: 'Tab ${tab.label}',
    onTap: onTap,
    builder: (context, hover, fokus) => Container(
      height: PanelKananDetail.tinggiJudul - 1,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: aktif ? ZyColors.accent : Colors.transparent,
            width: 2,
          ),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        tab.label,
        style: aktif
            ? ZyText.judulPanel
            : ZyText.judulPanel.copyWith(
                fontWeight: FontWeight.w400,
                color: hover ? ZyColors.text : ZyColors.dim,
              ),
      ),
    ),
  );
}
