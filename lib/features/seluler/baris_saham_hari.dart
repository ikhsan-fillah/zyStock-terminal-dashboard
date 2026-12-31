/// Satu baris saham di Daftar saham: kode, jam harga, garis, harga, persen
/// (MD8, MD9, MU5, MU6). Potret hanya dibaca oleh baris yang dibangun.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/buy_sell/status_siang.dart';
import '../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../core/format/format_angka.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../utama/data_utama.dart';
import 'data_daftar_saham.dart';
import 'data_tab_ihsg.dart';
import 'garis_hari.dart';
import 'grafik_ihsg.dart' show PelukisGaris;
import 'komponen_ihsg.dart';
import 'panel_saring_ihsg.dart' show bukaDetail;

/// Baris keterangan di bawah kode, mode siang (SG8, SG9).
String teksJamBaris(WidgetRef ref, String kode, {required bool pilihan}) {
  final siang = ref.watch(siangProvider);
  final h = siang.harga[kode];
  if (h == null || kunciHari(h.tanggal) != kunciHari(siang.hariIni)) {
    return 'belum ada transaksi';
  }
  if (h.janggal) return 'harga janggal, menunggu penutupan';
  final k = keadaanSaham(
    kode: kode,
    pilihan: pilihan,
    harga: h,
    putaran: siang.putaran,
    status: siang.status,
    sekarang: siang.sekarang,
  );
  return switch (k.jenis) {
    JenisKeadaan.sepi => 'Transaksi terakhir ${k.jam}',
    JenisKeadaan.belumTerambil => '◐ ${k.jam}, belum terambil lagi',
    _ => jamWib(h.waktuHarga),
  };
}

/// Satu baris. [tanda] ditulis sesudah jam, mis. "Watchlist".
class BarisSahamHari extends ConsumerWidget {
  /// Membuat baris.
  const BarisSahamHari(this.kode, {this.tanda, super.key});

  /// Kode saham.
  final String kode;

  /// Keanggotaan daftar lain.
  final String? tanda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jam = ref.watch(jamSiangProvider);
    final double? harga;
    final double? persen;
    final String keterangan;
    final CustomPainter? garis;
    var redup = false;
    if (jam != null) {
      final siang = ref.watch(siangProvider);
      final h = siang.harga[kode];
      final ada =
          h != null && kunciHari(h.tanggal) == kunciHari(siang.hariIni);
      final pilihan = ref.watch(
        kodeWatchlistSayaProvider.select(
          (v) => v.value?.contains(kode) ?? false,
        ),
      );
      harga = ada ? h.harga : null;
      persen = persenSiang(h, siang.hariIni);
      keterangan = teksJamBaris(ref, kode, pilihan: pilihan);
      redup = siang.status == FreshnessStatus.basi;
      final potret = ada
          ? ref.watch(potretSiangProvider(kode)).value ?? const []
          : null;
      garis = potret == null
          ? null
          : PelukisHariIni(
              potret,
              dasar: h!.tutupKemarin,
              warna: ArahHarga.dari(persen)?.warna ?? WarnaSeluler.teks2,
            );
    } else {
      final k = ref.watch(kartuSahamProvider(kode));
      final tanpaAngka =
          k.status == FreshnessStatus.kosong ||
          k.status == FreshnessStatus.dimatikan;
      final acuan = ref.watch(tanggalAcuanProvider);
      harga = k.memuat || tanpaAngka ? null : k.tutup;
      persen = tanpaAngka ? null : k.persen;
      keterangan = acuan == null ? '-' : 'Penutupan ${tanggalSingkat(acuan)}';
      redup = k.status == FreshnessStatus.basi;
      garis = tanpaAngka || k.deret.length < 2
          ? null
          : PelukisGaris(
              k.deret,
              tebal: 1.8,
              warna: ArahHarga.dari(persen)?.warna ?? WarnaSeluler.teks2,
            );
    }
    final baris = [keterangan, ?tanda].join(', ');
    final teksHarga = formatHargaKode(kode, harga);
    final arah = ArahHarga.dari(persen);

    final kiri = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(kode, style: HurufSeluler.judul(20)),
        const SizedBox(height: 4),
        Text(
          baris,
          style: HurufSeluler.isi(
            12,
            berat: FontWeight.w600,
            warna: WarnaSeluler.teks3,
          ),
        ),
      ],
    );
    final kanan = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          teksHarga,
          style: HurufSeluler.isi(
            15,
            berat: FontWeight.w700,
            warna: redup ? WarnaSeluler.teks2 : WarnaSeluler.teks,
          ),
        ),
        const SizedBox(height: 4),
        TeksPerubahan(persen: persen, ukuran: 13),
      ],
    );
    final gambar = SizedBox(
      width: 66,
      height: 36,
      child: garis == null ? null : CustomPaint(painter: garis),
    );

    void buka() => bukaDetail(context, ref, kode);

    return Semantics(
      container: true,
      button: true,
      label: [
        kode,
        'harga $teksHarga',
        if (arah != null) '${arah.kata} ${formatPersen(persen, 2)}',
        baris,
      ].join(', '),
      excludeSemantics: true,
      onTap: buka,
      child: InkWell(
        onTap: buka,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 66),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
            child: teksBesar(context)
                ? Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 16,
                    runSpacing: 6,
                    children: [kiri, gambar, kanan],
                  )
                : Row(
                    children: [
                      Expanded(child: kiri),
                      gambar,
                      Expanded(child: kanan),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
