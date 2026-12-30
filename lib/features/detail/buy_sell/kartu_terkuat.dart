/// Kartu tanda Saham terkuat. USULAN: paket tidak memberi acuan kartu ini;
/// isinya mengikuti IN3 (potensi "-" dan sebab).
library;

import 'package:flutter/material.dart';

import '../../../core/buy_sell/titik_balik.dart' show SisiTitik;
import '../../../core/format/format_angka.dart';
import '../../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'bingkai_kartu.dart';
import 'kartu_potensi.dart' show namaSisi, warnaSisi;
import 'lapisan_tanda.dart' show DataTanda;

class KartuTerkuat extends StatelessWidget {
  const KartuTerkuat({
    required this.kode,
    required this.tanda,
    this.onTutup,
    super.key,
  });

  final String kode;
  final DataTanda tanda;
  final VoidCallback? onTutup;

  @override
  Widget build(BuildContext context) {
    final buy = tanda.sisi == SisiTitik.buy;
    final angka = ZyText.hargaBar.copyWith(fontSize: 27);
    return BingkaiKartu(
      onTutup: onTutup,
      judul: [
        Text(kode, style: ZyText.kodeBar.copyWith(fontSize: 15)),
        const SizedBox(width: 10),
        TagKartu(
          '${buy ? '▲' : '▼'} ${namaSisi(tanda.sisi)}',
          warna: warnaSisi(tanda.sisi),
          latar: buy ? ZyColors.tagSegarBg : ZyColors.tagNegBg,
        ),
        const SizedBox(width: 10),
        Text(tanggalSingkat(tanda.tanggal), style: ZyText.catatan),
      ],
      bagian: [
        DuaKolom(
          kiri: [
            const Text('Potensi', style: ZyText.catatan),
            Text(teksKosong, style: angka),
            const Text(
              'Saham terkuat tidak punya persen.',
              style: ZyText.isiTabel,
            ),
          ],
          kanan: [
            const Text('Tutup hari itu', style: ZyText.catatan),
            Text(formatHargaKode(kode, tanda.harga), style: angka),
            Text('Sebab: ${tanda.sebab}', style: ZyText.isiTabel),
          ],
        ),
        BagianKartu(
          anak: [
            if (buy)
              Text(
                tanda.patah == null
                    ? 'BUY masih berjalan, belum tren patah.'
                    : 'Berakhir ${tanggalSingkat(tanda.patah!)}: tren patah.',
                style: ZyText.isiTabel,
              ),
            const Text(
              'Indikator pendukung, bukan saran beli atau jual. '
              'Keuntungannya belum terbukti.',
              style: ZyText.catatan,
            ),
          ],
        ),
      ],
    );
  }
}
