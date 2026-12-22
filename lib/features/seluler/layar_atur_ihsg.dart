/// Atur kartu tab IHSG (UX5): daftar kartu dengan saklar tampil/sembunyi dan
/// pegangan seret untuk mengubah urutan. Kartu IHSG terkunci. Disimpan lokal
/// di HP saja (tidak ke server); Android tetap hanya membaca data pasar.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/seluler/susunan_ihsg.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_peta_panas.dart';
import 'data_tab_ihsg.dart' show kodeWatchlistBrokerProvider;
import 'komponen_notifikasi.dart' show KepalaLayar;

/// Layar Atur kartu tab IHSG.
class LayarAturIhsg extends ConsumerWidget {
  /// Membuat layar.
  const LayarAturIhsg({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final susunan = ref.watch(susunanIhsgProvider);
    final aksi = ref.read(susunanIhsgProvider.notifier);
    final tepi = BentukSeluler.tepi;
    final hidup = _keteranganHidup(ref, susunan);
    return Scaffold(
      body: SafeArea(
        child: ReorderableListView.builder(
          buildDefaultDragHandles: false,
          padding: EdgeInsets.fromLTRB(
            tepi,
            4,
            tepi,
            BentukSeluler.antarBagian,
          ),
          header: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const KepalaLayar(
                  'Kartu tab IHSG',
                  keterangan: 'Tahan titik enam untuk memindah',
                ),
                const SizedBox(height: 16),
                KartuSeluler(
                  warna: WarnaSeluler.lavender,
                  child: MergeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${susunan.jumlahTampil} dari ${susunan.jumlah} '
                          'kartu tampil',
                          style: HurufSeluler.judul(
                            24,
                            warna: WarnaSeluler.dasar,
                          ),
                        ),
                        Text(
                          'Urutan dan pilihan disimpan di HP ini saja.',
                          style: HurufSeluler.isi(
                            15,
                            berat: FontWeight.w600,
                            warna: WarnaSeluler.dasar,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          footer: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Kartu yang disembunyikan tidak dibangun di layar. Ringkasan '
                  'malam tetap mengambil datanya sendiri.',
                  style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
                ),
                const SizedBox(height: 16),
                TombolPil(
                  label: 'Kembalikan urutan awal',
                  latar: WarnaSeluler.permukaan,
                  teks: WarnaSeluler.teks,
                  lebarPenuh: true,
                  onTekan: susunan.sudahBawaan ? null : aksi.kembalikan,
                ),
              ],
            ),
          ),
          itemCount: susunan.urut.length,
          // Indeks tujuan sudah memperhitungkan kartu yang dicabut.
          onReorderItem: aksi.pindah,
          itemBuilder: (_, i) {
            final kartu = susunan.urut[i];
            return _Baris(
              key: ValueKey(kartu.kunci),
              kartu: kartu,
              keterangan: hidup[kartu] ?? kartu.keterangan,
              indeks: i,
              pertama: i == 0,
              terakhir: i == susunan.urut.length - 1,
              tampil: susunan.tampilkah(kartu),
              onUbah: (v) => aksi.atur(kartu, tampil: v),
            );
          },
        ),
      ),
    );
  }
}

/// Keterangan berisi angka yang sedang berlaku, memakai data yang sama dengan
/// kartunya (jumlah saham berdata broker, jumlah kotak Peta panas). Hanya
/// kartu yang tampil yang dibaca, supaya layar ini tidak memicu pengambilan
/// data kartu yang disembunyikan. Data belum terbaca atau gagal: kosong, dan
/// baris memakai keterangan statisnya (bukan angka karangan, aturan d).
Map<KartuTabIhsg, String> _keteranganHidup(WidgetRef ref, SusunanIhsg susunan) {
  final hasil = <KartuTabIhsg, String>{};
  if (susunan.tampilkah(KartuTabIhsg.watchlist)) {
    final n = ref.watch(kodeWatchlistBrokerProvider).value?.length;
    if (n != null) hasil[KartuTabIhsg.watchlist] = '$n saham berdata broker';
  }
  if (susunan.tampilkah(KartuTabIhsg.petaPanas)) {
    final n = ref.watch(dataPetaPanasProvider).value?.kotak.length;
    if (n != null) {
      hasil[KartuTabIhsg.petaPanas] =
          'Naik dan turun terbesar, ${formatInt(n)} saham';
    }
  }
  return hasil;
}

class _Baris extends StatelessWidget {
  const _Baris({
    required this.kartu,
    required this.keterangan,
    required this.indeks,
    required this.pertama,
    required this.terakhir,
    required this.tampil,
    required this.onUbah,
    super.key,
  });

  final KartuTabIhsg kartu;
  final String? keterangan;
  final int indeks;
  final bool pertama;
  final bool terakhir;
  final bool tampil;
  final ValueChanged<bool> onUbah;

  @override
  Widget build(BuildContext context) {
    final redup = !tampil;
    // Teks sistem besar: tag "Selalu tampil" turun ke bawah keterangan.
    final besar = MediaQuery.textScalerOf(context).scale(15) > 22;
    final isi = Row(
      children: [
        if (kartu.terkunci)
          const SizedBox.square(
            dimension: BentukSeluler.sentuhMinimum,
            child: Center(
              child: IkonSeluler(
                JenisIkon.gembok,
                ukuran: 18,
                warna: WarnaSeluler.teks3,
              ),
            ),
          )
        else
          Semantics(
            label: 'Pegangan pindah ${kartu.judul}',
            child: ReorderableDragStartListener(
              index: indeks,
              child: const SizedBox.square(
                dimension: BentukSeluler.sentuhMinimum,
                child: Center(child: _TitikEnam()),
              ),
            ),
          ),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kartu.judul,
                style: HurufSeluler.isi(
                  15,
                  berat: FontWeight.w700,
                  warna: redup ? WarnaSeluler.teks3 : WarnaSeluler.teks,
                ),
              ),
              if (keterangan != null)
                Text(
                  keterangan!,
                  style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
                ),
              if (kartu.terkunci && besar)
                const Padding(
                  padding: EdgeInsets.only(top: 6),
                  child: TagSeluler('Selalu tampil'),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        if (kartu.terkunci && !besar)
          const TagSeluler('Selalu tampil')
        else if (!kartu.terkunci)
          Semantics(
            label: 'Tampilkan ${kartu.judul}',
            child: Switch(
              value: tampil,
              activeThumbColor: WarnaSeluler.dasar,
              activeTrackColor: WarnaSeluler.lavender,
              inactiveThumbColor: WarnaSeluler.teks2,
              inactiveTrackColor: WarnaSeluler.permukaan3,
              trackOutlineColor: const WidgetStatePropertyAll(
                WarnaSeluler.permukaan3,
              ),
              onChanged: onUbah,
            ),
          ),
      ],
    );
    return Material(
      color: WarnaSeluler.permukaan,
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(pertama ? BentukSeluler.radiusKartu : 0),
        bottom: Radius.circular(terakhir ? BentukSeluler.radiusKartu : 0),
      ),
      clipBehavior: Clip.antiAlias,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.fromLTRB(6, 8, 14, 8),
        decoration: BoxDecoration(
          border: pertama
              ? null
              : const Border(top: BorderSide(color: WarnaSeluler.garis)),
        ),
        child: isi,
      ),
    );
  }
}

/// Enam titik dua kolom: tanda pegangan seret.
class _TitikEnam extends StatelessWidget {
  const _TitikEnam();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: const Size.square(20), painter: _PelukisTitik()),
  );
}

class _PelukisTitik extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()..color = WarnaSeluler.teks3;
    final s = size.width / 24;
    for (final x in [9.0, 15.0]) {
      for (final y in [6.0, 12.0, 18.0]) {
        canvas.drawCircle(Offset(x * s, y * s), 1.6 * s, cat);
      }
    }
  }

  @override
  bool shouldRepaint(_PelukisTitik old) => false;
}
