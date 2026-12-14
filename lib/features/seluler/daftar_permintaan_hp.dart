/// "Permintaan analisa" di tab Analisa (artboard 28) dan tombol "Analisa ulang"
/// pada kartu Perlu keputusan.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../bersama/saham_terpilih.dart';
import '../../core/berita/hari_bursa.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/seluler/analisa_otomatis.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../data/models/permintaan_analisa.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_permintaan_hp.dart';
import 'komponen_analisa_hp.dart';
import 'komponen_ihsg.dart';
import 'komponen_permintaan_hp.dart';
import 'lembar_minta_analisa_hp.dart';
import 'rute_seluler.dart';

/// Tombol "Analisa ulang KODE"; nonaktif selama permintaannya berjalan.
class TombolAnalisaUlang extends ConsumerWidget {
  /// Membuat tombol.
  const TombolAnalisaUlang(this.kode, {super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = permintaanTerbaru(
      ref.watch(permintaanAnalisaProvider).value ?? const [],
      kode,
    );
    final aktif = p != null && p.aktif;
    return TombolPil(
      label: !aktif
          ? 'Analisa ulang $kode'
          : p.status == StatusPermintaan.antre
          ? 'Antre'
          : 'Sedang dianalisa ulang',
      latar: WarnaSeluler.permukaan2,
      teks: WarnaSeluler.teks,
      lebarPenuh: true,
      onTekan: aktif ? null : () => bukaLembarMinta(context, kode),
    );
  }
}

/// Daftar permintaan 7 hari terakhir, jumlah hari ini, dan biaya bulan ini.
class BagianPermintaanHp extends ConsumerWidget {
  /// Membuat bagian.
  const BagianPermintaanHp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(permintaanAnalisaProvider);
    final semua = daftar.value;
    final sekarang = ref.watch(waktuSekarangProvider);
    final tarif = ref.watch(tarifAnalisaProvider);
    final batas = sekarang.subtract(
      const Duration(days: hariDaftarPermintaan),
    );
    final d = semua?.where((p) => p.dibuat.isAfter(batas)).toList();

    final petak = [
      _Petak(
        judul: 'Hari ini',
        nilai: semua == null
            ? '-'
            : '${formatInt(terpakaiHariIni(semua, sekarang))} dari '
                  '${formatInt(batasHarianAnalisa)}',
      ),
      _Petak(
        judul: namaBulanSingkat(tanggalWib(sekarang).month),
        nilai: semua == null
            ? '-'
            : teksBiaya(biayaBulanRp(semua, sekarang, tarif)),
        keterangan: semua == null
            ? null
            : '${formatInt(analisaBulanIni(semua, sekarang))} analisa, '
                  'biaya API',
      ),
    ];

    return BagianIhsg(
      judul: 'Permintaan analisa',
      keterangan: '7 hari terakhir',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (teksBesar(context)) ...[
            petak[0],
            const SizedBox(height: 8),
            petak[1],
          ] else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: petak[0]),
                  const SizedBox(width: 8),
                  Expanded(child: petak[1]),
                ],
              ),
            ),
          const SizedBox(height: BentukSeluler.antarKartu),
          if (d == null && daftar.hasError)
            KartuKeadaan(
              'Daftar permintaan gagal dibaca.',
              onCoba: () => ref.invalidate(permintaanAnalisaProvider),
            )
          else if (d == null)
            const KartuTunggu()
          else if (d.isEmpty)
            const KartuKeadaan(
              'Belum ada permintaan dalam 7 hari terakhir.',
              judul: 'Belum ada',
            )
          else
            Material(
              color: WarnaSeluler.permukaan,
              borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < d.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: WarnaSeluler.garis),
                    _Baris(d[i]),
                  ],
                ],
              ),
            ),
          const SizedBox(height: BentukSeluler.antarKartu),
          TombolPil(
            label: 'Minta analisa saham lain',
            latar: WarnaSeluler.permukaan2,
            teks: WarnaSeluler.teks,
            lebarPenuh: true,
            onTekan: () => context.go('$rutDetailSeluler?cari=1'),
          ),
        ],
      ),
    );
  }
}

class _Petak extends StatelessWidget {
  const _Petak({required this.judul, required this.nilai, this.keterangan});

  final String judul;
  final String nilai;
  final String? keterangan;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: KartuSeluler(
      isi: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            judul,
            style: HurufSeluler.isi(
              13,
              berat: FontWeight.w700,
              warna: WarnaSeluler.teks3,
            ),
          ),
          Text(nilai, style: HurufSeluler.judul(22)),
          if (keterangan != null)
            Text(
              keterangan!,
              style: HurufSeluler.isi(12, warna: WarnaSeluler.teks3),
            ),
        ],
      ),
    ),
  );
}

class _Baris extends ConsumerWidget {
  const _Baris(this.p);

  final PermintaanAnalisa p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gaya = HurufSeluler.isi(
      14,
      berat: FontWeight.w700,
      warna: WarnaSeluler.teks2,
    );
    final kanan = switch (p.status) {
      StatusPermintaan.selesai => Text(teksLama(p.durasiMs), style: gaya),
      StatusPermintaan.berjalan => WaktuBerjalan(
        p.dibuat,
        bangun: (t) => Text('berjalan $t', style: gaya),
      ),
      StatusPermintaan.antre => Text('menunggu', style: gaya),
      StatusPermintaan.gagal ||
      StatusPermintaan.ditolak => Text(keteranganGagal(p).ringkas, style: gaya),
      StatusPermintaan.batal => Text('-', style: gaya),
    };
    void buka() {
      if (p.status == StatusPermintaan.selesai) {
        bukaRincian(context, ref, p.ticker);
      } else {
        ref.read(sahamTerpilihProvider.notifier).pilih(p.ticker);
        context.go(rutDetailSeluler);
      }
    }

    final kiri = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(p.ticker, style: HurufSeluler.judul(20)),
            TagPermintaan(p),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          tanggalJamWib(p.dibuat),
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
        if (teksBesar(context)) kanan,
      ],
    );
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: buka,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                Expanded(child: kiri),
                if (!teksBesar(context)) ...[const SizedBox(width: 10), kanan],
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
