/// Panel "Sedang berjalan": menunggu entry, entry, dan TP1 (belum final).
/// Yang ditampilkan level tersimpan dan umur; aplikasi tidak menghitung apa pun
/// dari harga.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/idx/kode_saham.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/swing/jurnal/baris_jurnal.dart';
import '../../../core/swing/jurnal/saring_jurnal.dart';
import '../../../core/swing/jurnal/teks_jurnal.dart';
import '../../../core/swing/status_sentuh.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../../bersama/saham_terpilih.dart';
import '../format_swing.dart';
import 'data_jurnal.dart';
import 'format_jurnal.dart';

export '../../../core/swing/jurnal/teks_jurnal.dart' show catatanBatasHari;

/// Keterangan satu baris berjalan: arah lalu rinciannya.
String teksBerjalan(BarisJurnal b) =>
    '${teksArahPendek(b.arah)} · ${rincianBerjalan(b, teksLevel)}';

/// Panel daftar yang masih berjalan.
class PanelBerjalanJurnal extends ConsumerWidget {
  /// Membuat panel.
  const PanelBerjalanJurnal({
    required this.data,
    required this.onBukaAnalisa,
    super.key,
  });

  /// Data jurnal.
  final DataJurnal data;

  /// Pindah ke sub tab Analisa setelah saham dipilih.
  final VoidCallback onBukaAnalisa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = sedangBerjalan(data.baris);
    return ZyPanel(
      tinggiJudul: ZyPanel.tinggiJudulLaman,
      judul: 'Sedang berjalan',
      aksi: daftar.isEmpty
          ? const ZyStatusTag(FreshnessStatus.kosong)
          : TagPanelJurnal(status: data.status, contoh: data.contoh),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (daftar.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Tidak ada analisa yang menunggu, sudah masuk zona, atau baru '
                'kena TP1.',
                textAlign: TextAlign.center,
                style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim),
              ),
            ),
          for (final b in daftar)
            _Baris(
              baris: b,
              onTap: () {
                ref.read(sahamTerpilihProvider.notifier).pilih(b.ticker);
                onBukaAnalisa();
              },
            ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            child: Text(catatanBatasHari, style: ZyText.catatan),
          ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({required this.baris, required this.onTap});

  final BarisJurnal baris;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = baris;
    final status = b.status!;
    final teks = teksBerjalan(b);
    return ZyFocusable(
      onTap: onTap,
      radius: 3,
      semanticLabel:
          'Buka analisa ${labelKode(b.ticker)}: ${status.nama}, $teks',
      builder: (context, hover, fokus) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: hover ? ZyColors.rowSel : Colors.transparent,
          border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: Text(
                labelKode(b.ticker),
                style: ZyText.isiTabelAngka.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 76,
              child: Align(
                alignment: Alignment.centerLeft,
                child: TagStatusSentuh(status),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    teks,
                    style: ZyText.catatan.copyWith(color: ZyColors.dim),
                  ),
                  // Batang umur hanya untuk yang punya batas hari; angkanya
                  // sudah tertulis di teks.
                  if (status == StatusSentuh.menungguEntry) ...[
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: (b.umur / batasHariMenungguEntry).clamp(0, 1),
                        minHeight: 4,
                        backgroundColor: ZyColors.line,
                        color: ZyColors.accent,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
