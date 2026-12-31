/// Dua petak di tab IHSG (MI4 sampai MI6): Watchlist bergerak 3% dan BUY SELL
/// Watchlist. Hitungannya dari [sahamBergerak] dan calon server.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/calon.dart';
import '../../core/buy_sell/tabel_peluang.dart' show SisiTitik;
import '../../core/pemindai/saham_bergerak.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/catatan_maju.dart' show LingkupDaftar;
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../buy_sell/data_calon.dart';
import '../utama/data_utama.dart';
import 'data_daftar_saham.dart';
import 'data_tab_ihsg.dart';
import 'komponen_ihsg.dart';
import 'panel_pasar_siang.dart' show IkonArahSembunyi;
import 'rute_seluler.dart';

/// Jumlah per sisi; null = "-".
typedef PasanganPetak = ({int? naik, int? turun});

/// MI4. Saham Watchlist yang bergerak 3%: siang dari harga siang, malam dari
/// ubah penutupan; "-" saat dimatikan atau harga hari ini belum ada.
final petakGerakProvider = Provider<PasanganPetak>((ref) {
  const kosong = (naik: null, turun: null);
  final kode = ref.watch(kodeWatchlistSayaProvider).value;
  if (kode == null) return kosong;
  if (ref.watch(jamSiangProvider) != null) {
    final siang = ref.watch(siangProvider);
    final g = sahamBergerak(
      kode: kode,
      harga: siang.harga,
      hariIni: siang.hariIni,
      batas: batasGerakBawaan,
    );
    return (naik: g.naik.sekarang.length, turun: g.turun.sekarang.length);
  }
  if (ref.watch(siangProvider.select((s) => s.status)) ==
          FreshnessStatus.dimatikan ||
      ref.watch(tanpaHargaHariIniProvider)) {
    return kosong;
  }
  final butir = butirKode(ref, kode);
  if (butir.every((b) => b.persen == null)) return kosong;
  int hitung(int arah) => butir
      .where(
        (b) => b.persen != null && b.persen! * arah >= batasGerakBawaan - 1e-9,
      )
      .length;
  return (naik: hitung(1), turun: hitung(-1));
});

/// MI5. Calon BUY dan SELL tadi malam atas Watchlist.
final petakCalonProvider = Provider<PasanganPetak>((ref) {
  const kosong = (naik: null, turun: null);
  final calon = ref.watch(calonHarianProvider);
  final malam = ref.watch(malamCatatanProvider);
  final kode = ref.watch(kodeWatchlistSayaProvider).value?.toSet();
  if (calon.hasError ||
      malam.hasError ||
      calon.value == null ||
      malam.value == null ||
      kode == null) {
    return kosong;
  }
  var buy = 0, sell = 0;
  for (final c in calon.value!) {
    if (!dalamLingkup(
      LingkupDaftar.watchlist,
      pilihan: kode.contains(c.kode),
      broker: false,
      nilai: c.nilai,
    )) {
      continue;
    }
    c.sisi == SisiTitik.buy ? buy++ : sell++;
  }
  return (naik: buy, turun: sell);
});

/// Dua petak berdampingan.
class BagianPetakSinyal extends ConsumerWidget {
  /// Membuat bagian.
  const BagianPetakSinyal({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gerak = ref.watch(petakGerakProvider);
    final calon = ref.watch(petakCalonProvider);
    final siang = ref.watch(jamSiangProvider) != null;
    final tanpaHarga = ref.watch(tanpaHargaHariIniProvider);
    final acuan = ref.watch(tanggalAcuanProvider);
    final total = calon.naik == null ? null : calon.naik! + calon.turun!;
    final pagi = siang || tanpaHarga;

    return DuaKolom(
      kiri: _Petak(
        judul: 'Watchlist bergerak $batasGerakBawaan%',
        latar: WarnaSeluler.kunyit,
        tinta: WarnaSeluler.dasar,
        isi: _Pasangan(gerak, warna: WarnaSeluler.dasar),
        keterangan: siang || acuan == null || gerak.naik == null
            ? null
            : 'penutupan ${tanggalSingkat(acuan)}',
        label:
            'Watchlist bergerak $batasGerakBawaan%: ${gerak.naik ?? '-'} naik, '
            '${gerak.turun ?? '-'} turun',
        onTekan: () => context.go(rutBergerakSeluler),
      ),
      kanan: _Petak(
        judul: 'BUY SELL Watchlist',
        latar: pagi ? WarnaSeluler.lavender : WarnaSeluler.permukaan,
        tinta: pagi ? WarnaSeluler.dasar : WarnaSeluler.teks,
        isi: pagi
            ? Text(
                '${total ?? '-'}',
                style: HurufSeluler.judul(40, warna: WarnaSeluler.dasar),
              )
            : _Pasangan(calon),
        keterangan: siang
            ? 'calon tadi malam'
            : tanpaHarga
            ? 'calon dari penutupan'
            : '${total ?? '-'} calon malam ini',
        label:
            'BUY SELL Watchlist: ${calon.naik ?? '-'} BUY, '
            '${calon.turun ?? '-'} SELL',
        onTekan: () => context.go(rutBuySellSeluler),
      ),
    );
  }
}

class _Pasangan extends StatelessWidget {
  const _Pasangan(this.nilai, {this.warna});

  final PasanganPetak nilai;
  final Color? warna;

  @override
  Widget build(BuildContext context) {
    Widget satu(ArahHarga a, int? n) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IkonArahSembunyi(a, ukuran: 24, warna: warna),
        const SizedBox(width: 6),
        Text(
          '${n ?? '-'}',
          style: HurufSeluler.judul(32, warna: warna ?? a.warna),
        ),
      ],
    );
    return Wrap(
      spacing: 14,
      runSpacing: 4,
      children: [
        satu(ArahHarga.naik, nilai.naik),
        satu(ArahHarga.turun, nilai.turun),
      ],
    );
  }
}

class _Petak extends StatelessWidget {
  const _Petak({
    required this.judul,
    required this.latar,
    required this.tinta,
    required this.isi,
    required this.label,
    required this.onTekan,
    this.keterangan,
  });

  final String judul;
  final Color latar;
  final Color tinta;
  final Widget isi;
  final String label;
  final VoidCallback onTekan;
  final String? keterangan;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: [label, ?keterangan].join(', '),
    excludeSemantics: true,
    onTap: onTekan,
    child: Material(
      color: latar,
      borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTekan,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 156),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        judul,
                        style: HurufSeluler.isi(
                          15,
                          berat: FontWeight.w700,
                          warna: tinta,
                        ),
                      ),
                    ),
                    Text(
                      '›',
                      style: HurufSeluler.judul(22, warna: tinta),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    isi,
                    if (keterangan != null)
                      Text(
                        keterangan!,
                        style: HurufSeluler.isi(
                          12,
                          berat: FontWeight.w700,
                          warna: tinta,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
