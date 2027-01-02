/// Sesudah permintaan selesai (artboard 26): perbandingan dengan analisa
/// sebelumnya dan catatan permintaan.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/format_angka.dart';
import '../../core/seluler/analisa_otomatis.dart';
import '../../core/seluler/detail_saham.dart';
import '../../core/seluler/teks_ringkasan.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../core/swing/hitung_rr.dart';
import '../../core/swing/teks_swing.dart';
import '../../data/models/permintaan_analisa.dart';
import '../../data/models/swing_analisa.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../swing/data_swing.dart';
import 'komponen_analisa_hp.dart';
import 'komponen_ihsg.dart';
import 'rute_seluler.dart';

/// Analisa hasil [p] dan yang digantikannya, dari [semua] (terbaru dulu).
({SwingAnalisa baru, SwingAnalisa? lama})? pasanganAnalisa(
  List<SwingAnalisa> semua,
  PermintaanAnalisa p,
) {
  final baru = semua
      .where((a) => a.id != null && a.id == p.analisaId)
      .firstOrNull;
  if (baru == null) return null;
  final lama =
      semua
          .where((a) => a.id != null && a.id == baru.menggantikanId)
          .firstOrNull ??
      semua
          .where(
            (a) =>
                a.ticker == baru.ticker &&
                a.id != baru.id &&
                !a.tanggal.isAfter(baru.tanggal),
          )
          .firstOrNull;
  return (baru: baru, lama: lama);
}

String _zona(SwingAnalisa a) =>
    '${teksHarga(a.zonaBawah)}–${teksHarga(a.zonaAtas)}';

String _keyakinan(SwingAnalisa a) =>
    a.keyakinan == null ? teksKosong : '${a.keyakinan}/5';

String _rr(SwingAnalisa a) {
  final zb = a.zonaBawah,
      za = a.zonaAtas,
      sl = a.sl,
      tp1 = a.tp1,
      tp2 = a.tp2;
  if (zb == null || za == null || sl == null || tp1 == null || tp2 == null) {
    return teksKosong;
  }
  return switch (hitungRR(
    zonaBawah: zb,
    zonaAtas: za,
    sl: sl,
    tp1: tp1,
    tp2: tp2,
  )) {
    RRValid(:final rr1) => '1 : ${formatDesimal(rr1, 1)}',
    RRGalat() => teksKosong,
  };
}

/// Kartu hasil di Detail.
class HasilAnalisaHp extends ConsumerWidget {
  /// Membuat kartu untuk permintaan selesai [p].
  const HasilAnalisaHp(this.p, {super.key});

  /// Permintaan.
  final PermintaanAnalisa p;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final semua = ref.watch(swingSemuaProvider).value;
    final pasangan = semua == null ? null : pasanganAnalisa(semua, p);
    if (pasangan == null) return const SizedBox.shrink();
    final (:baru, :lama) = pasangan;
    const antar = SizedBox(height: BentukSeluler.antarKartu);
    final redup = HurufSeluler.isi(14, warna: WarnaSeluler.teks2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (lama != null) ...[
          KartuSeluler(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dibanding analisa ${tanggalPendek(lama.tanggal)}',
                  style: HurufSeluler.judul(20),
                ),
                const SizedBox(height: 12),
                _Banding(lama: lama, baru: baru),
                const SizedBox(height: 10),
                Text(
                  'Analisa ${tanggalPendek(lama.tanggal)} digantikan analisa '
                  'ini, dan tetap tercatat di Jurnal.',
                  style: redup,
                ),
              ],
            ),
          ),
          antar,
        ],
        KartuSeluler(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Catatan permintaan',
                style: HurufSeluler.isi(
                  13,
                  berat: FontWeight.w700,
                  warna: WarnaSeluler.teks3,
                ),
              ),
              _catatan('Dikirim', tanggalJamWib(p.dibuat)),
              _catatan('Lama proses', teksLama(p.durasiMs)),
              _catatan(
                'Data acuan',
                'penutupan ${tanggalPendek(baru.tanggal)}',
              ),
              const SizedBox(height: 6),
              const Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  Text('Pemeriksaan otomatis'),
                  TagSeluler(
                    'Lolos',
                    latar: WarnaSeluler.naikTipis,
                    warna: WarnaSeluler.naik,
                  ),
                ],
              ),
            ],
          ),
        ),
        antar,
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            TombolPil(
              label: 'Buka rincian',
              onTekan: () => bukaRincian(context, ref, p.ticker),
            ),
            TombolPil(
              label: 'Riwayat',
              latar: WarnaSeluler.permukaan2,
              teks: WarnaSeluler.teks,
              onTekan: () => context.go(rutAnalisaSeluler),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Pemeriksaan otomatis sebelum disimpan: harga ikut tick IDX, '
          'SL < zona entry < TP1 < TP2, keyakinan 1 sampai 5, semua argumen '
          'punya sumber. Tidak lolos, analisa tidak disimpan.',
          textAlign: TextAlign.center,
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
        antar,
      ],
    );
  }

  Widget _catatan(String judul, String nilai) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(judul, style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2)),
          Text(nilai, style: HurufSeluler.isi(15, berat: FontWeight.w700)),
        ],
      ),
    ),
  );
}

/// Baris lama dan baru; pada teks besar ditumpuk supaya angka tidak terpotong.
class _Banding extends StatelessWidget {
  const _Banding({required this.lama, required this.baru});

  final SwingAnalisa lama;
  final SwingAnalisa baru;

  @override
  Widget build(BuildContext context) {
    final baris = <(String, String, String)>[
      ('Arah', namaArahHp(lama.arah), namaArahHp(baru.arah)),
      ('Zona entry', _zona(lama), _zona(baru)),
      ('SL', teksHarga(lama.sl), teksHarga(baru.sl)),
      ('TP1', teksHarga(lama.tp1), teksHarga(baru.tp1)),
      ('TP2', teksHarga(lama.tp2), teksHarga(baru.tp2)),
      ('Keyakinan', _keyakinan(lama), _keyakinan(baru)),
      ('R : R ke TP1', _rr(lama), _rr(baru)),
    ];
    final judul = HurufSeluler.isi(
      13,
      berat: FontWeight.w700,
      warna: WarnaSeluler.teks3,
    );
    final angkaLama = HurufSeluler.isi(15, warna: WarnaSeluler.teks3);
    final angkaBaru = HurufSeluler.isi(15, berat: FontWeight.w800);
    final kolomLama = tanggalPendek(lama.tanggal);
    final kolomBaru = tanggalPendek(baru.tanggal);

    if (teksBesar(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (nama, l, b) in baris)
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nama, style: judul),
                    Text('$kolomLama: $l', style: angkaLama),
                    Text('$kolomBaru: $b', style: angkaBaru),
                  ],
                ),
              ),
            ),
        ],
      );
    }
    Widget sel(String t, TextStyle s, {bool kanan = true}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
      child: Text(
        t,
        style: s,
        textAlign: kanan ? TextAlign.right : TextAlign.left,
      ),
    );
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1.1),
        1: FlexColumnWidth(),
        2: FlexColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      children: [
        TableRow(
          children: [
            const SizedBox.shrink(),
            sel(kolomLama, judul),
            sel(
              kolomBaru,
              judul.copyWith(color: WarnaSeluler.lavender),
            ),
          ],
        ),
        for (final (nama, l, b) in baris)
          TableRow(
            children: [
              sel(nama, judul, kanan: false),
              sel(l, angkaLama),
              sel(b, angkaBaru),
            ],
          ),
      ],
    );
  }
}
