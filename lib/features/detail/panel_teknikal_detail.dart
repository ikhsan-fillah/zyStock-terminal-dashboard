import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../bersama/saham_terpilih.dart';
import '../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/indikator/sr_fibo.dart';
import '../../core/pemindai/sinyal.dart';
import '../../core/status/freshness_status.dart';
import '../../core/teknikal/ringkasan_teknikal.dart';
import '../../ui/komponen/zy_change_text.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../ihsg/data_pemindai.dart' show sinyalSahamProvider;
import '../ihsg/panel_pemindai.dart' show TagSinyal;
import '../utama/chart/data_chart.dart';
import '../utama/chart/data_chart_siang.dart';
import '../utama/chart/tooltip_chart.dart' show teksPerubahan;
import '../utama/data_utama.dart';
import '../utama/teknikal/data_teknikal.dart';
import '../utama/teknikal/format_teknikal.dart';
import '../utama/teknikal/panel_teknikal.dart';

/// Tinggi baris komponen skor dan baris indikator (DD65).
const double _tinggiKomponen = 22;
const double _tinggiIndikator = 33;

/// Isi tab Teknikal panel kanan (DD65): tag sinyal (dari server, K3), komponen
/// skor dua kolom, lalu sepuluh indikator. Indikator memakai
/// [RingkasanTeknikal] yang sama dengan chart (bar dan fungsi yang sama).
/// Keadaan memuat, galat, kosong, dan basi (diredupkan) tetap ada; riwayat
/// kurang ditulis "-" dengan keterangan "butuh N bar". Bingkai dan tag status
/// harga milik panel kanan.
class PanelTeknikalDetail extends ConsumerWidget {
  /// Membuat isi untuk saham terpilih.
  const PanelTeknikalDetail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final nama = labelKode(kode);
    final hasil = ref.watch(teknikalProvider(kode));
    final kesegaran = ref.watch(kesegaranProvider(kode)).value;
    final status = kesegaran?.statusPanel;
    // LB8, HS13d. Indikator memakai bar hari ini bila ada.
    final lapisan = ref.watch(dataChartSiangProvider(kode)).value;
    final hariIni = lapisan?.adaHariIni ?? false;
    final waktu = ref.watch(hargaSiangProvider(kode))?.waktuHarga;
    final refDate = kesegaran?.refDate;
    final dariPenutupan = refDate == null
        ? null
        : 'dari penutupan ${tanggalSingkat(refDate)}';

    return hasil.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(14),
        child: Text('Menghitung…', style: ZyText.catatan),
      ),
      error: (_, _) => const Padding(
        padding: EdgeInsets.all(8),
        child: ZyEmptyState(
          judul: 'Teknikal gagal dihitung',
          penjelasan:
              'Harga harian tidak bisa dibaca, jadi indikator tidak bisa '
              'dihitung.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
      ),
      data: (tutupan) {
        final h = hariIni
            ? hitungTeknikalDariBar(kode, lapisan!.data.bar)
            : tutupan;
        if (h == null) {
          return Padding(
            padding: const EdgeInsets.all(8),
            child: ZyEmptyState(
              judul: 'Teknikal $nama belum tersedia',
              penjelasan:
                  'Belum ada bar harga lengkap untuk $nama. Aplikasi tidak '
                  'menebak angka yang belum ada.',
              status: FreshnessStatus.kosong,
            ),
          );
        }
        final r = h.ringkasan;
        final penutupan = ref.watch(dataChartProvider(kode)).value;
        final d = hariIni ? lapisan!.data : penutupan;
        // Support dan resist tetap dari penutupan.
        final dasar = hariIni ? lapisan!.penutupan : penutupan;
        final sr = dasar == null || dasar.kosong
            ? null
            : hitungSupportResist(
                [for (final b in dasar.bar) b.high!],
                [for (final b in dasar.bar) b.low!],
                dasar.bar.last.close,
              );
        final baris = <(String, SelTeknikal)>[
          (hariIni ? 'Harga vs MA20' : 'Tutup vs MA20', selTutupVsMa20(r)),
          ('MA20 / MA50', _selNilaiMa(kode, r)),
          (
            'Stoch RSI %K / %D',
            selStochRsi(d?.stochK.lastOrNull, d?.stochD.lastOrNull),
          ),
          ('MACD / sinyal', selMacdSinyal(r)),
          ('Histogram', selHistogram(r)),
          ('Bollinger %B', selPersenB(r)),
          ('ATR 14', selAtr(kode, r)),
          if (hariIni)
            ('Volume, hari belum penuh', _selVolumeBelumPenuh(r))
          else
            ('Volume vs rata-rata 20 hari', selVolume(r)),
          (
            'Support terdekat (pivot)',
            _selLevel(kode, sr?.support, ZyColors.supportSr),
          ),
          (
            'Resist terdekat (pivot)',
            _selLevel(kode, sr?.resist, ZyColors.resistSr),
          ),
        ];
        final l = h.lonjakan;
        final isi = Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Sinyal(
                sinyal: ref.watch(sinyalSahamProvider(kode)),
                keterangan: dariPenutupan ?? 'belum di-backtest',
              ),
              SizedBox(
                height: 36,
                child: Row(
                  children: [
                    const Text('Indikator', style: ZyText.judulPanel),
                    const Spacer(),
                    if (hariIni && waktu != null)
                      Text('sementara ${jamWib(waktu)}', style: ZyText.catatan)
                    else if (dariPenutupan != null)
                      Text(dariPenutupan, style: ZyText.catatan),
                  ],
                ),
              ),
              for (final (label, sel) in baris)
                BarisTeknikal(
                  label: label,
                  sel: sel,
                  ringkas: true,
                  tinggi: _tinggiIndikator,
                ),
            ],
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            status == FreshnessStatus.basi
                ? Opacity(opacity: 0.6, child: isi)
                : isi,
            if (l != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                child: Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const ZyTag(
                      ZyTagVarian.sebagian,
                      label: 'CEK AKSI KORPORASI',
                    ),
                    Text(
                      'Tutup ${teksPerubahan(ZyArah.dari(l.persen), double.parse(l.persen.toStringAsFixed(2)))} '
                      'pada ${formatTanggal(h.tanggalLonjakan)}',
                      style: ZyText.catatan,
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// "5.935 / 5.557": nilai MA20 dan MA50; warna dan kata menurut letak MA20
/// terhadap MA50.
SelTeknikal _selNilaiMa(String kode, RingkasanTeknikal? r) {
  final arah = selMa20VsMa50(r);
  final pendek = r?.ma20;
  final panjang = r?.ma50;
  if (pendek == null || panjang == null) return arah;
  return SelTeknikal(
    teks:
        '${formatHargaKode(kode, pendek)} / ${formatHargaKode(kode, panjang)}',
    arah: arah.arah,
    kata: arah.kata,
    warna: arah.warna,
  );
}

/// HS13d. Volume hari ini belum penuh: angkanya saja, tanpa kata atas atau
/// bawah rata-rata.
SelTeknikal _selVolumeBelumPenuh(RingkasanTeknikal? r) {
  final s = selVolume(r);
  return r?.volumeRasio == null ? s : SelTeknikal(teks: s.teks);
}

/// Level pivot terdekat: "5.575 ×4" (harga dan jumlah sentuhan).
SelTeknikal _selLevel(String kode, List<LevelSr>? level, Color warna) {
  if (level == null) return const SelTeknikal.kosong('butuh riwayat bar');
  if (level.isEmpty) return const SelTeknikal.kosong();
  return SelTeknikal(
    teks:
        '${formatHargaKode(kode, level.first.harga)} ×${level.first.sentuhan}',
    warna: warna,
  );
}

/// Judul "Sinyal", tag, dan komponen skor dua kolom. Komponen yang tidak ada
/// ditulis "-"; nilai nol sungguhan ditulis "0".
class _Sinyal extends StatelessWidget {
  const _Sinyal({required this.sinyal, required this.keterangan});

  final SinyalSaham? sinyal;
  final String keterangan;

  @override
  Widget build(BuildContext context) {
    final s = sinyal;
    final komponen = <(String, int?)>[
      ('Harga vs MA20', s?.c20),
      ('MA20 vs MA50', s?.m2050),
      ('Stoch RSI', s?.kd),
      ('MACD vs sinyal', s?.ms),
      ('MACD vs 0', s?.m0),
      ('Volume', s?.vc),
      ('Big player', s?.cb),
      ('Ritel', s?.cr),
    ];
    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 20,
            child: Row(
              children: [
                const Text('Sinyal', style: ZyText.judulPanel),
                const SizedBox(width: 10),
                Flexible(child: TagSinyal(sinyal: s)),
                const Spacer(),
                Tooltip(
                  message: 'Aturan sinyal belum di-backtest.',
                  child: Text(keterangan, style: ZyText.catatan),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < komponen.length; i += 2)
            SizedBox(
              height: _tinggiKomponen,
              child: Row(
                children: [
                  Expanded(child: _Komponen(komponen[i])),
                  const SizedBox(width: 22),
                  Expanded(child: _Komponen(komponen[i + 1])),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Komponen extends StatelessWidget {
  const _Komponen(this.isi);

  final (String, int?) isi;

  @override
  Widget build(BuildContext context) {
    final (nama, nilai) = isi;
    final (teks, warna) = switch (nilai) {
      null => (teksKosong, ZyColors.dim),
      0 => ('0', ZyColors.textBright),
      > 0 => ('▲ +$nilai', ZyColors.up),
      _ => ('▼ −${nilai.abs()}', ZyColors.down),
    };
    return Semantics(
      container: true,
      label: '$nama: ${nilai == null ? 'tidak ada data' : teks}',
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            child: Text(
              nama,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
            ),
          ),
          Text(teks, style: ZyText.isiTabelAngka.copyWith(color: warna)),
        ],
      ),
    );
  }
}
