/// Tanda BUY SELL di chart HP (MT1 sampai MT10). Hitungannya dari provider
/// bersama `data_buy_sell.dart`; HP hanya menyusun letak dan menggambar.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/buy_sell/letak_tanda.dart';
import '../../core/buy_sell/saham_terkuat.dart';
import '../../core/buy_sell/titik_balik.dart';
import '../../core/format/format_angka.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/buy_sell/data_buy_sell.dart' hide JendelaChart;
import '../detail/buy_sell/susunan_tanda.dart';
import '../utama/chart/data_chart.dart';
import '../utama/chart/scene_chart.dart';
import 'rute_seluler.dart';

/// MT6. Sisi area sentuh tanda.
const double sisiSentuhTanda = 44;

/// Satu kotak di chart. [tanda] null berarti label Saham terkuat (MT7).
typedef KotakTandaHp = ({
  Rect kotak,
  int kolom,
  DataTanda? tanda,
  String teks,
  bool atas,
});

/// Tanda dan label untuk [data] menurut pilihan pengguna (MT1, MT2).
typedef IsiTandaHp = ({
  List<DataTanda> tanda,
  List<({DateTime tanggal, LabelTerkuat label})> label,
});

const IsiTandaHp isiTandaKosong = (tanda: [], label: []);

/// Kunci satu tanda; dipakai menandai yang diketuk.
String kunciTanda(DataTanda t) =>
    '${t.sisi.name}-${kunciHari(t.tanggal)}-${t.jenis.name}';

IsiTandaHp isiTandaHp(WidgetRef ref, DataChart data) {
  final kode = data.kode;
  if (data.kosong) return isiTandaKosong;
  switch (ref.watch(pilihanTandaProvider)) {
    case PilihanTanda.mati:
      return isiTandaKosong;
    case PilihanTanda.titikBalik:
      // Null selama riwayat panjang belum ada: belum ada tanda.
      final titik = ref.watch(titikBalikProvider(kode))?.titik;
      if (titik == null) return isiTandaKosong;
      return (
        tanda: susunTanda(
          titik,
          ref.watch(tandaSementaraProvider(kode)),
          hariIni: data.adaHariIni ? data.bar.last.tradeDate : null,
        ),
        label: const [],
      );
    case PilihanTanda.terkuat:
      final h = ref.watch(terkuatProvider(kode));
      if (h == null) return isiTandaKosong;
      final nyala = ref.watch(labelNyalaProvider);
      return (
        // MT8: BUY tidak punya versi sementara (diatur susunTerkuat).
        tanda: susunTerkuat(
          h,
          ref.watch(sellSementaraProvider(kode)) ? data.bar.last : null,
        ),
        label: [
          for (final l in LabelTerkuat.values)
            if (nyala.contains(l))
              for (var i = 0; i < h.bar.length; i++)
                if (h.mulai[l]![i]) (tanggal: h.bar[i].tradeDate, label: l),
        ],
      );
  }
}

/// Letak kotak di jendela [s]. Tanda yang candlenya di luar jendela tidak
/// digambar.
List<KotakTandaHp> letakTandaHp(
  SceneChart s,
  IsiTandaHp isi,
  TextScaler skala,
) {
  if (s.jumlah == 0 || (isi.tanda.isEmpty && isi.label.isEmpty)) {
    return const [];
  }
  final kolom = {
    for (var i = 0; i < s.jumlah; i++)
      kunciHari(s.data.bar[s.global(i)].tradeDate): i,
  };
  double lebarTeks(String teks) {
    final p = TextPainter(
      text: TextSpan(
        text: teks,
        style: HurufSeluler.isi(11, berat: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
      textScaler: skala,
    )..layout();
    final w = p.width;
    p.dispose();
    return w;
  }

  final isian = <({int kolom, DataTanda? tanda, String teks, bool atas})>[
    for (final t in isi.tanda)
      if (kolom[kunciHari(t.tanggalGambar)] case final k?)
        (kolom: k, tanda: t, teks: t.teks, atas: t.sisi == SisiTitik.sell),
    for (final l in isi.label)
      if (kolom[kunciHari(l.tanggal)] case final k?)
        (kolom: k, tanda: null, teks: l.label.kode, atas: labelAtas(l.label)),
  ];
  final area = s.tata.harga;
  final lebar = s.petaX.lebarBadan;
  final letak = letakTanda(
    [
      for (final e in isian)
        (
          x: s.petaX.xTengah(e.kolom),
          y: s.petaHarga.y(
            e.atas
                ? s.data.bar[s.global(e.kolom)].high!
                : s.data.bar[s.global(e.kolom)].low!,
          ),
          diAtas: e.atas,
          lebar: lebarTeks(e.teks) + 14,
        ),
    ],
    lebarArea: s.lebarPlot,
    atasArea: area.atas,
    bawahArea: area.bawah,
    candle: [
      for (var i = 0; i < s.jumlah; i++)
        (
          kiri: s.petaX.xTengah(i) - lebar / 2,
          atas: s.petaHarga.y(s.data.bar[s.global(i)].high!),
          lebar: lebar,
          tinggi:
              s.petaHarga.y(s.data.bar[s.global(i)].low!) -
              s.petaHarga.y(s.data.bar[s.global(i)].high!),
        ),
    ],
  );
  return [
    for (final (i, e) in isian.indexed)
      (
        kotak: Rect.fromLTWH(
          letak[i].kiri,
          letak[i].atas,
          letak[i].lebar,
          letak[i].tinggi,
        ),
        kolom: e.kolom,
        tanda: e.tanda,
        teks: e.teks,
        atas: e.atas,
      ),
  ];
}

/// MT6, MT10. Tanda yang area sentuh 44 x 44-nya memuat [titik]; bila
/// bertumpuk, pusat terdekat.
DataTanda? tandaDiHp(List<KotakTandaHp> kotak, Offset titik) {
  DataTanda? pilih;
  var dekat = double.infinity;
  for (final k in kotak) {
    final t = k.tanda;
    if (t == null) continue;
    final d = titik - k.kotak.center;
    if (d.dx.abs() > math.max(sisiSentuhTanda, k.kotak.width) / 2 ||
        d.dy.abs() > sisiSentuhTanda / 2) {
      continue;
    }
    if (d.distanceSquared < dekat) {
      dekat = d.distanceSquared;
      pilih = t;
    }
  }
  return pilih;
}

/// Kunci tanda yang diketuk; hilang saat saham atau pilihan tanda berganti.
class TandaDipilihNotifier extends Notifier<String?> {
  @override
  String? build() {
    ref.watch(sahamTerpilihProvider);
    ref.watch(pilihanTandaProvider);
    return null;
  }

  void pilih(String? kunci) => state = kunci;
}

final tandaDipilihProvider = NotifierProvider<TandaDipilihNotifier, String?>(
  TandaDipilihNotifier.new,
);

/// Kartu potensi satu tanda.
void bukaKartuTandaHp(BuildContext context, String kode, DataTanda t) =>
    context.push(alamatKartu(kode, t.sisi.name, t.tanggal, terkuat: t.terkuat));

/// MT6. Strip di bawah chart untuk tanda yang diketuk.
class StripTandaHp extends ConsumerWidget {
  const StripTandaHp(this.data, {super.key});

  final DataChart data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kunci = ref.watch(tandaDipilihProvider);
    if (kunci == null) return const SizedBox.shrink();
    final t = isiTandaHp(
      ref,
      data,
    ).tanda.where((x) => kunciTanda(x) == kunci).firstOrNull;
    if (t == null) return const SizedBox.shrink();
    final kode = data.kode;
    final tutup = data.kosong ? null : data.bar.last.close;
    final jarak = tutup == null || t.harga == 0
        ? null
        : (tutup - t.harga) / t.harga * 100;
    final persen = t.titik?.sekarang?.persen;
    final potensi = t.terkuat
        ? (t.sebab ?? teksKosong)
        : persen == null
        ? teksKosong
        : '$persen%';
    final warna = warnaSisiHp(t);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Container(
        key: const Key('strip-tanda'),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: WarnaSeluler.permukaan2,
          borderRadius: BorderRadius.circular(BentukSeluler.radiusDalam),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t.teks,
              style: HurufSeluler.isi(14, berat: FontWeight.w800, warna: warna),
            ),
            const SizedBox(height: 4),
            Text(
              '${t.terkuat ? 'Sebab' : 'Potensi'} $potensi · '
              'titik ${formatHargaKode(kode, t.harga)} '
              '(${tanggalSingkat(t.tanggal)}) · '
              'jarak ${jarak == null ? teksKosong : formatPersen(jarak, 1)}',
              style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2),
            ),
            const SizedBox(height: 8),
            TombolPil(
              label: 'Buka kartu potensi',
              tinggi: BentukSeluler.sentuhMinimum,
              latar: WarnaSeluler.permukaan3,
              teks: WarnaSeluler.teks,
              lebarPenuh: true,
              onTekan: () => bukaKartuTandaHp(context, kode, t),
            ),
          ],
        ),
      ),
    );
  }
}

/// Warna sisi tanda; gugur abu-abu.
Color warnaSisiHp(DataTanda t) => t.jenis == JenisTanda.gugur
    ? WarnaSeluler.teks3
    : t.sisi == SisiTitik.buy
    ? WarnaSeluler.naik
    : WarnaSeluler.turun;

/// MT1, MT7. Pilihan tanda dan delapan label.
class PilihanTandaHp extends ConsumerWidget {
  const PilihanTandaHp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pilihan = ref.watch(pilihanTandaProvider);
    final nyala = ref.watch(labelNyalaProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Turun ke baris berikutnya pada teks besar.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Tanda BUY dan SELL',
              style: HurufSeluler.isi(15, berat: FontWeight.w700),
            ),
            TextButton(
              key: const Key('cara-membaca'),
              style: TextButton.styleFrom(
                foregroundColor: WarnaSeluler.lavender,
                minimumSize: const Size.square(BentukSeluler.sentuhMinimum),
              ),
              onPressed: () => context.push(rutPenjelasanSeluler),
              child: const Text('Cara membaca', textAlign: TextAlign.center),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SegmenSeluler<PilihanTanda>(
          pilihan: PilihanTanda.values,
          nilai: pilihan,
          label: (p) => p.nama,
          latar: WarnaSeluler.permukaan2,
          onPilih: ref.read(pilihanTandaProvider.notifier).pilih,
        ),
        if (pilihan == PilihanTanda.terkuat) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final l in LabelTerkuat.values)
                ChipPil(
                  label: '${l.kode}  ${l.nama}',
                  semantik: 'Label ${l.nama}',
                  terpilih: nyala.contains(l),
                  latar: WarnaSeluler.permukaan2,
                  onTekan: () => ref.read(labelNyalaProvider.notifier).ganti(l),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
