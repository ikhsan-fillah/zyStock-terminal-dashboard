/// Pengaturan notifikasi jam bursa (MX1 sampai MX6; acuan 14).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/teks_siang.dart';
import '../../core/format/format_angka.dart';
import '../../core/pemindai/saham_bergerak.dart';
import '../../core/seluler/ketepatan_notifikasi.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/seluler/providers_seluler.dart';
import '../../data/seluler/sistem_android.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../utama/data_utama.dart';
import 'data_tab_ihsg.dart';
import 'keadaan_notifikasi.dart';
import 'komponen_notifikasi.dart';
import 'rute_seluler.dart';

class LayarNotifikasiBursa extends ConsumerStatefulWidget {
  const LayarNotifikasiBursa({super.key});

  @override
  ConsumerState<LayarNotifikasiBursa> createState() => _LayarNotifikasiState();
}

class _LayarNotifikasiState extends ConsumerState<LayarNotifikasiBursa> {
  StatusBaterai? _baterai;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_muat()));
  }

  Future<void> _muat() async {
    if (!mounted) return;
    await ref.read(notifikasiProvider.notifier).muat();
    if (!mounted) return;
    try {
      final b = await ref.read(sistemHpProvider)?.baterai();
      if (mounted) setState(() => _baterai = b);
    } on Object {
      // Tidak terbaca: ditulis "-".
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = ref.watch(notifikasiProvider);
    final n = ref.read(notifikasiProvider.notifier);
    final kode = ref.watch(kodeWatchlistSayaProvider).value;
    final siang = ref.watch(siangProvider);
    final terbaru = waktuHargaTerbaru(siang.harga.values, siang.hariIni);
    final abu = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);

    var naik = teksKosong, turun = teksKosong;
    if (kode != null && terbaru != null) {
      final g = sahamBergerak(
        kode: kode,
        harga: siang.harga,
        hariIni: siang.hariIni,
        batas: k.batasBursa,
      );
      naik = formatInt(g.naik.sekarang.length);
      turun = formatInt(g.turun.sekarang.length);
    }
    final kapan = terbaru == null
        ? teksKosong
        : '${tanggalSingkat(siang.hariIni)} ${jamWib(terbaru)}';
    final tepat = ketepatanNotifikasi(
      k.tepat,
      ref.watch(waktuSekarangProvider),
    );

    Widget judul(String t, [String? ket]) => Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 8,
        children: [
          Semantics(
            header: true,
            child: Text(t, style: HurufSeluler.judul(22)),
          ),
          if (ket != null) Text(ket, style: abu),
        ],
      ),
    );

    Widget saklar(
      String judul,
      String ket,
      bool nilai,
      Future<void> Function(bool) ubah,
    ) => MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: HurufSeluler.isi(15, berat: FontWeight.w700),
                  ),
                  Text(ket, style: abu),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Switch(
              value: nilai,
              activeThumbColor: WarnaSeluler.dasar,
              activeTrackColor: WarnaSeluler.lavender,
              inactiveThumbColor: WarnaSeluler.teks2,
              inactiveTrackColor: WarnaSeluler.permukaan3,
              trackOutlineColor: const WidgetStatePropertyAll(
                WarnaSeluler.permukaan3,
              ),
              onChanged: ubah,
            ),
          ],
        ),
      ),
    );

    Widget angka(String judul, int? menit) => Expanded(
      child: KartuSeluler(
        isi: const EdgeInsets.all(16),
        child: MergeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul, style: abu),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  menit == null ? teksKosong : '$menit menit',
                  style: HurufSeluler.judul(28),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    const tinta = WarnaSeluler.dasar;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Row(
              children: [
                TombolBulat(
                  ikon: JenisIkon.kembali,
                  label: 'Kembali',
                  onTekan: () => context.canPop()
                      ? context.pop()
                      : context.go(rutPengaturanSeluler),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Notifikasi jam bursa',
                          style: HurufSeluler.judul(22),
                        ),
                      ),
                      Text(
                        'Watchlist, ${kode?.length ?? teksKosong} saham',
                        style: abu,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (k.izinDitolak) ...[
              KartuSeluler(
                warna: WarnaSeluler.kunyit,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Notifikasi belum diizinkan, jadi tidak ada yang '
                      'dikirim.',
                      style: HurufSeluler.isi(15, warna: tinta),
                    ),
                    const SizedBox(height: 12),
                    TombolPil(
                      label: 'Buka pengaturan Android',
                      latar: tinta,
                      teks: WarnaSeluler.kunyit,
                      lebarPenuh: true,
                      onTekan: n.bukaPengaturanIzin,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            KartuSeluler(
              warna: WarnaSeluler.kunyit,
              child: MergeSemantics(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kabari saat ada yang bergerak',
                            style: HurufSeluler.judul(22, warna: tinta),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Hari bursa, 09.10 sampai 16.50 WIB. Satu '
                            'notifikasi untuk semua saham.',
                            style: HurufSeluler.isi(14, warna: tinta),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Switch(
                      value: k.bursa,
                      activeThumbColor: WarnaSeluler.kunyit,
                      activeTrackColor: tinta,
                      inactiveThumbColor: tinta,
                      inactiveTrackColor: WarnaSeluler.kunyit,
                      trackOutlineColor: const WidgetStatePropertyAll(tinta),
                      onChanged: (v) => v
                          ? nyalakanDenganIzin(
                              context,
                              ref,
                              () => n.aturBursa(true),
                            )
                          : n.aturBursa(false),
                    ),
                  ],
                ),
              ),
            ),
            judul('Batas gerak'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final b in pilihanBatasGerak)
                  ChipPil(
                    label: '$b%',
                    terpilih: b == k.batasBursa,
                    onTekan: () => n.aturBatasBursa(b),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Dengan batas ini, pada harga $kapan ada $naik saham naik dan '
              '$turun turun.',
              style: abu,
            ),
            judul('Yang dikabarkan'),
            KartuSeluler(
              isi: EdgeInsets.zero,
              child: Column(
                children: [
                  saklar(
                    'Saham lewat batas',
                    'Naik atau turun, sekali per saham dan arah tiap hari',
                    k.bursaGerak,
                    n.aturBursaGerak,
                  ),
                  const Divider(height: 1, color: WarnaSeluler.garis),
                  saklar(
                    'BUY atau SELL sementara',
                    'Ikut di notifikasi yang sama',
                    k.bursaTanda,
                    n.aturBursaTanda,
                  ),
                  const Divider(height: 1, color: WarnaSeluler.garis),
                  saklar(
                    'Tanda sementara gugur',
                    'Saat titiknya ditembus',
                    k.bursaGugur,
                    n.aturBursaGugur,
                  ),
                ],
              ),
            ),
            judul('Ketepatan waktu', '7 hari terakhir'),
            Row(
              spacing: 8,
              children: [
                angka('Telat biasanya', tepat?.median),
                angka('Paling lama', tepat?.terlama),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              tepat == null
                  ? 'Belum ada notifikasi yang bisa diukur di HP ini.'
                  : 'Dihitung sejak harga diperbarui di server sampai '
                        'notifikasi tampil di HP ini.',
              style: abu,
            ),
            judul('Izin di HP'),
            KartuSeluler(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Izin notifikasi: ${switch (k.diizinkan) {
                      true => '✓ Diizinkan',
                      false => '✕ Ditolak',
                      null => teksKosong,
                    }}',
                    style: HurufSeluler.isi(15, berat: FontWeight.w700),
                  ),
                  const Divider(height: 24, color: WarnaSeluler.garis),
                  Text(
                    'Baterai: ${_baterai?.teks ?? teksKosong}',
                    style: HurufSeluler.isi(15, berat: FontWeight.w700),
                  ),
                  Text(
                    'Pilih "Tidak dibatasi" supaya pemeriksaan tidak ditunda '
                    'HP. Nama menunya bisa berbeda di tiap merek.',
                    style: abu,
                  ),
                  const SizedBox(height: 12),
                  TombolPil(
                    label: 'Buka pengaturan baterai',
                    latar: WarnaSeluler.permukaan2,
                    teks: WarnaSeluler.teks,
                    lebarPenuh: true,
                    onTekan: () async =>
                        ref.read(sistemHpProvider)?.bukaPengaturanBaterai(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Ringkasan malam diatur terpisah di halaman Pengaturan.',
              textAlign: TextAlign.center,
              style: abu,
            ),
          ],
        ),
      ),
    );
  }
}
