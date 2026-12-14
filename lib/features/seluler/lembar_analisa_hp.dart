/// Lembar daftar tab Analisa (artboard 23a, USULAN): chip pindah daftar, lalu
/// saham diurutkan dari yang paling mendesak. Ketuk membuka Rincian, tekan lama
/// membuka Intip. Hanya membaca.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/seluler/teks_ringkasan.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_analisa_hp.dart';
import 'data_detail.dart';
import 'komponen_analisa_hp.dart';
import 'komponen_ihsg.dart';
import 'lembar_intip.dart';

/// Membuka lembar dengan chip [awal] terpilih. [pembuka] adalah konteks layar
/// Analisa, dipakai untuk pindah halaman setelah lembar tertutup.
void bukaLembarAnalisa(BuildContext pembuka, DaftarLembar awal) {
  showModalBottomSheet<void>(
    context: pembuka,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: WarnaSeluler.permukaan,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(BentukSeluler.radiusHero),
      ),
    ),
    builder: (_) => LembarAnalisa(awal: awal, pembuka: pembuka),
  );
}

/// Isi lembar.
class LembarAnalisa extends ConsumerStatefulWidget {
  /// Membuat lembar.
  const LembarAnalisa({required this.awal, required this.pembuka, super.key});

  /// Daftar yang tampil saat dibuka.
  final DaftarLembar awal;

  /// Konteks layar Analisa.
  final BuildContext pembuka;

  @override
  ConsumerState<LembarAnalisa> createState() => _LembarAnalisaState();
}

class _LembarAnalisaState extends ConsumerState<LembarAnalisa> {
  late DaftarLembar _pilihan = widget.awal;

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(daftarAnalisaHpProvider).value;
    final isi = d?.isi(_pilihan) ?? const <BarisAnalisaHp>[];
    final tutup = {
      for (final b in isi)
        b.analisa.ticker: tutupDari(
          ref.watch(dataDetailProvider(b.analisa.ticker)).value?.data,
        ),
    };
    // Tanpa status, tiga daftar pertama tidak diketahui isinya (bukan kosong).
    final tidakDiketahui =
        d == null || (!d.statusTerbaca && _pilihan != DaftarLembar.tanpaStatus);
    final chip = [
      for (final p in DaftarLembar.values)
        if (p != DaftarLembar.tanpaStatus || widget.awal == p) p,
    ];
    final baris = urutMendesak(_pilihan, isi, tutup);

    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      _pilihan.label,
                      style: HurufSeluler.judul(24),
                    ),
                  ),
                  Text(
                    _keteranganLembar(_pilihan),
                    style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TombolBulat(
              ikon: JenisIkon.silang,
              label: 'Tutup',
              latar: WarnaSeluler.permukaan2,
              onTekan: () => Navigator.of(context).pop(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in chip)
              ChipPil(
                label:
                    '${p.label} '
                    '${d == null || (!d.statusTerbaca && p != DaftarLembar.tanpaStatus) ? teksKosong : formatInt(d.isi(p).length)}',
                terpilih: p == _pilihan,
                latar: WarnaSeluler.permukaan2,
                onTekan: () => setState(() => _pilihan = p),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (tidakDiketahui)
          Text(
            '$teksKosong\nStatus belum terbaca.',
            style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
          )
        else if (baris.isEmpty)
          Text(
            'Tidak ada saham di sini',
            style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
          )
        else
          for (var i = 0; i < baris.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: WarnaSeluler.garis),
            _BarisLembar(
              baris[i],
              tutup: tutup[baris[i].analisa.ticker],
              pembuka: widget.pembuka,
            ),
          ],
        const SizedBox(height: 12),
        Text(
          'Ketuk saham untuk membuka Rincian analisa. Tahan untuk intip, sama '
          'seperti di tab IHSG.',
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
      ],
    );
  }
}

String _keteranganLembar(DaftarLembar p) => switch (p) {
  DaftarLembar.perlu =>
    'Rencana yang sudah berakhir dan menunggu keputusanmu.',
  DaftarLembar.aktif => 'Rencana yang masih berjalan.',
  DaftarLembar.mendekati => 'Harga 2% atau kurang dari zona entry, SL, atau TP.',
  DaftarLembar.tanpaStatus => 'Analisa yang statusnya belum tercatat.',
};

/// Satu saham di lembar: kode, arah, harga dan jarak ke level, tag, chevron.
class _BarisLembar extends ConsumerWidget {
  const _BarisLembar(this.baris, {required this.tutup, required this.pembuka});

  final BarisAnalisaHp baris;

  final double? tutup;

  final BuildContext pembuka;

  String get _keterangan {
    if (tutup == null) return teksKosong;
    final level = jarakMendesak(baris, tutup);
    if (level == null) return teksHarga(tutup);
    return '${teksHarga(tutup)}, ${formatDesimal(level.persen, 1)}% lagi ke '
        '${namaLevelKalimat(level.nama)} ${teksHarga(level.nilai)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = baris.analisa;
    final perlu = baris.baris?.status.menuntutKeputusan ?? false;
    final tag = TagSeluler(
      teksTagStatus(baris.status),
      latar: perlu ? WarnaSeluler.kunyit : WarnaSeluler.permukaan2,
      warna: perlu ? WarnaSeluler.dasar : WarnaSeluler.teks2,
    );
    final besar = teksBesar(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        onLongPressHint: 'Intip',
        child: InkWell(
          onTap: () {
            Navigator.of(context).pop();
            bukaRincian(pembuka, ref, a.ticker);
          },
          onLongPress: () {
            final lembar = Navigator.of(context);
            tampilkanIntip(pembuka, a.ticker, sebelumBukaDetail: lembar.pop);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        children: [
                          Text(a.ticker, style: HurufSeluler.judul(20)),
                          ArahHp(a.arah),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _keterangan,
                        style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
                      ),
                      if (!baris.terbaru)
                        Text(
                          'Analisa lama, bukan yang terbaru.',
                          style: HurufSeluler.isi(
                            13,
                            warna: WarnaSeluler.teks3,
                          ),
                        ),
                      if (besar) ...[const SizedBox(height: 6), tag],
                    ],
                  ),
                ),
                if (!besar) ...[const SizedBox(width: 10), tag],
                const SizedBox(width: 8),
                const IkonSeluler(
                  JenisIkon.lanjut,
                  ukuran: 18,
                  warna: WarnaSeluler.teks3,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
