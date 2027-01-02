import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../bersama/saham_terpilih.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/chart/zoom_chart.dart' show PengaturanZoom, zoomDetail;
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/format/perubahan.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart';
import '../../core/watchlist/riwayat.dart';
import '../../data/models/freshness_row.dart';
import '../../data/models/price_bar.dart';
import '../../ui/komponen/zy_change_text.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../watchlist/belum_ada_riwayat.dart';
import '../watchlist/data_watchlist.dart';
import 'chart/baris_detail.dart';
import 'chart/chart_harga.dart';
import 'chart/data_chart_siang.dart';
import 'chart/scene_chart.dart';
import 'data_utama.dart';
import 'ringkasan_harga.dart';

/// Tinggi gambar chart Detail: baris 1 (559) dikurangi garis panel, toolbar,
/// dan baris nilai (DD60).
const double tinggiChartDetail = 494;

/// Panel chart halaman Detail: toolbar satu baris (DD63), nilai O H L C,
/// volume, dan MA satu baris (DD64), lalu chart candlestick dengan volume,
/// Stoch RSI, dan MACD ([ChartHarga]). Kode dan harga ada di bar saham.
class PanelChart extends ConsumerWidget {
  /// Membuat panel chart.
  const PanelChart({
    this.tinggiChart = tinggiChartDetail,
    this.denganBollinger = false,
    this.denganZoom = false,
    this.tombolAwal = const SizedBox.shrink(),
    this.tombolAkhir = const SizedBox.shrink(),
    this.selisihLebarPenuh = 0,
    this.pengaturanZoom = zoomDetail,
    this.denganSrFibo = true,
    this.denganMacd = true,
    this.tagHarga,
    this.denganJenuh = false,
    this.denganSiang = false,
    this.barisTanda,
    this.lapisan,
    super.key,
  });

  /// JB15. Tag jenuh bawah di samping nilai harga; hasil null = tanpa tag.
  final Widget? Function(WidgetRef ref, String kode)? tagHarga;

  /// JB14. Garis support dan penanda jenuh bawah di chart.
  final bool denganJenuh;

  /// LB3. Baris di bawah toolbar.
  final Widget? barisTanda;

  /// Widget di atas grafik.
  final Widget Function(String kode, SceneChart scene)? lapisan;

  /// SG10. Bar hari ini dari harga siang.
  final bool denganSiang;

  /// Chip dan batas zoom.
  final PengaturanZoom pengaturanZoom;

  /// Tombol S/R, Fibo, dan Gap tersedia.
  final bool denganSrFibo;

  /// Tombol MACD tersedia.
  final bool denganMacd;

  /// Tombol ujung kiri toolbar (buka-tutup panel saham).
  final Widget tombolAwal;

  /// Tombol ujung kanan toolbar (Perbesar atau Kecilkan).
  final Widget tombolAkhir;

  /// Lebar plot yang hilang karena panel saham terbuka (0 = tertutup).
  final double selisihLebarPenuh;

  /// Tinggi area gambar chart.
  final double tinggiChart;

  /// Apakah Bollinger tersedia.
  final bool denganBollinger;

  /// Chip 30H sampai 120H, zoom scroll, tombol S/R dan Fibo.
  final bool denganZoom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final bar = ref.watch(barUtamaProvider(kode));
    final segar = ref.watch(kesegaranProvider(kode));
    final nama = labelKode(kode);
    final backfill =
        !isIndeks(kode) &&
        ref.watch(statusRiwayatProvider(kode)) == StatusRiwayat.backfill;
    final tag = tagHarga?.call(ref, kode);
    // LB8. Baris harga di atas chart mengikuti bar hari ini.
    final lapisan = denganSiang
        ? ref.watch(dataChartSiangProvider(kode)).value
        : null;
    final hariIni = lapisan?.adaHariIni ?? false;
    final daftarBar = hariIni ? lapisan!.data.bar : bar.value;
    final ref28 = segar.value?.refDate;
    final belumTransaksi =
        denganSiang &&
        !hariIni &&
        ref28 != null &&
        ref.watch(
          siangProvider.select(
            (s) =>
                (s.status == FreshnessStatus.segar ||
                    s.status == FreshnessStatus.sebagian ||
                    s.status == FreshnessStatus.basi) &&
                s.harga[kode] == null &&
                kunciHari(ref28) < kunciHari(s.hariIni),
          ),
        );
    final teksSiang = belumTransaksi
        ? '${tanggalSingkat(ref28)}. Hari ini belum ada transaksi.'
        : null;
    final info = backfill
        ? const _InfoSementara('Riwayat harga belum cukup')
        : bar.when(
            loading: () => const _InfoSementara('Memuat harga…'),
            error: (_, _) => const _InfoSementara(
              'Harga gagal dibaca',
              tag: ZyTag(ZyTagVarian.gagal, label: 'HARGA GAGAL DIMUAT'),
            ),
            data: (daftar) => JudulHarga(
              kode: kode,
              bar: hariIni ? lapisan!.data.bar : daftar,
              belumTutup: hariIni,
              teksPengganti: teksSiang,
              kesegaran: segar.value,
              tag: tag,
            ),
          );

    return ZyPanel(
      judul: 'Chart · $nama',
      tanpaKepala: true,
      padding: EdgeInsets.zero,
      child: backfill
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ToolbarDetailChart(awal: tombolAwal, akhir: tombolAkhir),
                ?barisTanda,
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 10, 4),
                  child: info,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: BelumAdaRiwayat(kode: kode),
                ),
              ],
            )
          : ChartHarga(
              kode: kode,
              tinggi: tinggiChart,
              denganBollinger: denganBollinger,
              denganZoom: denganZoom,
              selisihLebarPenuh: selisihLebarPenuh,
              pengaturanZoom: pengaturanZoom,
              denganSrFibo: denganSrFibo,
              denganMacd: denganMacd,
              denganJenuh: denganJenuh,
              denganSiang: denganSiang,
              lapisan: this.lapisan == null
                  ? null
                  : (s) => this.lapisan!(kode, s),
              simpanTampilan: true, // DD40
              detail: BarisChartDetail(
                awal: tombolAwal,
                akhir: tombolAkhir,
                info: info,
                teksNilai:
                    teksSiang ??
                    (daftarBar == null
                        ? ''
                        : JudulHarga.teksNilai(kode, daftarBar)),
                lebarTambahan: tag == null ? 0 : 120,
                barisTanda: barisTanda,
              ),
            ),
    );
  }
}

class _InfoSementara extends StatelessWidget {
  const _InfoSementara(this.teks, {this.tag});

  final String teks;
  final Widget? tag;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 10,
    runSpacing: 4,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(teks, style: ZyText.isiTabel.copyWith(color: ZyColors.dim)),
      ?tag,
    ],
  );
}

/// Nilai harga di atas chart: B T R P Vol bar terakhir, tag jenuh bawah, tag
/// kesegaran, dan sumber. Data kosong ditulis "-", bukan 0. Kode, harga, dan
/// perubahan tampil di bar saham; di sini hanya untuk pembaca layar.
class JudulHarga extends StatelessWidget {
  /// Membuat baris dari [bar] (terlama dulu) dan baris [kesegaran] (boleh
  /// null).
  const JudulHarga({
    required this.kode,
    required this.bar,
    this.kesegaran,
    this.tag,
    this.belumTutup = false,
    this.teksPengganti,
    super.key,
  });

  /// Bar terakhir adalah hari ini yang belum tutup.
  final bool belumTutup;

  /// LB8. Pengganti baris B T R P.
  final String? teksPengganti;

  /// JB15. Tag kondisi jenuh bawah.
  final Widget? tag;

  /// Kode saham atau `^JKSE`.
  final String kode;

  /// Bar harian, terlama dulu.
  final List<PriceBar> bar;

  /// Baris `v_price_freshness`, null bila tidak ada.
  final FreshnessRow? kesegaran;

  /// "B 5.950 T 6.050 R 5.950 P 5.950  Vol 970.359 lot" bar terakhir.
  static String teksNilai(String kode, List<PriceBar> bar) {
    final b = RingkasanHarga.dariBar(kode, bar)?.terakhir;
    return 'B ${formatHargaKode(kode, b?.open)} '
        'T ${formatHargaKode(kode, b?.high)} '
        'R ${formatHargaKode(kode, b?.low)} '
        'P ${formatHargaKode(kode, b?.close)}  '
        'Vol ${formatVolumeLot(kode, b?.volume)} lot';
  }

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
    final nilai = Text(
      teksPengganti ?? teksNilai(kode, bar),
      maxLines: 1,
      softWrap: false,
      style: ZyText.angkaKecil.copyWith(color: ZyColors.textBright),
    );
    final tagStatus = status == null
        ? null
        : ZyStatusTag(
            status,
            label: labelTagHarga(
              status,
              hariTertinggal: kesegaran?.hariBursaTertinggal,
            ),
          );
    final segar = status == FreshnessStatus.segar;

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label:
          '$nama, harga $harga, ${arah.kata}${besaran == null ? '' : ' $besaran'}',
      child: Wrap(
        spacing: 10,
        // Item yang turun baris harus seluruhnya di luar tinggi baris nilai.
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          ?tag,
          // Bukan segar: tag di depan supaya tidak tersingkir di lebar sempit.
          if (!segar) ?tagStatus,
          nilai,
          if (segar) ?tagStatus,
          Text(
            '${_kapital(terakhir?.source)} · '
            '${formatTanggal(terakhir?.tradeDate)} · '
            '${belumTutup ? 'belum tutup' : 'EOD'}',
            style: ZyText.catatan,
          ),
        ],
      ),
    );
  }
}
