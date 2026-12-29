import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/format_angka.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/komponen/zy_toggle_group.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'data_jurnal.dart';

/// Sub tab halaman Analisa swing (state lokal; bukan rute).
enum SubTabSwing {
  /// Halaman analisa yang sudah ada.
  analisa,

  /// Jurnal dan evaluasi.
  jurnal,
}

/// Permintaan memindah sub tab dari luar halaman (DD47). [nomor] membedakan
/// permintaan berulang ke sub tab yang sama.
class MintaSubTabSwingNotifier
    extends Notifier<({SubTabSwing tab, int nomor})?> {
  @override
  ({SubTabSwing tab, int nomor})? build() => null;

  /// Meminta [tab] ditampilkan.
  void minta(SubTabSwing tab) =>
      state = (tab: tab, nomor: (state?.nomor ?? 0) + 1);
}

/// Permintaan sub tab Analisa swing.
final mintaSubTabSwingProvider =
    NotifierProvider<
      MintaSubTabSwingNotifier,
      ({SubTabSwing tab, int nomor})?
    >(MintaSubTabSwingNotifier.new);

/// DD74. Bilah sub tab "Analisa | Jurnal dan evaluasi" 38 px. Di kanannya
/// keterangan (sub tab Analisa) atau pilihan sumber data dan tag HANYA BACA
/// (Jurnal). Panah kiri dan kanan berpindah sub tab.
class BarSubTabSwing extends ConsumerWidget {
  /// Membuat bar.
  const BarSubTabSwing({required this.tab, required this.onPilih, super.key});

  /// Sub tab aktif.
  final SubTabSwing tab;

  /// Dipanggil saat sub tab dipilih.
  final ValueChanged<SubTabSwing> onPilih;

  /// Tinggi bar.
  static const double tinggi = 38;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget tombol(SubTabSwing t, String label) {
      final aktif = t == tab;
      return ZyFocusable(
        selected: aktif,
        radius: 0,
        onTap: () => onPilih(t),
        builder: (context, hover, _) => Container(
          height: tinggi - 2,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: hover && !aktif ? ZyColors.rowSel : null,
            border: Border(
              bottom: BorderSide(
                color: aktif ? ZyColors.accent : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            style: ZyText.isiTabel.copyWith(
              fontSize: 13,
              color: aktif ? ZyColors.text : ZyColors.dim,
              fontWeight: aktif ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      );
    }

    void geser() => onPilih(
      tab == SubTabSwing.analisa ? SubTabSwing.jurnal : SubTabSwing.analisa,
    );

    return Container(
      height: tinggi,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: ZyColors.panel,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Row(
        children: [
          CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.arrowLeft): geser,
              const SingleActivator(LogicalKeyboardKey.arrowRight): geser,
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                tombol(SubTabSwing.analisa, 'Analisa'),
                const SizedBox(width: 4),
                tombol(SubTabSwing.jurnal, 'Jurnal dan evaluasi'),
              ],
            ),
          ),
          const SizedBox(width: 16),
          if (tab == SubTabSwing.jurnal) ...[
            Text(
              'Sumber data',
              style: ZyText.catatan.copyWith(color: ZyColors.mute),
            ),
            const SizedBox(width: 8),
            const _PilihanSumber(),
            const Spacer(),
            const ZyTag(ZyTagVarian.info, label: 'HANYA BACA'),
          ] else
            Expanded(
              child: Text(
                'Pilih saham, lalu baca rencana, chart, dan alasannya',
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: ZyText.catatan.copyWith(fontSize: 11.5),
              ),
            ),
        ],
      ),
    );
  }
}

class _PilihanSumber extends ConsumerWidget {
  const _PilihanSumber();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sumber = ref.watch(sumberJurnalProvider);
    final nyata = ref.watch(jumlahJurnalProvider(SumberJurnal.nyata));
    final contoh = ref.watch(jumlahJurnalProvider(SumberJurnal.contoh));
    String label(String nama, int? n) =>
        '$nama · ${n == null ? teksKosong : '${formatInt(n)} analisa'}';
    return ZyToggleGroup<SumberJurnal>(
      kecil: true,
      items: [
        ZyToggleItem(
          SumberJurnal.nyata,
          label('Data nyata', nyata),
          // Tanpa angka bisa berarti memuat atau galat di mode live; tombol
          // tetap bisa dipilih. Mode sample menolak di notifier.
          aktif: ref.watch(adaDataNyataProvider),
        ),
        ZyToggleItem(SumberJurnal.contoh, label('Contoh ilustrasi', contoh)),
      ],
      value: sumber,
      onChanged: ref.read(sumberJurnalProvider.notifier).pilih,
    );
  }
}
