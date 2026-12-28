import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/format/perubahan.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/sumber_status.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/freshness_row.dart';
import '../../data/models/price_bar.dart';
import '../../ui/komponen/zy_change_text.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../../core/watchlist/riwayat.dart';
import '../../bersama/saham_terpilih.dart';
import '../watchlist/belum_ada_riwayat.dart';
import '../watchlist/data_watchlist.dart';
import '../../core/chart/zoom_chart.dart' show PengaturanZoom, zoomDetail;
import 'chart/chart_harga.dart';
import 'data_utama.dart';
import 'ringkasan_harga.dart';

/// Tinggi chart di Utama (sama dengan tinggi bawaan [ChartHarga]).
const double tinggiChartUtama = tinggiChart;

/// Panel chart (fleksibel): judul harga saham terpilih (kode, harga tutup,
/// ▲▼ perubahan, B T R P Vol), tag kesegaran, dan chart candlestick dengan
/// MA, volume, RSI, dan MACD ([ChartHarga]).
class PanelChart extends ConsumerWidget {
  /// Membuat panel chart.
  const PanelChart({
    this.tinggiChart = tinggiChartUtama,
    this.denganBollinger = false,
    this.denganZoom = false,
    this.tombolAwalJudul,
    this.selisihLebarPenuh = 0,
    this.kodeTetap,
    this.pengaturanZoom = zoomDetail,
    this.denganSrFibo = true,
    this.denganMacd = true,
    this.aksi,
    this.tagHarga,
    this.denganJenuh = false,
    super.key,
  });

  /// JB15. Tag di samping harga (hanya Detail); hasil null = tanpa tag.
  final Widget? Function(WidgetRef ref, String kode)? tagHarga;

  /// JB14. Garis support dan penanda jenuh bawah di chart (Detail saja).
  final bool denganJenuh;

  /// Tombol di kanan kepala panel (Detail: "Tanya").
  final Widget? aksi;

  /// Kode tetap (tab IHSG: `^JKSE`). Null = saham terpilih.
  final String? kodeTetap;

  /// Chip dan batas zoom.
  final PengaturanZoom pengaturanZoom;

  /// Tombol S/R dan Fibo tersedia.
  final bool denganSrFibo;

  /// Tombol MACD tersedia.
  final bool denganMacd;

  /// Tombol di kiri judul saham (Detail: "< Watchlist").
  final Widget? tombolAwalJudul;

  /// Lebar plot yang hilang karena watchlist Detail terbuka (0 = tertutup).
  final double selisihLebarPenuh;

  /// Tinggi area gambar chart.
  final double tinggiChart;

  /// Apakah Bollinger tersedia (Detail menyalakannya; Utama tidak).
  final bool denganBollinger;

  /// Mode Detail (N3): chip 30H sampai 120H, zoom scroll, tombol S/R dan Fibo.
  final bool denganZoom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final terpilih = ref.watch(sahamTerpilihProvider);
    final String kode = kodeTetap ?? terpilih;
    final bar = ref.watch(barUtamaProvider(kode));
    final segar = ref.watch(kesegaranProvider(kode));
    final nama = labelKode(kode);
    final backfill =
        !isIndeks(kode) &&
        ref.watch(statusRiwayatProvider(kode)) == StatusRiwayat.backfill;

    return ZyPanel(
      judul: 'Chart · $nama',
      // DD14: kodeTetap hanya dipakai halaman IHSG.
      tinggiJudul: kodeTetap == null
          ? ZyPanel.tinggiJudulBawaan
          : ZyPanel.tinggiJudulIhsg,
      aksi: aksi,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BarisJudul(
            tombolAwal: tombolAwalJudul,
            judul: backfill
                ? _JudulSementara(nama: nama, teks: 'Riwayat harga belum cukup')
                : bar.when(
                    loading: () =>
                        _JudulSementara(nama: nama, teks: 'Memuat harga…'),
                    error: (_, _) => _JudulSementara(
                      nama: nama,
                      teks: 'Harga gagal dibaca',
                      tag: const ZyTag(
                        ZyTagVarian.gagal,
                        label: 'HARGA GAGAL DIMUAT',
                      ),
                    ),
                    data: (daftar) => JudulHarga(
                      kode: kode,
                      bar: daftar,
                      kesegaran: segar.value,
                      tag: tagHarga?.call(ref, kode),
                    ),
                  ),
          ),
          const SizedBox(height: 12),
          if (backfill)
            BelumAdaRiwayat(kode: kode)
          else
            ChartHarga(
              kode: kode,
              tinggi: tinggiChart,
              denganBollinger: denganBollinger,
              denganZoom: denganZoom,
              selisihLebarPenuh: selisihLebarPenuh,
              pengaturanZoom: pengaturanZoom,
              denganSrFibo: denganSrFibo,
              denganMacd: denganMacd,
              denganJenuh: denganJenuh,
              simpanTampilan: kodeTetap == null, // DD40
            ),
        ],
      ),
    );
  }
}

/// Baris judul: [tombolAwal] (bila ada) di kiri, lalu [judul].
class _BarisJudul extends StatelessWidget {
  const _BarisJudul({required this.judul, this.tombolAwal});

  final Widget judul;
  final Widget? tombolAwal;

  @override
  Widget build(BuildContext context) {
    if (tombolAwal == null) return judul;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        tombolAwal!,
        const SizedBox(width: 10),
        Expanded(child: judul),
      ],
    );
  }
}

class _JudulSementara extends StatelessWidget {
  const _JudulSementara({required this.nama, required this.teks, this.tag});

  final String nama;
  final String teks;
  final Widget? tag;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(nama, style: ZyText.kodeBesar),
        Text(teks, style: ZyText.isiTabel.copyWith(color: ZyColors.dim)),
        ?tag,
      ],
    );
  }
}

/// Judul harga di atas chart. Data kosong ditulis "-", bukan 0.
class JudulHarga extends StatelessWidget {
  /// Membuat judul dari [bar] (terlama dulu) dan baris [kesegaran] (boleh
  /// null).
  const JudulHarga({
    required this.kode,
    required this.bar,
    this.kesegaran,
    this.tag,
    super.key,
  });

  /// JB15. Tombol kecil sesudah perubahan harga.
  final Widget? tag;

  /// Kode saham atau `^JKSE`.
  final String kode;

  /// Bar harian, terlama dulu.
  final List<PriceBar> bar;

  /// Baris `v_price_freshness`, null bila tidak ada.
  final FreshnessRow? kesegaran;

  /// Lebar terkecil untuk susunan satu baris. USULAN.
  static const double _lebarSatuBaris = 440;

  static String _kapital(String? s) => (s == null || s.isEmpty)
      ? teksKosong
      : '${s[0].toUpperCase()}${s.substring(1)}';

  @override
  Widget build(BuildContext context) {
    final nama = labelKode(kode);
    final r = RingkasanHarga.dariBar(kode, bar);
    final terakhir = r?.terakhir;
    final harga = formatHargaKode(kode, r?.tutup);
    final arah = ZyArah.dari(r?.perubahanTampil);
    final besaran = r?.perubahanTampil == null
        ? null
        : '${formatDesimal(r!.perubahanTampil!.abs(), 2)}%';

    final status = r == null ? FreshnessStatus.kosong : kesegaran?.statusPanel;
    final infoOhlc =
        'B ${formatHargaKode(kode, terakhir?.open)}   '
        'T ${formatHargaKode(kode, terakhir?.high)}   '
        'R ${formatHargaKode(kode, terakhir?.low)}   '
        'P ${formatHargaKode(kode, terakhir?.close)}   '
        'Vol ${formatVolumeLot(kode, terakhir?.volume)} lot';

    // JB15. Tag adalah tombol, jadi tidak boleh ikut disembunyikan dari
    // pembaca layar; teks lain tetap diwakili label.
    Widget diam(Widget w) => tag == null ? w : ExcludeSemantics(child: w);

    return Semantics(
      container: true,
      label:
          '$nama, harga $harga, ${arah.kata}${besaran == null ? '' : ' $besaran'}',
      excludeSemantics: tag == null,
      explicitChildNodes: tag != null,
      // Satu baris: judul dan harga di kiri, kesegaran dan sumber di sudut
      // kanan atas (Ikhsan 23 Nov: jangan dua baris). Kecuali saat sempit.
      child: LayoutBuilder(
        builder: (context, batas) {
          final kiri = Wrap(
            spacing: 14,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              diam(Text(nama, style: ZyText.kodeBesar)),
              diam(Text(harga, style: ZyText.hargaBesar)),
              diam(
                ZyChangeText(
                  arah: arah,
                  besaran: besaran,
                  gaya: ZyText.angkaKunci,
                ),
              ),
              ?tag,
              diam(Text(infoOhlc, style: ZyText.catatan)),
            ],
          );
          final sumber = <Widget>[
            if (status != null)
              ZyStatusTag(
                status,
                label: labelTagHarga(
                  status,
                  hariTertinggal: kesegaran?.hariBursaTertinggal,
                ),
              ),
            Text(
              '${_kapital(terakhir?.source)} · '
              '${formatTanggal(terakhir?.tradeDate)} · EOD',
              style: ZyText.catatan,
            ),
          ];
          // Bagian kanan tidak bisa mengecil: di panel sempit ia turun ke
          // bawah, supaya harga tidak pecah huruf per huruf.
          if (batas.maxWidth < _lebarSatuBaris) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                kiri,
                const SizedBox(height: 4),
                diam(
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: sumber,
                  ),
                ),
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: kiri),
              const SizedBox(width: 12),
              diam(
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: sumber,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
