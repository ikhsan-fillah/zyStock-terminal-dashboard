/// Kartu "Teknikal ringkas" di tab Detail (artboard 3): hitungan yang sama
/// dengan Teknikal saham, paling banyak tiga kondisi aktif, dan tombol membuka
/// kesembilan kategori. Tanpa skor.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../teknikal_saham/data_teknikal_saham.dart';
import '../teknikal_saham/domain/model_hasil.dart';
import '../teknikal_saham/teks/teks_teknikal.dart';
import 'data_detail.dart';
import 'data_teknikal_hp.dart';
import 'komponen_ihsg.dart';
import 'panel_broker_summary_hp.dart' show JudulBroker;
import 'teks_teknikal_hp.dart';

/// Kartu ringkas satu saham.
class TeknikalRingkasHp extends ConsumerWidget {
  /// Membuat kartu. [onLihat] membuka Teknikal saham.
  const TeknikalRingkasHp({
    required this.kode,
    required this.onLihat,
    super.key,
  });

  /// Kode saham.
  final String kode;

  /// Membuka kesembilan kategori.
  final VoidCallback onLihat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Dimatikan: halaman Teknikal saham yang menjelaskan.
    if (ref.watch(teknikalSahamDimatikanProvider)) {
      return const SizedBox.shrink();
    }
    final hasil = ref.watch(hasilTeknikalHpProvider(kode));
    final h = hasil.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const JudulBroker('Teknikal ringkas', kanan: TagSeluler('tanpa skor')),
        const SizedBox(height: 12),
        if (h == null && hasil.hasError)
          KartuKeadaan(
            'Harga harian tidak bisa dibaca, jadi teknikal tidak dihitung.',
            onCoba: () => ref.invalidate(dataDetailProvider(kode)),
          )
        else if (h == null)
          const KartuTunggu()
        else
          ..._isi(h),
      ],
    );
  }

  List<Widget> _isi(HasilTeknikalSaham h) {
    final r = h.ringkasan;
    final aktif = aktifUrutArah(h).take(maksBarisRingkas).toList();
    return [
      if (h.status != FreshnessStatus.segar) ...[
        Align(
          alignment: Alignment.centerLeft,
          child: TagStatus(
            h.status,
            keterangan: teksTanggalData(h.tanggalBarTerakhir),
          ),
        ),
        const SizedBox(height: 10),
      ],
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _Hitungan('Naik', r.naik, arah: ArahHarga.naik),
          _Hitungan('Turun', r.turun, arah: ArahHarga.turun),
          _Hitungan('Netral', r.netral, arah: ArahHarga.netral),
          _Hitungan('Data kurang', r.dataKurang),
          _Hitungan('Tidak ada', r.tidakAda),
        ],
      ),
      const SizedBox(height: 12),
      DaftarKondisiHp(aktif),
      const SizedBox(height: 10),
      TombolPil(
        label: 'Lihat 9 kategori di Teknikal saham',
        latar: WarnaSeluler.permukaan,
        teks: WarnaSeluler.teks,
        onTekan: onLihat,
      ),
      const SizedBox(height: 10),
      Text(
        catatanRingkasHp,
        style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
      ),
    ];
  }
}

/// Satu chip hitungan.
class _Hitungan extends StatelessWidget {
  const _Hitungan(this.nama, this.jumlah, {this.arah});

  final String nama;
  final int jumlah;
  final ArahHarga? arah;

  @override
  Widget build(BuildContext context) {
    final warna = arah?.warna ?? WarnaSeluler.teks2;
    return TagSeluler(
      '$nama ${formatInt(jumlah)}',
      latar: switch (arah) {
        ArahHarga.naik => WarnaSeluler.naikTipis,
        ArahHarga.turun => WarnaSeluler.turunTipis,
        _ => WarnaSeluler.permukaan2,
      },
      warna: warna,
      depan: arah == null
          ? null
          : IkonSeluler(arah!.ikon, ukuran: 14, tebal: 2.6, warna: warna),
    );
  }
}

/// Daftar kondisi aktif: satu baris per kategori yang cocok.
class DaftarKondisiHp extends StatelessWidget {
  /// Membuat daftar.
  const DaftarKondisiHp(this.aktif, {super.key});

  /// Kategori yang cocok, sudah diurutkan.
  final List<Cocok> aktif;

  @override
  Widget build(BuildContext context) => KartuSeluler(
    isi: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (aktif.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              '$teksKosong tidak ada kondisi yang aktif',
              style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
            ),
          ),
        for (final (i, c) in aktif.indexed) ...[
          if (i > 0) const Divider(height: 1, color: WarnaSeluler.garis),
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  PenandaArah(arahHp(c.arahKategori), ukuran: 16),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          judulKategori(c.kategori),
                          style: HurufSeluler.isi(
                            12,
                            warna: WarnaSeluler.teks3,
                          ),
                        ),
                        Text(
                          teksKondisiAktif(c),
                          style: HurufSeluler.isi(15, berat: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
