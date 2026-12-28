import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/format_angka.dart';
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

/// Bar sub tab "Analisa | Jurnal dan evaluasi". Di sub tab Jurnal juga memuat
/// pilihan sumber data dan tag HANYA BACA.
class BarSubTabSwing extends ConsumerWidget {
  /// Membuat bar.
  const BarSubTabSwing({required this.tab, required this.onPilih, super.key});

  /// Sub tab aktif.
  final SubTabSwing tab;

  /// Dipanggil saat sub tab dipilih.
  final ValueChanged<SubTabSwing> onPilih;

  /// Tinggi bar.
  static const double tinggi = 32;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      height: tinggi,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        color: ZyColors.bg1,
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          ZyToggleGroup<SubTabSwing>(
            items: const [
              ZyToggleItem(SubTabSwing.analisa, 'Analisa'),
              ZyToggleItem(SubTabSwing.jurnal, 'Jurnal dan evaluasi'),
            ],
            value: tab,
            onChanged: onPilih,
          ),
          if (tab == SubTabSwing.jurnal) ...[
            const SizedBox(width: 16),
            Text(
              'Sumber data',
              style: ZyText.catatan.copyWith(color: ZyColors.mute),
            ),
            const SizedBox(width: 8),
            const _PilihanSumber(),
            const Spacer(),
            const ZyTag(ZyTagVarian.info, label: 'HANYA BACA'),
          ],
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
