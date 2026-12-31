/// Harga siang di kepala Detail (ME1) dan kartu Indikator sementara (ME2).
/// Teknikal, Broker, analisa, dan jarak TP/SL tetap memakai penutupan (ME4).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../bersama/data_status.dart';
import '../../core/buy_sell/siang.dart';
import '../../core/buy_sell/teks_siang.dart';
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../utama/chart/data_chart_siang.dart';
import '../utama/data_utama.dart';
import 'data_detail.dart';

/// Harga siang satu saham, atau null bila yang berlaku penutupan.
final hargaKepalaProvider = Provider.family<HargaTampil?, String>((ref, kode) {
  final data = ref.watch(dataDetailProvider(kode)).value?.data;
  if (data == null || data.kosong || data.kode != kode) return null;
  final siang = ref.watch(siangProvider);
  final h = hargaTampil(
    kode: kode,
    pilihan: true,
    tutup: data.bar.last.close,
    ubah: null,
    refDate: ref.watch(kesegaranProvider(kode)).value?.refDate,
    harga: siang.harga[kode],
    putaran: siang.putaran,
    status: siang.status,
    hariIni: siang.hariIni,
    sekarang: siang.sekarang,
    formatHarga: (v) => formatHargaKode(kode, v),
  );
  return h.siang ? h : null;
});

/// ME1. Jam harga dan telatnya; janggal ditambah penutupan.
class KeteranganSiang extends ConsumerWidget {
  const KeteranganSiang({required this.kode, super.key});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = ref.watch(hargaKepalaProvider(kode));
    if (h == null) return const SizedBox.shrink();
    var teks = h.baris;
    if (h.nada == NadaBaris.peringatan) {
      final d = ref.watch(dataDetailProvider(kode)).value?.data;
      final tgl = ref.watch(kesegaranProvider(kode)).value?.refDate;
      if (d != null && !d.kosong && tgl != null) {
        teks =
            '$teks. Penutupan ${tanggalSingkat(tgl)} '
            '${formatHargaKode(kode, d.bar.last.close)}';
      }
    }
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        teks,
        key: const Key('keterangan-siang'),
        style: HurufSeluler.isi(
          13,
          warna: h.nada == NadaBaris.biasa
              ? WarnaSeluler.teks2
              : WarnaSeluler.kunyit,
        ),
      ),
    );
  }
}

/// Status di kepala: status harga siang bila yang tampil harga siang.
class StatusKepala extends ConsumerWidget {
  const StatusKepala({required this.kode, required this.penutupan, super.key});

  final String kode;
  final FreshnessStatus penutupan;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TagStatus(
    ref.watch(hargaKepalaProvider(kode)) == null
        ? penutupan
        : ref.watch(siangProvider.select((s) => s.status)),
  );
}

/// Satu baris kartu: nama, keterangan, nilai siang, dan nilai penutupan.
typedef BarisIndikatorSiang = ({
  String nama,
  String ket,
  String nilai,
  String penutupan,
});

/// ME2. Baris kartu dari bar termasuk hari ini dan bar penutupan.
List<BarisIndikatorSiang> barisIndikatorSiang(
  String kode,
  LapisanSiang lapis,
) {
  final s = indikatorSiang(lapis.data.bar);
  final t = indikatorSiang(lapis.penutupan.bar);
  String satu(double? v) => v == null ? teksKosong : formatDesimal(v, 1);
  String harga(double? v) => v == null ? teksKosong : formatHargaKode(kode, v);
  final rsi = s.rsi14, k = s.stochK, d = s.stochD;
  final kini = lapis.data.bar.lastOrNull?.close;
  final jarak = kini == null || s.ma20 == null || s.ma20 == 0
      ? null
      : (kini - s.ma20!) / s.ma20! * 100;
  String lot(int? v) => v == null ? teksKosong : formatInt(v ~/ 100);
  return [
    (
      nama: 'RSI 14',
      ket: rsi == null
          ? teksKosong
          : rsi > 70
          ? 'di atas 70'
          : rsi < 30
          ? 'di bawah 30'
          : 'di antara 30 dan 70',
      nilai: satu(rsi),
      penutupan: satu(t.rsi14),
    ),
    (
      nama: 'Stoch RSI',
      ket: k == null || d == null
          ? teksKosong
          : '%K ${k >= d ? 'di atas' : 'di bawah'} %D ${satu(d)}',
      nilai: satu(k),
      penutupan: satu(t.stochK),
    ),
    (
      nama: 'MACD',
      ket: s.macd == null || s.sinyal == null
          ? teksKosong
          : '${s.macd! >= s.sinyal! ? 'di atas' : 'di bawah'} '
                'sinyal ${satu(s.sinyal)}',
      nilai: satu(s.macd),
      penutupan: satu(t.macd),
    ),
    (
      nama: 'MA20',
      ket: jarak == null
          ? teksKosong
          : 'harga ${formatPersen(jarak, 1)} dari MA20',
      nilai: harga(s.ma20),
      penutupan: harga(t.ma20),
    ),
    // IHSG tidak sampai ke sini (ME5). Volume tersimpan dalam lembar.
    (
      nama: 'Volume, lot',
      ket: 'hari belum penuh',
      nilai: lot(lapis.data.bar.lastOrNull?.volume),
      penutupan: lot(lapis.penutupan.bar.lastOrNull?.volume),
    ),
  ];
}

class PanelIndikatorSiangHp extends ConsumerWidget {
  const PanelIndikatorSiangHp({required this.kode, super.key});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isIndeks(kode)) return const SizedBox.shrink(); // ME5
    final h = ref.watch(hargaKepalaProvider(kode));
    if (h == null) return const SizedBox.shrink();
    final lapis = ref.watch(dataChartSiangProvider(kode)).value;
    if (lapis == null || !lapis.adaHariIni || lapis.data.kode != kode) {
      return const SizedBox.shrink();
    }
    final jam = ref.watch(hargaSiangProvider(kode))?.waktuHarga;
    final baris = barisIndikatorSiang(kode, lapis);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JudulSementara(
          'Indikator',
          jam == null ? null : 'sementara, harga ${jamWib(jam)}',
        ),
        const SizedBox(height: 8),
        KartuSeluler(
          isi: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              for (final (i, b) in baris.indexed) ...[
                if (i > 0)
                  const Divider(height: 1, color: WarnaSeluler.garis),
                MergeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                b.nama,
                                style: HurufSeluler.isi(
                                  15,
                                  berat: FontWeight.w700,
                                ),
                              ),
                              Text(
                                b.ket,
                                style: HurufSeluler.isi(
                                  13,
                                  warna: WarnaSeluler.teks3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(b.nilai, style: HurufSeluler.judul(20)),
                            Text(
                              'penutupan ${b.penutupan}',
                              style: HurufSeluler.isi(
                                13,
                                warna: WarnaSeluler.teks3,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Judul bagian dengan cap "sementara, harga HH.MM" bila ada.
class JudulSementara extends StatelessWidget {
  const JudulSementara(this.judul, this.cap, {super.key});

  final String judul;
  final String? cap;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 8,
    runSpacing: 4,
    children: [
      Semantics(
        header: true,
        child: Text(judul, style: HurufSeluler.judul(24)),
      ),
      if (cap != null)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            border: Border.all(color: WarnaSeluler.teks3),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            cap!,
            style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2),
          ),
        ),
    ],
  );
}
