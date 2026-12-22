/// Broker flow kumulatif (artboard 3, K17): harga, garis Big, Ritel, dan
/// broker terpilih, 7 atau 15 hari. Pilihan kembali ke bawaan saat rentang
/// atau saham diganti, sama dengan desktop.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/flow/label_flow.dart';
import '../../core/broker/flow/pilihan_flow.dart';
import '../../core/broker/flow/seri_flow.dart';
import '../../core/broker/flow/status_flow.dart';
import '../../core/format/format_angka.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/broker/data_broker.dart';
import '../detail/broker_flow/data_broker_flow.dart';
import '../utama/data_utama.dart';
import 'data_flow_hp.dart';
import 'grafik_flow_hp.dart';
import 'komponen_ihsg.dart';
import 'lembar_broker_hp.dart';
import 'panel_broker_summary_hp.dart';

TextStyle get _catatan =>
    HurufSeluler.isi(13, warna: WarnaSeluler.teks3, tinggi: 1.4);

/// Net kumulatif akhir tiap garis; null berarti tidak ada data ("-").
List<({GarisFlow garis, double? nilai})> nilaiAkhirFlow(
  SeriBrokerFlow seri,
  PilihanFlow pilihan,
) => [
  for (final g in pilihan.garis)
    (garis: g, nilai: titikAkhir(kumulatif(g.netHarian(seri)))?.nilai),
];

/// "+1.234 lot", "−850 lot", "0 lot", atau "-".
String teksKumulatifHp(double? nilai) {
  if (nilai == null) return teksKosong;
  final bulat = nilai.round();
  return '${bulat > 0 ? '+' : ''}${formatInt(bulat)} lot';
}

/// Bagian Broker flow.
class BrokerFlowHp extends ConsumerStatefulWidget {
  /// Membuat bagian.
  const BrokerFlowHp({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  ConsumerState<BrokerFlowHp> createState() => _FlowState();
}

class _FlowState extends ConsumerState<BrokerFlowHp> {
  Widget _kartu(FreshnessStatus status, List<Widget> isi) => KartuSeluler(
    isi: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JudulBroker('Broker flow', kanan: TagStatus(status)),
        const SizedBox(height: 12),
        ...isi,
      ],
    ),
  );

  Widget _pesan(String teks) =>
      Text(teks, style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2));

  @override
  Widget build(BuildContext context) {
    final kode = widget.kode;
    if (!ref.watch(brokerFlowAktifProvider)) {
      return _kartu(FreshnessStatus.dimatikan, [
        _pesan('Broker flow dimatikan. Ditulis -, bukan 0.'),
      ]);
    }
    if (ref.watch(brokerCollectProvider(kode)) == false) {
      return _kartu(FreshnessStatus.dimatikan, [
        _pesan('$kode bukan watchlist broker.'),
      ]);
    }
    final (:hari, pilihan: buatan) = ref.watch(tampilanFlowProvider);
    final tampilan = ref.read(tampilanFlowProvider.notifier);
    final data = ref.watch(flowHpProvider((kode: kode, hari: hari)));
    final isi = data.value;
    if (isi == null) {
      if (data.hasError) {
        return KartuKeadaan(
          pesanGagalBroker(data.error!),
          onCoba: () => ref
            ..invalidate(seriFlowProvider(kode))
            ..invalidate(kelompokBrokerProvider)
            ..invalidate(namaBrokerProvider)
            ..invalidate(barUtamaProvider(kode)),
        );
      }
      return const KartuTunggu(tinggi: 360);
    }

    final rentang = SegmenSeluler<int>(
      pilihan: const [7, hariFlowTermuat],
      nilai: hari,
      latar: WarnaSeluler.permukaan2,
      label: (h) => '$h hari',
      semantik: (h) => 'Broker flow $h hari',
      onPilih: tampilan.rentang,
    );
    final seri = isi.seri;
    if (seri == null || isi.status == FreshnessStatus.kosong) {
      return _kartu(FreshnessStatus.kosong, [
        rentang,
        const SizedBox(height: 12),
        Text(teksKosong, style: HurufSeluler.judul(24)),
        _pesan('Belum ada data broker untuk $kode.'),
      ]);
    }

    final pilihan = buatan ?? PilihanFlow.bawaan(seri);
    final nilai = nilaiAkhirFlow(seri, pilihan);
    // Garis memenuhi lebar: mulai dari hari pertama yang ada datanya.
    final tampil = seri.mulaiBerdata();

    Future<void> tambah() async {
      final baru = await bukaLembarBroker(
        context,
        seri: seri,
        pilihan: pilihan,
      );
      // Tanpa cek mounted: kartu bisa terbuang saat papan ketik terbuka, dan
      // pilihan tetap harus tersimpan.
      if (baru != null) tampilan.pilih(baru);
    }

    return _kartu(isi.status, [
      Text(keteranganFlow(seri), style: _catatan),
      const SizedBox(height: 10),
      rentang,
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final g in pilihan.garis) ...[
              _Chip(g, onHapus: () => tampilan.pilih(pilihan.hapus(g.kunci))),
              const SizedBox(width: 8),
            ],
            IconButton(
              tooltip: 'Tambah broker',
              onPressed: tambah,
              style: IconButton.styleFrom(
                backgroundColor: WarnaSeluler.lavender,
                minimumSize: const Size.square(48),
              ),
              icon: const IkonSeluler(
                JenisIkon.tambah,
                warna: WarnaSeluler.dasar,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (pilihan.garis.isEmpty)
        _pesan('Pilih broker lewat tombol tambah.')
      else ...[
        GrafikFlowHp(
          seri: tampil,
          pilihan: pilihan,
          bar: isi.bar,
          semantik:
              'Grafik broker flow $hari hari. '
              '${isi.bar.isEmpty ? 'Harga -. ' : ''}'
              '${nilai.map((v) => '${v.garis.nama} ${teksKumulatifHp(v.nilai)}').join(', ')}',
        ),
        const SizedBox(height: 10),
        for (final v in nilai) _Nilai(v.garis, v.nilai),
      ],
      const SizedBox(height: 10),
      if (seri.hariTidakPenuh > 0)
        Text('$catatanBarisTertangkap.', style: _catatan),
      Text(
        'Maksimal $maksGaris garis. Garis putus-putus = Ritel. '
        '$catatanKelompokFlow',
        style: _catatan,
      ),
    ]);
  }
}

class _Chip extends StatelessWidget {
  const _Chip(this.garis, {required this.onHapus});

  final GarisFlow garis;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: 'Hapus ${garis.nama} dari grafik',
    excludeSemantics: true,
    onTap: onHapus,
    child: Material(
      color: WarnaSeluler.permukaan2,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onHapus,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.only(left: 14, right: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ContohGaris(garis),
                const SizedBox(width: 8),
                Text(
                  garis.nama,
                  style: HurufSeluler.isi(14, berat: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                const IkonSeluler(
                  JenisIkon.silang,
                  ukuran: 16,
                  warna: WarnaSeluler.teks2,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Baris angka satu garis.
class _Nilai extends StatelessWidget {
  const _Nilai(this.garis, this.nilai);

  final GarisFlow garis;
  final double? nilai;

  @override
  Widget build(BuildContext context) {
    final bulat = nilai?.round();
    final (ikon, arah, warna) = switch (bulat) {
      null => (null, '', WarnaSeluler.teks3),
      > 0 => (JenisIkon.trenNaik, 'naik', WarnaSeluler.naik),
      < 0 => (JenisIkon.trenTurun, 'turun', WarnaSeluler.turun),
      _ => (JenisIkon.netral, 'netral', WarnaSeluler.teks2),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Semantics(
        container: true,
        label: '${garis.nama} $arah ${teksKumulatifHp(nilai)}',
        excludeSemantics: true,
        child: Row(
          children: [
            ContohGaris(garis),
            const SizedBox(width: 8),
            // Angka turun ke bawah nama bila tidak muat.
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                children: [
                  Text(
                    garis.nama,
                    style: HurufSeluler.isi(14, berat: FontWeight.w700),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (ikon != null) ...[
                        IkonSeluler(ikon, ukuran: 16, warna: warna),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Text(
                          teksKumulatifHp(nilai),
                          style: HurufSeluler.isi(
                            14,
                            berat: FontWeight.w700,
                            warna: warna,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
