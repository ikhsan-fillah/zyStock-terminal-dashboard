/// Bagian "Berita {kode}" di tab Detail (artboard 3).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/format_angka.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../berita/logika_berita.dart';
import 'data_berita_hp.dart';
import 'komponen_berita_hp.dart';
import 'komponen_ihsg.dart';
import 'rute_seluler.dart';

/// Banyaknya judul di tab Detail.
const int judulBeritaDetail = 3;

/// Bagian berita satu saham.
class BeritaSahamDetailHp extends ConsumerWidget {
  /// Membuat bagian.
  const BeritaSahamDetailHp({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(beritaSahamHpProvider(kode));
    final b = data.value;
    if (b == null) {
      return BagianIhsg(
        judul: 'Berita $kode',
        child: data.hasError
            ? KartuKeadaan(
                'Berita gagal dimuat.',
                onCoba: () => cobaLagiBerita(ref, kode),
              )
            : const KartuTunggu(),
      );
    }
    return IsiBeritaSaham(kode: kode, data: b);
  }
}

/// Isi bagian untuk satu status.
class IsiBeritaSaham extends StatelessWidget {
  /// Membuat isi.
  const IsiBeritaSaham({required this.kode, required this.data, super.key});

  /// Kode saham.
  final String kode;

  /// Berita saham.
  final BeritaSahamHp data;

  @override
  Widget build(BuildContext context) {
    final Widget isi;
    if (data.status == FreshnessStatus.dimatikan) {
      isi = const KartuKeadaan('Pengambilan berita dimatikan.');
    } else {
      isi = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (data.berita.isEmpty)
            _TanpaJudul(kode, data)
          else ...[
            _KartuSentimen(data.sentimen),
            const SizedBox(height: 12),
            DaftarJudulBerita(data.berita.take(judulBeritaDetail).toList()),
          ],
          const SizedBox(height: 12),
          TombolPil(
            label: data.berita.isEmpty
                ? 'Lihat per tanggal'
                : 'Lihat semua ${formatInt(data.berita.length)} berita',
            ikon: JenisIkon.menuju,
            latar: WarnaSeluler.permukaan,
            teks: WarnaSeluler.teks,
            lebarPenuh: true,
            onTekan: () => context.push(rutBeritaSeluler),
          ),
          if (data.sentimen.total > data.sentimen.belumDinilai) ...[
            const SizedBox(height: 8),
            Text(
              catatanLabelSentimen,
              style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
            ),
          ],
        ],
      );
    }
    return BagianIhsg(judul: 'Berita $kode', status: data.status, child: isi);
  }
}

/// "0 berita" (pengambilan berjalan) atau "-" (belum terambil), aturan d.
class _TanpaJudul extends StatelessWidget {
  const _TanpaJudul(this.kode, this.data);

  final String kode;
  final BeritaSahamHp data;

  @override
  Widget build(BuildContext context) {
    if (data.jumlah == null) {
      return const KartuKeadaan('Berita belum terambil.');
    }
    final belum = data.hariBelumTerambil;
    return KartuKeadaan(
      'Pengambilan berita berjalan, tidak ada judul tentang $kode.'
      '${belum == 0 ? '' : ' $belum hari belum terambil.'}',
      judul: '0 berita',
    );
  }
}

class _KartuSentimen extends StatelessWidget {
  const _KartuSentimen(this.r);

  final RingkasanSentimen r;

  @override
  Widget build(BuildContext context) {
    final dinilai = jumlahDinilai(r);
    TextStyle gaya(Color warna) =>
        HurufSeluler.isi(13, berat: FontWeight.w700, warna: warna);
    Widget legenda(String teks, Color warna, Widget tanda) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        tanda,
        const SizedBox(width: 5),
        Text(teks, style: gaya(warna)),
      ],
    );
    return KartuSeluler(
      isi: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text(
                'Sentimen $hariBursaSimpanBerita hari bursa',
                style: HurufSeluler.isi(15, berat: FontWeight.w700),
              ),
              Text(
                '${formatInt(r.total)} berita',
                style: gaya(WarnaSeluler.teks2),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (dinilai == 0)
            // Belum ada penilaian: tanpa bilah dan tanpa angka sentimen.
            Text(
              '- Belum ada berita yang dinilai.',
              style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
            )
          else ...[
            BilahSentimen(r),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 6,
              children: [
                legenda(
                  '${r.positif} positif',
                  WarnaSeluler.naik,
                  const TitikSentimen(WarnaSeluler.naik),
                ),
                legenda(
                  '${r.netral} netral',
                  WarnaSeluler.teks2,
                  const IkonSeluler(
                    JenisIkon.netral,
                    ukuran: 11,
                    tebal: 2.6,
                    warna: WarnaSeluler.teks2,
                  ),
                ),
                legenda(
                  '${r.negatif} negatif',
                  WarnaSeluler.turun,
                  const TitikSentimen(WarnaSeluler.turun),
                ),
              ],
            ),
            if (r.belumDinilai > 0) ...[
              const SizedBox(height: 6),
              Text(
                '${teksDinilai(r)}.',
                style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
