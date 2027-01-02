/// Berita satu saham per tanggal dengan saringan sentimen (artboard 19).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/config/app_config.dart';
import '../../core/format/format_angka.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/teks_swing.dart';
import '../../data/models/news_item.dart';
import '../../data/repositories/providers.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../berita/logika_berita.dart';
import 'data_berita_hp.dart';
import 'komponen_berita_hp.dart';
import 'komponen_ihsg.dart';
import 'kontrol_cache.dart';
import 'rute_seluler.dart';

/// Layar semua berita saham terpilih.
class LayarBeritaSaham extends ConsumerStatefulWidget {
  /// Membuat layar.
  const LayarBeritaSaham({super.key});

  @override
  ConsumerState<LayarBeritaSaham> createState() => _LayarState();
}

class _LayarState extends ConsumerState<LayarBeritaSaham> {
  /// Saringan sentimen; null berarti semua.
  SentimenLabel? _saring;

  @override
  Widget build(BuildContext context) {
    // Saringan milik satu saham.
    ref.listen(sahamTerpilihProvider, (_, _) => setState(() => _saring = null));
    final kode = ref.watch(sahamTerpilihProvider);
    final contoh = ref.watch(appConfigProvider).mode == ModeData.sample;
    final data = ref.watch(beritaSahamHpProvider(kode));
    final b = data.value;

    final List<Widget> isi;
    if (b == null) {
      isi = [
        data.hasError
            ? KartuKeadaan(
                'Berita gagal dimuat.',
                onCoba: () => cobaLagiBerita(ref, kode),
              )
            : const KartuTunggu(tinggi: 240),
      ];
    } else if (b.status == FreshnessStatus.dimatikan) {
      isi = const [KartuKeadaan('Pengambilan berita dimatikan.')];
    } else {
      final r = b.sentimen;
      final dinilai = jumlahDinilai(r);
      // Saringan yang chip-nya sudah hilang tidak berlaku.
      final chipHilang =
          dinilai == 0 ||
          (_saring == SentimenLabel.belumDinilai && r.belumDinilai == 0);
      final saring = chipHilang ? null : _saring;
      isi = [
        _Petak(r, b.jumlah),
        if (dinilai > 0)
          _Chip(r, saring, (pilih) => setState(() => _saring = pilih)),
        ..._perTanggal(kode, b, saring),
        Text(
          'Ketuk judul untuk membuka tautan di peramban. '
          '$catatanLabelSentimen'
          '${contoh ? ' Judul di layar ini contoh.' : ''}',
          textAlign: TextAlign.center,
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
      ];
    }

    final bagian = <Widget>[
      _Kepala(kode, b?.status),
      if (contoh)
        const Align(
          alignment: Alignment.centerLeft,
          child: TagSeluler('Data contoh'),
        ),
      ...isi,
    ];
    final media = MediaQuery.of(context);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: WarnaSeluler.dasar,
        backgroundColor: WarnaSeluler.lavender,
        onRefresh: () =>
            segarkanSemua(ProviderScope.containerOf(context, listen: false)),
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            BentukSeluler.tepi,
            4,
            BentukSeluler.tepi,
            media.padding.bottom + BentukSeluler.tepi,
          ),
          itemCount: bagian.length,
          separatorBuilder: (_, _) => const SizedBox(height: 20),
          itemBuilder: (_, i) => bagian[i],
        ),
      ),
    );
  }

  List<Widget> _perTanggal(
    String kode,
    BeritaSahamHp b,
    SentimenLabel? saring,
  ) {
    if (saring == null) {
      return [
        for (final h in b.hari) _Hari(kode, h.tanggal, h.jumlah, h.berita),
      ];
    }
    // Saat disaring hanya tanggal yang punya judul cocok: "0 berita" di sini
    // akan terbaca seolah hari itu kosong.
    final hasil = [
      for (final h in b.hari)
        if ([
              for (final n in h.berita)
                if (labelEfektif(n) == saring) n,
            ]
            case final cocok when cocok.isNotEmpty)
          _Hari(kode, h.tanggal, cocok.length, cocok),
    ];
    return hasil.isEmpty
        ? const [
            KartuKeadaan(
              'Tidak ada judul dengan label itu.',
              judul: '0 berita',
            ),
          ]
        : hasil;
  }
}

class _Kepala extends StatelessWidget {
  const _Kepala(this.kode, this.status);

  final String kode;
  final FreshnessStatus? status;

  @override
  Widget build(BuildContext context) {
    final teks = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Berita $kode',
            style: HurufSeluler.isi(17, berat: FontWeight.w800),
          ),
        ),
        Text(
          '$hariBursaSimpanBerita hari bursa terakhir',
          style: HurufSeluler.isi(
            13,
            berat: FontWeight.w600,
            warna: WarnaSeluler.teks3,
          ),
        ),
      ],
    );
    final kembali = TombolBulat(
      ikon: JenisIkon.kembali,
      label: 'Kembali',
      onTekan: () =>
          context.canPop() ? context.pop() : context.go(rutDetailSeluler),
    );
    final tag = status == null ? null : TagStatus(status!);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        kembali,
        const SizedBox(width: 8),
        Expanded(
          child: teksBesar(context)
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [teks, ?tag],
                )
              : teks,
        ),
        if (tag != null && !teksBesar(context)) tag,
      ],
    );
  }
}

/// Petak lavender "4/7 berita berlabel positif".
class _Petak extends StatelessWidget {
  const _Petak(this.r, this.jumlah);

  final RingkasanSentimen r;
  final int? jumlah;

  @override
  Widget build(BuildContext context) {
    const ink = WarnaSeluler.dasar;
    final dinilai = jumlahDinilai(r);
    final tebal = HurufSeluler.isi(15, berat: FontWeight.w700, warna: ink);
    return KartuSeluler(
      warna: WarnaSeluler.lavender,
      radius: BentukSeluler.radiusHero,
      isi: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Sentimen $hariBursaSimpanBerita hari bursa', style: tebal),
          const SizedBox(height: 14),
          if (dinilai == 0) ...[
            Text('-', style: HurufSeluler.judul(64, warna: ink)),
            Text(
              r.total > 0
                  ? 'Belum ada berita yang dinilai, dari ${r.total} judul.'
                  : (jumlah == 0 ? '0 berita.' : 'Berita belum terambil.'),
              style: tebal,
            ),
          ] else ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 14,
              children: [
                Text.rich(
                  TextSpan(
                    text: formatInt(r.positif),
                    children: [
                      TextSpan(
                        text: '/${formatInt(r.total)}',
                        style: HurufSeluler.judul(32, warna: ink),
                      ),
                    ],
                  ),
                  style: HurufSeluler.judul(64, warna: ink),
                ),
                Text('berita berlabel positif', style: tebal),
              ],
            ),
            const SizedBox(height: 14),
            BilahSentimen(r, diLavender: true),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              runSpacing: 4,
              children: [
                for (final t in [
                  '${r.positif} positif',
                  '${r.netral} netral',
                  '${r.negatif} negatif',
                  if (r.belumDinilai > 0) '${r.belumDinilai} belum dinilai',
                ])
                  Text(
                    t,
                    style: HurufSeluler.isi(
                      13,
                      berat: FontWeight.w800,
                      warna: ink,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.r, this.nilai, this.onPilih);

  final RingkasanSentimen r;
  final SentimenLabel? nilai;
  final ValueChanged<SentimenLabel?> onPilih;

  @override
  Widget build(BuildContext context) {
    final pilihan = <(SentimenLabel?, String, int)>[
      (null, 'Semua', r.total),
      (SentimenLabel.positif, 'Positif', r.positif),
      (SentimenLabel.netral, 'Netral', r.netral),
      (SentimenLabel.negatif, 'Negatif', r.negatif),
      if (r.belumDinilai > 0)
        (SentimenLabel.belumDinilai, 'Belum dinilai', r.belumDinilai),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (label, nama, n) in pilihan)
          ChipPil(
            label: '$nama ${formatInt(n)}',
            semantik: 'Saring $nama, $n berita',
            terpilih: label == nilai,
            onTekan: () => onPilih(label),
          ),
      ],
    );
  }
}

/// Satu tanggal: judul-judulnya, "0 berita", atau "-".
class _Hari extends StatelessWidget {
  const _Hari(this.kode, this.tanggal, this.jumlah, this.berita);

  final String kode;
  final DateTime tanggal;
  final int? jumlah;
  final List<NewsItem> berita;

  @override
  Widget build(BuildContext context) {
    final judul = '${namaHariPanjang(tanggal)}, ${tanggalPendek(tanggal)}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Semantics(
              header: true,
              child: Text(
                judul,
                style: HurufSeluler.judul(20, berat: FontWeight.w700),
              ),
            ),
            if (jumlah == null)
              const TagStatus(FreshnessStatus.kosong)
            else
              Text(
                '${formatInt(jumlah!)} berita',
                style: HurufSeluler.isi(
                  13,
                  berat: FontWeight.w600,
                  warna: WarnaSeluler.teks3,
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (berita.isNotEmpty)
          DaftarJudulBerita(berita)
        else
          KartuSeluler(
            isi: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Text(
              jumlah == null
                  ? '-  Berita hari itu belum terambil.'
                  : 'Pengambilan berita berjalan, tidak ada judul tentang '
                        '$kode.',
              style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
            ),
          ),
      ],
    );
  }
}
