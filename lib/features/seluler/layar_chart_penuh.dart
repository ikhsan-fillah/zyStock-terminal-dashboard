/// Chart layar penuh (artboard 8). Orientasi tidak dikunci: miring memakai
/// kolom angka di kiri, tegak menaruhnya di atas.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/detail_saham.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../utama/chart/data_chart.dart';
import '../detail/buy_sell/data_buy_sell.dart' hide JendelaChart;
import 'data_detail.dart';
import 'grafik_candle.dart';
import 'tanda_chart.dart';
import 'kartu_chart.dart';
import 'komponen_ihsg.dart';
import 'rute_seluler.dart';

/// Pilihan rentang layar penuh: label dan banyak candle.
const List<(String, int)> rentangPenuhHp = [
  ('30H', 30),
  ('60H', 60),
  ('90H', 90),
  ('120H', 120),
  ('1T', 250),
];

/// Ringkasan chart untuk pembaca layar.
String labelChart(DataChart d) {
  final i = d.jumlah - 1;
  final t = d.kosong ? null : d.bar[i].tradeDate;
  return ringkasanPembacaLayar(
    label: labelKode(d.kode),
    harga: formatHargaKode(d.kode, d.kosong ? null : d.bar[i].close),
    persen: d.kosong ? null : d.perubahanPersen(i),
    tanggal: t == null ? teksKosong : '${t.day} ${namaBulanSingkat(t.month)}',
  );
}

/// Layar penuh chart saham terpilih.
class LayarChartPenuh extends ConsumerWidget {
  /// Membuat layar.
  const LayarChartPenuh({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final panjang = ref.watch(dataChartHpProvider(kode)).value;
    final hasil = panjang?.data.kode == kode ? panjang : null;
    final swing = ref.watch(swingDetailProvider(kode));
    final konfig = ref.watch(konfigDetailProvider);
    final jendela = ref.watch(jendelaPenuhProvider);
    final data = hasil?.data;
    final zona = teksZonaEntry(swing);
    final gayaZona = HurufSeluler.isi(13, berat: FontWeight.w700);

    final tutup = TombolBulat(
      ikon: JenisIkon.silang,
      label: 'Tutup chart layar penuh',
      onTekan: () =>
          context.canPop() ? context.pop() : context.go(rutDetailSeluler),
    );
    final nama = Text(labelKode(kode), style: HurufSeluler.judul(28));
    final tombol = [
        for (final (label, lebar) in rentangPenuhHp)
          TombolIndikator(
            label: label,
            nyala: jendela.lebar == lebar && jendela.geser == 0,
            onTekan: () => ref
                .read(jendelaPenuhProvider.notifier)
                .atur(JendelaChart(lebar: lebar)),
          ),
        // MC1: delapan tombol yang sama dengan kartu.
        for (final (nama, nyala, baru) in tombolIndikatorHp(konfig))
          TombolIndikator(
            label: nama,
            nyala: nyala,
            onTekan: () =>
                ref.read(konfigDetailProvider.notifier).atur(baru),
          ),
      if (!isIndeks(kode))
        TombolIndikator(
          label: 'Tanda',
          nyala: ref.watch(pilihanTandaProvider) != PilihanTanda.mati,
          onTekan: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: WarnaSeluler.permukaan,
            builder: (context) => const SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: PilihanTandaHp(),
              ),
            ),
          ),
        ),
    ];
    // Satu baris yang digeser ke samping, supaya chart tetap tinggi.
    final kontrol = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (i, t) in tombol.indexed) ...[
            if (i > 0) const SizedBox(width: 6),
            t,
          ],
        ],
      ),
    );
    final chart = hasil == null || data!.kosong
        ? const Center(child: KartuKeadaan('Belum ada data harga.'))
        : GrafikCandle(
            hasil: hasil,
            label: labelChart(data),
            swing: swing,
            penuh: true,
          );

    // MT6. Strip di bawah chart; bisa digulir bila layar pendek.
    final strip = data == null
        ? const SizedBox.shrink()
        : ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 150),
            child: SingleChildScrollView(child: StripTandaHp(data)),
          );

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(BentukSeluler.tepi),
          child: LayoutBuilder(
            builder: (context, batas) {
              if (batas.maxWidth > batas.maxHeight) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: teksBesar(context) ? 150 : 112,
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            tutup,
                            const SizedBox(height: 10),
                            FittedBox(child: nama),
                            const SizedBox(height: 8),
                            if (data != null)
                              OhlcDetail(data, tegak: true, penuh: true),
                            if (zona != null) ...[
                              const SizedBox(height: 8),
                              Text(zona, style: gayaZona),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          kontrol,
                          const SizedBox(height: 8),
                          Expanded(child: chart),
                          strip,
                        ],
                      ),
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      tutup,
                      const SizedBox(width: 12),
                      Flexible(child: nama),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (data != null) OhlcDetail(data, penuh: true),
                  if (zona != null) Text(zona, style: gayaZona),
                  const SizedBox(height: 8),
                  kontrol,
                  const SizedBox(height: 8),
                  Expanded(
                    child: ColoredBox(color: WarnaSeluler.dasar, child: chart),
                  ),
                  strip,
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
