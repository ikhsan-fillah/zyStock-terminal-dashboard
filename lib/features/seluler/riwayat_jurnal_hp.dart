/// "Sedang berjalan" dan "Riwayat" segmen Jurnal. Saringan dan urutan memakai
/// `saringDanUrut` (sama dengan desktop) dan diingat di HP. Tidak ada ekspor.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/seluler/teks_ringkasan.dart';
import '../../core/swing/jurnal/baris_jurnal.dart';
import '../../core/swing/jurnal/ringkasan_jurnal.dart';
import '../../core/swing/jurnal/saring_jurnal.dart';
import '../../core/swing/jurnal/teks_jurnal.dart';
import '../../core/swing/status_sentuh.dart';
import '../../core/swing/teks_swing.dart';
import '../../data/seluler/pengaturan_seluler.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../swing/data_swing.dart';
import '../swing/jurnal/data_jurnal.dart';
import 'data_jurnal_hp.dart';
import 'grafik_jurnal_hp.dart';
import 'kelompok_jurnal_hp.dart';
import 'komponen_analisa_hp.dart';
import 'komponen_ihsg.dart';

/// Teks tag status satu baris jurnal.
String tagBaris(DataJurnal data, BarisJurnal b) {
  final s = data.statusPerId[b.id];
  return teksTagStatus(
    s == null ? const StatusSwingBelum() : StatusSwingAda(s),
    levelBatal: b.levelBatal,
  );
}

/// Keterangan baris riwayat: tanggal analisa dan nasibnya.
String nasibBaris(BarisJurnal b) => switch (b.status) {
  null => 'belum dievaluasi',
  StatusSentuh.menungguEntry => 'menunggu zona entry',
  StatusSentuh.entryTersentuh => 'sedang berjalan',
  StatusSentuh.tp1Tersentuh => 'TP1 tercapai, belum final',
  StatusSentuh.tp2Tersentuh => 'selesai di TP2',
  // Status terakhir berlaku (putusan Ikhsan): TP1 lalu SL dihitung SL.
  StatusSentuh.slTersentuh =>
    b.tp1Tanggal == null ? 'kena SL' : 'kena SL sesudah TP1',
  StatusSentuh.terlewat => 'terlewat',
  StatusSentuh.batalSebelumEntry => 'batal sebelum entry',
  StatusSentuh.ambigu => 'ambigu',
  StatusSentuh.kedaluwarsa => 'kedaluwarsa',
  StatusSentuh.tidakDikenal => teksKosong,
};

/// Kartu berisi baris-baris bergaris pemisah.
class _Daftar extends StatelessWidget {
  const _Daftar(this.baris);

  final List<Widget> baris;

  @override
  Widget build(BuildContext context) => Material(
    color: WarnaSeluler.permukaan,
    borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, b) in baris.indexed) ...[
          if (i > 0) const Divider(height: 1, color: WarnaSeluler.garis),
          b,
        ],
      ],
    ),
  );
}

/// Satu baris yang bisa diketuk: kode dan keterangan di kiri, [kanan].
class _Baris extends ConsumerWidget {
  const _Baris({
    required this.kode,
    required this.keterangan,
    required this.kanan,
    this.atas,
  });

  final String kode;
  final String keterangan;
  final Widget kanan;
  final Widget? atas;

  @override
  Widget build(BuildContext context, WidgetRef ref) => InkWell(
    onTap: () => bukaRincian(context, ref, kode),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(kode, style: HurufSeluler.judul(20)),
                    ?atas,
                  ],
                ),
                Text(
                  keterangan,
                  style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
                ),
              ],
            ),
            kanan,
          ],
        ),
      ),
    ),
  );
}

/// Analisa yang menunggu, sudah masuk zona, atau baru kena TP1.
class BerjalanJurnalHp extends StatelessWidget {
  /// Membuat bagian.
  const BerjalanJurnalHp({
    required this.data,
    required this.ringkasan,
    super.key,
  });

  /// Data jurnal.
  final DataJurnal data;

  /// Ringkasan seluruh baris.
  final RingkasanJurnal ringkasan;

  @override
  Widget build(BuildContext context) {
    final daftar = sedangBerjalan(data.baris);
    // Aturan d, sama dengan tile "Berjalan" desktop: tanpa satu pun status,
    // jumlahnya belum diketahui ("-"), bukan 0.
    final diketahui = ringkasan.dievaluasi > 0;
    return BagianIhsg(
      judul: 'Sedang berjalan',
      keterangan: diketahui
          ? '${formatInt(daftar.length)} analisa'
          : teksKosong,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (daftar.isEmpty)
            KartuKeadaan(
              diketahui
                  ? 'Tidak ada analisa yang menunggu, sudah masuk zona, atau '
                        'baru kena TP1.'
                  : 'Status analisa belum diketahui.',
              judul: diketahui ? '0 analisa' : null,
            )
          else ...[
            _Daftar([
              for (final b in daftar)
                _Baris(
                  kode: b.ticker,
                  atas: ArahHp(b.arah),
                  keterangan: rincianBerjalan(b, teksHarga),
                  kanan: TagSeluler(tagBaris(data, b)),
                ),
            ]),
            const SizedBox(height: 8),
            Text(
              catatanBatasHari,
              style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
            ),
          ],
        ],
      ),
    );
  }
}

String _namaKolom(KolomUrutJurnal k) => switch (k) {
  KolomUrutJurnal.tanggal => 'Tanggal',
  KolomUrutJurnal.kode => 'Kode',
  KolomUrutJurnal.keyakinan => 'Keyakinan',
  KolomUrutJurnal.hari => 'Hari',
  KolomUrutJurnal.r => 'R',
};

/// Nama arah urutan untuk kolom [k].
String namaArahUrut(KolomUrutJurnal k, {required bool naik}) => switch (k) {
  KolomUrutJurnal.tanggal => naik ? 'terlama dulu' : 'terbaru dulu',
  KolomUrutJurnal.kode => naik ? 'A ke Z' : 'Z ke A',
  _ => naik ? 'terkecil dulu' : 'terbesar dulu',
};

String _namaUmur(int? u) => u == null ? 'Semua' : '≤ $u hari bursa';

/// Ringkasan saringan dan urutan yang aktif (selain arah, yang berupa chip).
String teksSaringanAktif(SaringanJurnalSimpan s) =>
    'Status: ${s.saring.status.label} · Umur: ${_namaUmur(s.saring.umurMaks)} '
    '· Urut: ${_namaKolom(s.urut.kolom).toLowerCase()}, '
    '${namaArahUrut(s.urut.kolom, naik: s.urut.naik)}';

/// Riwayat semua analisa dengan saringan dan urutan.
class RiwayatJurnalHp extends ConsumerWidget {
  /// Membuat bagian.
  const RiwayatJurnalHp({
    required this.data,
    required this.ringkasan,
    super.key,
  });

  /// Data jurnal.
  final DataJurnal data;

  /// Ringkasan seluruh baris.
  final RingkasanJurnal ringkasan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final batas = ref.watch(batasRiwayatHpProvider);
    final r = ringkasan;
    final s = ref.watch(saringanJurnalHpProvider);
    final pengatur = ref.read(saringanJurnalHpProvider.notifier);
    final tampil = saringDanUrut(data.baris, s.saring, s.urut);

    String keterangan(BarisJurnal b) => [
      '${tanggalPendek(b.tanggal)}, ${nasibBaris(b)}',
      if (s.urut.kolom == KolomUrutJurnal.keyakinan)
        'keyakinan ${b.keyakinan ?? teksKosong}',
      if (s.urut.kolom == KolomUrutJurnal.hari)
        '${b.hari ?? teksKosong} hari bursa',
    ].join(' · ');

    return BagianIhsg(
      judul: 'Riwayat',
      keterangan: r.dievaluasi == 0
          ? teksKosong
          : '${formatInt(r.penyebut)} TP atau SL, '
                '${formatInt(r.berjalan)} menunggu atau entry',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ChipPil(
                label: 'Semua',
                semantik: 'Semua arah',
                terpilih: s.saring.arah == null,
                onTekan: () => pengatur.ubah(
                  (s) => (saring: s.saring.denganArah(null), urut: s.urut),
                ),
              ),
              for (final a in urutanArahHp)
                ChipPil(
                  label: namaArahPendekHp(a),
                  semantik: 'Arah ${namaArahPendekHp(a)}',
                  ikon: ikonArah(a),
                  terpilih: s.saring.arah == a,
                  onTekan: () => pengatur.ubah(
                    (s) => (saring: s.saring.denganArah(a), urut: s.urut),
                  ),
                ),
              ChipPil(
                label: 'Saring dan urutkan',
                terpilih: false,
                latar: WarnaSeluler.permukaan2,
                onTekan: () => bukaLembarSaring(context),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            teksSaringanAktif(s),
            style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
          ),
          const SizedBox(height: 10),
          if (data.baris.isEmpty)
            const KartuKeadaan('Belum ada analisa swing.')
          else if (tampil.isEmpty)
            const KartuKeadaan(
              'Tidak ada analisa yang cocok dengan saringan.',
              judul: '0 analisa',
            )
          else
            _Daftar([
              for (final b in tampil.take(batas))
                _Baris(
                  kode: b.ticker,
                  keterangan: keterangan(b),
                  kanan: b.r == null
                      ? TagSeluler(tagBaris(data, b))
                      : NilaiR(b.r!),
                ),
            ]),
          if (tampil.length > batas) ...[
            const SizedBox(height: 10),
            TombolPil(
              label:
                  'Tampilkan lagi (${formatInt(tampil.length - batas)} sisa)',
              latar: WarnaSeluler.permukaan,
              teks: WarnaSeluler.teks,
              lebarPenuh: true,
              onTekan: ref.read(batasRiwayatHpProvider.notifier).tambah,
            ),
          ],
        ],
      ),
    );
  }
}

/// Lembar saringan status, umur, dan urutan.
Future<void> bukaLembarSaring(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: WarnaSeluler.permukaan,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BentukSeluler.radiusHero),
        ),
      ),
      builder: (context) => const _LembarSaring(),
    );

class _LembarSaring extends ConsumerWidget {
  const _LembarSaring();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(saringanJurnalHpProvider);
    final pengatur = ref.read(saringanJurnalHpProvider.notifier);

    Widget kelompok(String judul, List<Widget> chip) => Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(judul, style: HurufSeluler.isi(15, berat: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: chip),
        ],
      ),
    );

    Widget chip(
      String label,
      String semantik,
      bool pilih,
      SaringanJurnalSimpan Function(SaringanJurnalSimpan) pengubah,
    ) => ChipPil(
      label: label,
      semantik: semantik,
      terpilih: pilih,
      latar: WarnaSeluler.permukaan2,
      onTekan: () => pengatur.ubah(pengubah),
    );

    return SingleChildScrollView(
      // useSafeArea tidak menjaga bagian bawah: bilah navigasi sistem.
      padding: EdgeInsets.fromLTRB(
        16,
        20,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Saring dan urutkan',
              style: HurufSeluler.judul(22, berat: FontWeight.w700),
            ),
          ),
          kelompok('Status', [
            for (final st in SaringStatus.values)
              chip(
                st.label,
                'Status ${st.label}',
                s.saring.status == st,
                (s) => (saring: s.saring.denganStatus(st), urut: s.urut),
              ),
          ]),
          kelompok('Umur', [
            for (final u in pilihanUmurJurnal)
              chip(
                _namaUmur(u),
                'Umur ${_namaUmur(u)}',
                s.saring.umurMaks == u,
                (s) => (saring: s.saring.denganUmur(u), urut: s.urut),
              ),
          ]),
          kelompok('Urutkan menurut', [
            for (final k in KolomUrutJurnal.values)
              chip(
                _namaKolom(k),
                'Urut ${_namaKolom(k)}',
                s.urut.kolom == k,
                (s) => (
                  saring: s.saring,
                  urut: s.urut.kolom == k ? s.urut : s.urut.klik(k),
                ),
              ),
          ]),
          kelompok('Arah urutan', [
            for (final naik in [false, true])
              chip(
                namaArahUrut(s.urut.kolom, naik: naik),
                'Arah urutan ${namaArahUrut(s.urut.kolom, naik: naik)}',
                s.urut.naik == naik,
                (s) => (
                  saring: s.saring,
                  urut: UrutJurnal(kolom: s.urut.kolom, naik: naik),
                ),
              ),
          ]),
          const SizedBox(height: 22),
          TombolPil(
            label: 'Tutup',
            lebarPenuh: true,
            onTekan: () => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 8),
          TombolPil(
            label: 'Kembalikan ke awal',
            latar: WarnaSeluler.permukaan2,
            teks: WarnaSeluler.teks,
            lebarPenuh: true,
            onTekan: () => pengatur.ubah((_) => saringanJurnalBawaan),
          ),
        ],
      ),
    );
  }
}
