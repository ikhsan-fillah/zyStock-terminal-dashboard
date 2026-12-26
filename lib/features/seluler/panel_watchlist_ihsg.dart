/// "Watchlist saya" (R1): kartu dua kolom, hanya dibaca (K3). Ketuk membuka
/// Detail saham itu; tekan lama membuka Intip (UX4a).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/format/format_angka.dart';
import '../../core/seluler/tab_ihsg.dart';
import '../../core/seluler/teks_ringkasan.dart' show namaStatusPendek;
import '../../core/status/freshness_status.dart';
import '../../core/swing/status_sentuh.dart';
import '../../ui/tema_seluler/tahan_intip.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../core/seluler/jenuh_hp.dart';
import '../../ui/tema_seluler/penanda_jenuh_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../swing/data_swing.dart';
import '../utama/data_utama.dart';
import 'data_jenuh_hp.dart';
import 'data_tab_ihsg.dart';
import 'grafik_ihsg.dart' show PelukisGaris;
import 'halaman_tab.dart' show BagianBerbutir;
import 'komponen_ihsg.dart';
import 'lembar_cari.dart';
import 'lembar_intip.dart';
import 'rute_seluler.dart';
import 'mekar_seluler.dart';
import 'panel_saring_ihsg.dart' show bukaDetail;

/// Bagian watchlist.
class BagianWatchlist extends ConsumerWidget implements BagianBerbutir {
  /// Membuat bagian.
  const BagianWatchlist({super.key});

  /// Di tab IHSG bagian ini dipecah per baris kartu supaya kartu yang belum
  /// terlihat tidak dibangun dan tidak mengambil datanya (REV8).
  @override
  List<Widget> butir(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(kodeWatchlistBrokerProvider);
    final daftar = kode.value;
    if (daftar == null || daftar.isEmpty) {
      return [build(context, ref)];
    }
    return [
      KepalaBagianIhsg(
        judul: 'Watchlist saya',
        keterangan: _label(daftar.length),
      ),
      ..._baris(context, daftar),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(kodeWatchlistBrokerProvider);
    final daftar = kode.value;
    final Widget isi;
    if (daftar == null) {
      isi = kode.hasError && !kode.isLoading
          ? KartuKeadaan(
              'Watchlist gagal dimuat.',
              onCoba: () => ref.invalidate(watchlistProvider),
            )
          : const KartuTunggu();
    } else if (daftar.isEmpty) {
      // Keadaan pertama kali (artboard 2, PUTUSAN 13 Des 2026). HP hanya
      // membaca: tidak ada tombol tambah watchlist, hanya jalan ke saham lain.
      // Menambah saham ke watchlist saja tidak cukup; tanda B yang menentukan.
      isi = KartuKeadaan(
        'Bagian ini hanya menampilkan saham yang ikut koleksi broker, yaitu '
        'yang bertanda B di watchlist terminal desktop. Sesudah ditandai, '
        'tarik ke bawah untuk menyegarkan. Saham lain ada di Peta panas.',
        judul: 'Belum ada saham berdata broker',
        aksi: [
          TombolPil(
            label: 'Buka Cari',
            ikon: JenisIkon.cari,
            onTekan: () => _cariSaham(context),
          ),
          TombolPil(
            label: 'Buka Peta panas',
            latar: WarnaSeluler.permukaan2,
            teks: WarnaSeluler.teks,
            onTekan: () => context.go(rutPetaPanasSeluler),
          ),
        ],
      );
    } else {
      final baris = _baris(context, daftar);
      isi = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < baris.length; i++) ...[
            if (i > 0) const SizedBox(height: BentukSeluler.antarKartu),
            baris[i],
          ],
        ],
      );
    }
    return BagianIhsg(
      judul: 'Watchlist saya',
      keterangan: daftar == null ? null : _label(daftar.length),
      child: isi,
    );
  }
}

/// Lembar Cari dari tab IHSG. Lembar hanya mengganti saham terpilih, jadi
/// sesudah memilih pindah ke Detail; ditutup tanpa memilih tetap di IHSG.
Future<void> _cariSaham(BuildContext context) async {
  final kode = await bukaLembarCari(context);
  if (kode != null && context.mounted) context.go(rutDetailSeluler);
}

/// Label jumlah di kepala bagian; N dari data (UX1a, PUTUSAN D11-1).
String _label(int n) => '$n saham berdata broker';

/// Keterangan di sel terakhir bila jumlah kartu ganjil (UX1a).
const String _keteranganBroker =
    'Hanya saham dengan data broker. Saham lain ada di Peta panas. '
    'Ubah daftar lewat terminal desktop.';

/// Baris kartu: dua kolom, atau satu kolom saat teks besar. Jumlah ganjil
/// menyisakan sel terakhir (dua kolom) atau baris tambahan (satu kolom) untuk
/// [_keteranganBroker]; jumlah genap tanpa keterangan.
List<Widget> _baris(BuildContext context, List<String> daftar) {
  final kolom = teksBesar(context) ? 1 : 2;
  const catatan = _KeteranganBroker();
  if (kolom == 1) {
    return [
      for (final k in daftar) KartuSahamView(k),
      if (daftar.length.isOdd) catatan,
    ];
  }
  return [
    for (var i = 0; i < daftar.length; i += 2)
      DuaKolom(
        kiri: KartuSahamView(daftar[i]),
        kanan: i + 1 < daftar.length ? KartuSahamView(daftar[i + 1]) : catatan,
      ),
  ];
}

/// Keterangan asal daftar; bukan kartu saham.
class _KeteranganBroker extends StatelessWidget {
  const _KeteranganBroker();

  @override
  Widget build(BuildContext context) => KartuSeluler(
    child: Text(
      _keteranganBroker,
      style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
    ),
  );
}

/// Teks status swing di kartu, atau null bila tidak ada yang ditulis.
String? teksSwingKartu(KartuSaham k) {
  if (k.analisa == null) return null;
  return switch (k.lihatStatus) {
    StatusSwingAda(:final status) => namaStatusPendek(status.status),
    StatusSwingBelum() => 'Belum dievaluasi',
    StatusSwingGalat() => 'Status gagal',
    StatusSwingMemuat() => null,
  };
}

/// Satu kartu saham.
class KartuSahamView extends ConsumerWidget {
  /// Membuat kartu.
  const KartuSahamView(this.kode, {super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(kartuSahamProvider(kode));
    final kosong = !k.memuat && k.status == FreshnessStatus.kosong;
    // Sama dengan hero: sumber dimatikan berarti angkanya tidak ditampilkan.
    final mati = !k.memuat && k.status == FreshnessStatus.dimatikan;
    final tanpaAngka = kosong || mati;
    final sebab = kosong ? 'harga belum terambil' : 'sumber harga dimatikan';
    final perlu = k.perluKeputusan;
    final redup = k.status == FreshnessStatus.basi;
    final tinta = perlu
        ? WarnaSeluler.dasar
        : redup
        ? WarnaSeluler.teks2
        : WarnaSeluler.teks;
    final swing = teksSwingKartu(k);
    final big = teksKategoriKartu(
      'BIG',
      k.kategori?.big,
      k.kategori?.cukup ?? false,
    );
    final ritel = teksKategoriKartu(
      'RITEL',
      k.kategori?.ritel,
      k.kategori?.cukup ?? false,
    );
    final harga = k.memuat ? '…' : formatHarga(tanpaAngka ? null : k.tutup);
    final arah = tanpaAngka ? null : ArahHarga.dari(k.persen);

    void buka() => bukaDetail(context, ref, kode);

    void intip() => tampilkanIntip(context, kode);

    Widget tag(String teks, {Color? latar, Color? warna}) => TagSeluler(
      teks,
      latar: perlu ? WarnaSeluler.dasar : latar ?? WarnaSeluler.permukaan2,
      warna: perlu ? WarnaSeluler.teks : warna ?? WarnaSeluler.teks2,
    );

    Widget tagKategori(String teks) => teks.endsWith('akum')
        ? tag(teks, latar: WarnaSeluler.naikTipis, warna: WarnaSeluler.naik)
        : teks.endsWith('dist')
        ? tag(teks, latar: WarnaSeluler.turunTipis, warna: WarnaSeluler.turun)
        : tag(teks);

    final entry = switch (k.lihatStatus) {
      StatusSwingAda(:final status) =>
        status.status == StatusSentuh.entryTersentuh,
      _ => false,
    };

    final isi = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Text(kode, style: HurufSeluler.judul(24, warna: tinta)),
                if (swing != null)
                  tag(
                    swing,
                    latar: entry ? WarnaSeluler.lavender : null,
                    warna: entry ? WarnaSeluler.dasar : null,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 34,
            width: double.infinity,
            child: CustomPaint(
              painter: tanpaAngka || k.deret.length < 2
                  ? const _GarisTanpaData()
                  : PelukisGaris(
                      k.deret,
                      tebal: 2,
                      warna: perlu
                          ? WarnaSeluler.dasar
                          : redup
                          ? WarnaSeluler.teks3
                          : arah?.warna ?? WarnaSeluler.teks2,
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            harga,
            style: HurufSeluler.judul(24, berat: FontWeight.w700, warna: tinta),
          ),
          const SizedBox(height: 2),
          if (tanpaAngka)
            Text(
              sebab,
              style: HurufSeluler.isi(
                13,
                berat: FontWeight.w700,
                warna: perlu ? WarnaSeluler.dasar : WarnaSeluler.teks3,
              ),
            )
          else
            TeksPerubahan(
              persen: k.persen,
              ukuran: 13,
              warna: perlu
                  ? WarnaSeluler.dasar
                  : redup
                  ? WarnaSeluler.teks2
                  : null,
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (!k.memuat && k.status != FreshnessStatus.segar) ...[
                // Di kartu kuning, tag "Basi" bawaan (berlatar kuning) melebur,
                // jadi dipakai latar gelap.
                if (perlu)
                  TagSeluler(
                    namaStatus(k.status),
                    latar: WarnaSeluler.dasar,
                    warna: WarnaSeluler.teks,
                    depan: BentukStatus(k.status, warna: WarnaSeluler.teks),
                  )
                else
                  TagStatus(k.status),
              ],
              if (perlu) tag('Perlu keputusan'),
              if (k.analisa == null) tag('Belum dianalisa'),
              tagKategori(big),
              tagKategori(ritel),
            ],
          ),
        ],
      ),
    );

    // HJ13: hanya saham yang punya kondisi.
    final jenuh = ref.watch(kondisiKartuHpProvider(kode));
    final label = [
      kode,
      tanpaAngka ? sebab : 'harga $harga',
      if (arah != null) '${arah.kata} ${formatPersen(k.persen, 2)}',
      if (!k.memuat) namaStatus(k.status),
      swing ?? (k.analisa == null ? 'Belum dianalisa' : null),
      if (perlu) 'Perlu keputusan',
      big,
      ritel,
      if (jenuh != null) '${jenuh.kondisi.kata} ${teksHariJenuh(jenuh.umur)}',
    ].nonNulls.join(', ');

    final isiKartu = jenuh == null
        ? isi
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              isi,
              _StripJenuh(kode, jenuh, gelap: perlu),
            ],
          );

    const radius = BorderRadius.all(Radius.circular(BentukSeluler.radiusKartu));
    final kartu = Material(
      color: perlu
          ? WarnaSeluler.kunyit
          : kosong
          ? Colors.transparent
          : WarnaSeluler.permukaan,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: TahanIntip(
        onTahan: (t) => tampilkanIntip(context, kode, titik: t),
        child: InkWell(onTap: buka, child: isiKartu),
      ),
    );
    return SumberMekar(
      kode: kode,
      child: Semantics(
        container: true,
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: buka,
        onLongPress: intip,
        child: kosong && !perlu
            ? CustomPaint(foregroundPainter: const GarisPutus(), child: kartu)
            : kartu,
      ),
    );
  }
}

/// HJ13. Baris kondisi di dasar kartu. [gelap] dipakai di kartu kuning
/// "Perlu keputusan" supaya blok Pantau tidak melebur.
class _StripJenuh extends StatelessWidget {
  const _StripJenuh(this.kode, this.jenuh, {required this.gelap});

  final String kode;
  final KondisiKartuHp jenuh;
  final bool gelap;

  @override
  Widget build(BuildContext context) {
    final k = jenuh.kondisi;
    final latar = gelap ? WarnaSeluler.dasar : k.warnaHp;
    final tinta = gelap ? k.warnaHp : k.teksDiBlok;
    return Container(
      key: ValueKey('jenuh-strip-$kode'),
      color: latar,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 8,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IkonJenuh(k, warna: tinta),
              const SizedBox(width: 8),
              Text(
                k.kata,
                style: HurufSeluler.isi(
                  14,
                  berat: FontWeight.w800,
                  warna: tinta,
                ),
              ),
            ],
          ),
          Text(
            teksHariJenuh(jenuh.umur),
            style: HurufSeluler.isi(13, berat: FontWeight.w800, warna: tinta),
          ),
        ],
      ),
    );
  }
}

class _GarisTanpaData extends CustomPainter {
  const _GarisTanpaData();

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = WarnaSeluler.permukaan3
      ..strokeWidth = 2;
    final y = size.height / 2;
    for (var x = 1.0; x < size.width - 1; x += 9) {
      canvas.drawLine(Offset(x, y), Offset(x + 4, y), cat);
    }
  }

  @override
  bool shouldRepaint(_GarisTanpaData lama) => false;
}
