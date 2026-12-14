/// Bagian analisa otomatis di tab Detail (artboard 13 dan 24 sampai 27):
/// tombol minta, kemajuan, hasil, atau penjelasan gagal.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/broker/keadaan_broker.dart' show hariBursaTertinggal;
import '../../core/format/format_angka.dart';
import '../../core/seluler/analisa_otomatis.dart';
import '../../core/swing/teks_swing.dart';
import '../../data/models/permintaan_analisa.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_detail.dart';
import 'data_permintaan_hp.dart';
import 'hasil_analisa_otomatis_hp.dart';
import 'kemajuan_analisa_hp.dart';
import 'komponen_permintaan_hp.dart';
import 'lembar_minta_analisa_hp.dart';

/// Berapa lama hasil atau kegagalan tetap tampil di Detail.
const Duration lamaTampilHasil = Duration(days: 1);

/// Id analisa hasil permintaan yang baru selesai untuk [kode], untuk tanda
/// "Baru"; null bila tidak ada.
String? idAnalisaBaru(WidgetRef ref, String kode) {
  final p = permintaanTerbaru(
    ref.watch(permintaanAnalisaProvider).value ?? const [],
    kode,
  );
  if (p == null || p.status != StatusPermintaan.selesai) return null;
  final umur = ref.watch(waktuSekarangProvider).difference(p.dibuat);
  return umur < lamaTampilHasil ? p.analisaId : null;
}

/// Bagian di Detail, di bawah strip analisa swing.
class PanelMintaAnalisaHp extends ConsumerWidget {
  /// Membuat panel untuk [kode].
  const PanelMintaAnalisaHp({
    required this.kode,
    required this.swing,
    super.key,
  });

  /// Kode saham.
  final String kode;

  /// Analisa terakhir saham ini.
  final SwingDetail? swing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final daftar = ref.watch(permintaanAnalisaProvider);
    final d = daftar.value;
    final p = permintaanTerbaru(d ?? const [], kode);
    final kecil = HurufSeluler.isi(13, warna: WarnaSeluler.teks3);
    const antar = SizedBox(height: BentukSeluler.antarKartu);

    if (p != null && p.aktif) {
      return Column(
        key: ValueKey(p.id),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KartuKemajuanAnalisa(p),
          antar,
          const TombolPil(
            label: 'Sedang berjalan, tunggu hasilnya',
            lebarPenuh: true,
            onTekan: null,
          ),
          const SizedBox(height: 8),
          Text(
            'Tombol nonaktif sampai selesai, supaya satu saham tidak dianalisa '
            'dua kali. Batalkan hanya bisa selagi masih antre.',
            textAlign: TextAlign.center,
            style: kecil,
          ),
        ],
      );
    }

    final sekarang = ref.watch(waktuSekarangProvider);
    final baru = p != null && sekarang.difference(p.dibuat) < lamaTampilHasil;
    final gagal =
        baru &&
        (p.status == StatusPermintaan.gagal ||
            p.status == StatusPermintaan.ditolak);
    final k = gagal ? keteranganGagal(p) : null;
    final penuh =
        d != null && terpakaiHariIni(d, sekarang) >= batasHarianAnalisa;

    final a = swing?.analisa;
    String? terakhir;
    if (a != null) {
      final data = ref.watch(dataDetailProvider(kode)).value?.data;
      final lalu = data == null || data.kode != kode
          ? null
          : hariBursaTertinggal(a.tanggal, data.bar.map((b) => b.tradeDate));
      terakhir =
          'Analisa terakhir ${tanggalPendek(a.tanggal)}'
          '${lalu == null ? '.' : ', ${formatInt(lalu)} hari bursa lalu.'}';
    }
    final keterangan = daftar.hasError && d == null
        ? 'Daftar permintaan gagal dibaca.'
        : penuh
        ? '${formatInt(batasHarianAnalisa)} dari '
              '${formatInt(batasHarianAnalisa)} analisa hari ini terpakai. '
              'Dibuka lagi besok 00.00 WIB.'
        : [?terakhir, 'Hasil biasanya siap $perkiraanAnalisa.'].join(' ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (p != null && k != null) ...[
          KartuSeluler(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TagPermintaan(p, teks: k.tag),
                const SizedBox(height: 10),
                Text(k.judul, style: HurufSeluler.judul(20)),
                const SizedBox(height: 8),
                Text(
                  k.isi,
                  style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
                ),
                if (k.bisaUlang) ...[
                  const SizedBox(height: 12),
                  TombolPil(
                    label: 'Coba lagi',
                    latar: WarnaSeluler.permukaan2,
                    teks: WarnaSeluler.teks,
                    lebarPenuh: true,
                    onTekan: () => bukaLembarMinta(context, kode),
                  ),
                ],
              ],
            ),
          ),
          antar,
        ],
        if (baru && p.status == StatusPermintaan.selesai) HasilAnalisaHp(p),
        if (k == null || !k.bisaUlang) ...[
          TombolPil(
            label: a != null
                ? 'Analisa ulang dengan Claude'
                : 'Minta analisa Claude',
            lebarPenuh: true,
            tinggi: 60,
            onTekan: () => bukaLembarMinta(context, kode),
          ),
          const SizedBox(height: 8),
          Text(keterangan, textAlign: TextAlign.center, style: kecil),
        ],
      ],
    );
  }
}
