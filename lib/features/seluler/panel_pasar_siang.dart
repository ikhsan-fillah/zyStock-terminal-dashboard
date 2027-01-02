/// Tab IHSG mode siang (MI3, MI7): IHSG dengan grafik hari ini, dan Pasar
/// (naik, tetap, turun). Angka dari harga siang; hanya membaca.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../core/buy_sell/status_siang.dart';
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/catatan_maju.dart' show LingkupDaftar;
import '../../data/models/harga_siang.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../utama/data_utama.dart';
import 'data_daftar_saham.dart';
import 'data_ihsg_seluler.dart';
import 'garis_hari.dart';
import 'komponen_ihsg.dart';

/// Kotak pesan kunyit di bawah kepala siang.
class PesanSiang extends StatelessWidget {
  /// Membuat kotak.
  const PesanSiang(this.teks, {super.key});

  /// Isi.
  final String teks;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    decoration: BoxDecoration(
      color: WarnaSeluler.kunyitTipis,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      teks,
      style: HurufSeluler.isi(
        14,
        berat: FontWeight.w600,
        warna: WarnaSeluler.kunyit,
      ),
    ),
  );
}

/// Pesan untuk status `sebagian` dan `basi`; null bila tidak perlu.
String? pesanStatusSiang(DataSiang siang, DateTime jam) {
  switch (siang.status) {
    case FreshnessStatus.basi:
      return 'Harga berhenti di ${jamWib(jam)} WIB.';
    case FreshnessStatus.sebagian:
      PutaranSiang? akhir;
      for (final p in siang.putaran) {
        if (p.diolah == null) continue;
        if (akhir == null || p.dikirim.isAfter(akhir.dikirim)) akhir = p;
      }
      if (akhir == null) return null;
      final belum = akhir.belum.isEmpty
          ? akhir.gagal ?? 0
          : akhir.belum.where((k) => k != kodeIhsgYahoo).length;
      if (belum <= 0) return null;
      final total =
          akhir.diminta - (siang.harga.containsKey(kodeIhsgYahoo) ? 1 : 0);
      return '$belum dari $total saham belum terambil pada putaran terakhir. '
          'Harganya memakai yang sebelumnya.';
    case FreshnessStatus.segar:
    case FreshnessStatus.kosong:
    case FreshnessStatus.dimatikan:
      return null;
  }
}

/// MI7. IHSG siang dari baris `^JKSE`; tanpa baris itu memakai penutupan.
class KepalaIhsgSiang extends ConsumerWidget {
  /// Membuat kepala.
  const KepalaIhsgSiang(this.jam, {super.key});

  /// Waktu harga saham terbaru.
  final DateTime jam;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final siang = ref.watch(siangProvider);
    final baris = siang.harga[kodeIhsgYahoo];
    final h =
        baris != null &&
            !baris.janggal &&
            kunciHari(baris.tanggal) == kunciHari(siang.hariIni)
        ? baris
        : null;
    final tutup = ref.watch(ringkasanIhsgProvider).value;
    final harga = h?.harga ?? tutup?.tutup;
    final persen = h == null ? tutup?.persen : persenSiang(h, siang.hariIni);
    final keterangan = h != null
        ? 'Harga ${jamWib(h.waktuHarga)} WIB, '
              '${teksUmurHarga(h.waktuHarga, siang.sekarang)}'
        : tutup?.tanggal == null
        ? '-'
        : 'Penutupan ${tanggalSingkat(tutup!.tanggal!)}';
    final pesan = pesanStatusSiang(siang, h?.waktuHarga ?? jam);
    final redup = siang.status == FreshnessStatus.basi;
    final potret = h == null
        ? const <PotretSiang>[]
        : ref.watch(potretSiangProvider(kodeIhsgYahoo)).value ?? const [];
    final dasar = h?.tutupKemarin;
    final acuan = ref.watch(tanggalAcuanProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TagStatus(siang.status),
        ),
        const SizedBox(height: 8),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12,
          runSpacing: 8,
          children: [
            Semantics(
              header: true,
              child: Text(labelIhsg, style: HurufSeluler.judul(64)),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formatDesimal(harga, 2),
                  style: HurufSeluler.judul(
                    32,
                    warna: redup ? WarnaSeluler.teks2 : WarnaSeluler.teks,
                  ),
                ),
                TeksPerubahan(persen: persen, ukuran: 15),
              ],
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          keterangan,
          style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2),
        ),
        if (pesan != null) ...[const SizedBox(height: 14), PesanSiang(pesan)],
        if (potret.isNotEmpty && dasar != null) ...[
          const SizedBox(height: 16),
          GrafikIhsgSiang(
            potret,
            dasar: dasar,
            naik: (persen ?? 0) >= 0,
            label:
                'Penutupan '
                '${acuan == null ? '' : '${tanggalSingkat(acuan)} '}'
                '${formatDesimal(dasar, 2)}',
          ),
        ],
      ],
    );
  }
}

/// MI7. Grafik hari ini 09.00 sampai 16.15; istirahat jadi jeda berlabel.
class GrafikIhsgSiang extends StatelessWidget {
  /// Membuat grafik.
  const GrafikIhsgSiang(
    this.potret, {
    required this.dasar,
    required this.naik,
    required this.label,
    super.key,
  });

  /// Potret hari ini.
  final List<PotretSiang> potret;

  /// Penutupan sebelumnya.
  final double dasar;

  /// Warna garis.
  final bool naik;

  /// Label garis putus-putus.
  final String label;

  @override
  Widget build(BuildContext context) {
    final kecil = HurufSeluler.isi(12, warna: WarnaSeluler.teks3);
    Widget sumbu(int menit, String teks) => Align(
      // Sisi kiri label di posisi waktunya.
      alignment: Alignment(menit / menitSesiHari * 2 - 1, 0),
      child: ExcludeSemantics(child: Text(teks, style: kecil)),
    );
    return Semantics(
      container: true,
      label:
          'Grafik IHSG hari ini, ${naik ? 'di atas' : 'di bawah'} $label',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            textAlign: TextAlign.end,
            style: HurufSeluler.isi(13, berat: FontWeight.w700),
          ),
          SizedBox(
            height: 150,
            child: CustomPaint(
              painter: _PelukisIhsg(potret, dasar: dasar, naik: naik),
            ),
          ),
          const SizedBox(height: 6),
          Stack(
            children: [
              sumbu(0, '09.00'),
              sumbu(180, '12.00'),
              sumbu(270, '13.30'),
              sumbu(menitSesiHari, '16.15'),
            ],
          ),
          Align(
            alignment: const Alignment(0.02, 0),
            child: Text('istirahat', style: kecil),
          ),
        ],
      ),
    );
  }
}

class _PelukisIhsg extends CustomPainter {
  const _PelukisIhsg(this.potret, {required this.dasar, required this.naik});

  final List<PotretSiang> potret;
  final double dasar;
  final bool naik;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Rect.fromLTRB(
        size.width * 180 / menitSesiHari,
        0,
        size.width * 270 / menitSesiHari,
        size.height,
      ),
      Paint()..color = WarnaSeluler.permukaan,
    );
    var bawah = dasar, atas = dasar;
    for (final p in potret) {
      if (p.harga < bawah) bawah = p.harga;
      if (p.harga > atas) atas = p.harga;
    }
    if (atas == bawah) {
      atas += 1;
      bawah -= 1;
    }
    double y(double v) => 6 + (atas - v) / (atas - bawah) * (size.height - 12);
    double x(DateTime t) => posisiSesi(t) * size.width;
    final warna = naik ? WarnaSeluler.naik : WarnaSeluler.turun;

    // Satu ruas per sesi: titik tidak disambung melewati jeda.
    final ruas = <List<PotretSiang>>[];
    for (final p in potret) {
      if (ruas.isEmpty ||
          p.waktuHarga.difference(ruas.last.last.waktuHarga) >
              jedaPutusGaris) {
        ruas.add([p]);
      } else {
        ruas.last.add(p);
      }
    }
    for (final r in ruas) {
      final garis = Path()..moveTo(x(r.first.waktuHarga), y(r.first.harga));
      for (final p in r.skip(1)) {
        garis.lineTo(x(p.waktuHarga), y(p.harga));
      }
      final isi = Path.from(garis)
        ..lineTo(x(r.last.waktuHarga), y(dasar))
        ..lineTo(x(r.first.waktuHarga), y(dasar))
        ..close();
      canvas.drawPath(isi, Paint()..color = warna.withValues(alpha: 0.12));
      canvas.drawPath(
        garis,
        Paint()
          ..color = warna
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    final putus = Paint()
      ..color = WarnaSeluler.teks3
      ..strokeWidth = 1;
    for (var i = 0.0; i < size.width; i += 10) {
      canvas.drawLine(Offset(i, y(dasar)), Offset(i + 5, y(dasar)), putus);
    }
    final ujung = potret.last;
    canvas.drawCircle(
      Offset(x(ujung.waktuHarga), y(ujung.harga)),
      4.5,
      Paint()..color = warna,
    );
  }

  @override
  bool shouldRepaint(_PelukisIhsg lama) =>
      lama.potret != potret || lama.dasar != dasar || lama.naik != naik;
}

/// MI3. Pasar: jumlah saham naik, tetap, turun. IHSG tidak ikut (MU7).
class KartuPasar extends ConsumerWidget {
  /// Membuat bagian.
  const KartuPasar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final butir = ref.watch(butirDaftarProvider(LingkupDaftar.semua));
    final jam = ref.watch(jamSiangProvider);
    final acuan = ref.watch(tanggalAcuanProvider);
    var naik = 0, tetap = 0, turun = 0;
    final tanpa = <String>[];
    for (final b in butir) {
      switch (ArahHarga.dari(b.persen)) {
        case ArahHarga.naik:
          naik++;
        case ArahHarga.netral:
          tetap++;
        case ArahHarga.turun:
          turun++;
        case null:
          tanpa.add(b.kode);
      }
    }
    if (naik + tetap + turun == 0) return const SizedBox.shrink();
    final total = naik + tetap + turun;

    Widget balok(int n, Color latar, Color tinta) => Expanded(
      // Balok kecil tetap terbaca.
      flex: n * 100 < total * 12 ? total * 12 : n * 100,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: latar,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          '$n',
          style: HurufSeluler.isi(15, berat: FontWeight.w800, warna: tinta),
        ),
      ),
    );
    Widget kata(String teks, ArahHarga? a) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (a != null) ...[
          IkonArahSembunyi(a),
          const SizedBox(width: 4),
        ],
        Text(
          teks,
          style: HurufSeluler.isi(
            13,
            berat: FontWeight.w700,
            warna: a?.warna ?? WarnaSeluler.teks2,
          ),
        ),
      ],
    );
    final belum = jam == null || tanpa.isEmpty ? null : _teksBelum(tanpa);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KepalaBagianIhsg(
          judul: 'Pasar',
          keterangan: jam != null
              ? 'harga ${jamWib(jam)}'
              : acuan == null
              ? null
              : 'penutupan ${tanggalSingkat(acuan)}',
        ),
        const SizedBox(height: BentukSeluler.antarKartu),
        MergeSemantics(
          child: Semantics(
            label: '$naik naik, $tetap tetap, $turun turun',
            child: ExcludeSemantics(
              child: Column(
                children: [
                  Row(
                    children: [
                      balok(naik, WarnaSeluler.naik, WarnaSeluler.dasar),
                      const SizedBox(width: 4),
                      balok(tetap, WarnaSeluler.permukaan3, WarnaSeluler.teks),
                      const SizedBox(width: 4),
                      balok(turun, WarnaSeluler.turun, WarnaSeluler.dasar),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 16,
                    children: [
                      kata('naik', ArahHarga.naik),
                      kata('tetap', null),
                      kata('turun', ArahHarga.turun),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        if (belum != null) ...[
          const SizedBox(height: 10),
          Text(belum, style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3)),
        ],
      ],
    );
  }

  static String _teksBelum(List<String> kode) {
    final n = kode.length;
    final nama = n == 1
        ? kode.first
        : n <= 4
        ? '${kode.sublist(0, n - 1).join(', ')} dan ${kode.last}'
        : '${kode.take(4).join(', ')} dan ${n - 4} lainnya';
    return '$n saham belum ada transaksi hari ini: $nama.';
  }
}

/// Ikon arah tanpa label sendiri; katanya sudah ditulis di sampingnya.
class IkonArahSembunyi extends StatelessWidget {
  /// Membuat ikon.
  const IkonArahSembunyi(this.arah, {this.ukuran = 14, this.warna, super.key});

  /// Arah.
  final ArahHarga arah;

  /// Sisi ikon.
  final double ukuran;

  /// Warna pengganti.
  final Color? warna;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: PenandaArah(arah, ukuran: ukuran, warna: warna),
  );
}
