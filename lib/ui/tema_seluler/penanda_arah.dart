/// Penanda arah harga di HP. PUTUSAN 6 Des 2026: ▲▼ diganti ikon garis tren,
/// tanda +/− tetap, netral tetap ◆. Warna bukan satu-satunya penanda (aturan
/// f): bentuk ikon, tanda, dan label pembaca layar ikut membedakan.
library;

import 'package:flutter/widgets.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/perubahan.dart';
import 'huruf_seluler.dart';
import 'ikon_seluler.dart';
import 'warna_seluler.dart';

/// Arah sebuah selisih.
enum ArahHarga {
  /// Selisih positif.
  naik('naik', JenisIkon.trenNaik, WarnaSeluler.naik),

  /// Selisih negatif.
  turun('turun', JenisIkon.trenTurun, WarnaSeluler.turun),

  /// Selisih nol (setelah dibulatkan seperti yang ditampilkan).
  netral('netral', JenisIkon.netral, WarnaSeluler.teks2);

  const ArahHarga(this.kata, this.ikon, this.warna);

  /// Kata untuk pembaca layar.
  final String kata;

  /// Ikon bentuk.
  final JenisIkon ikon;

  /// Warna bawaan di atas latar gelap.
  final Color warna;

  /// Arah dari [selisih] yang ditampilkan dengan [digit] desimal, atau null
  /// bila datanya tidak ada (bukan netral, aturan d).
  static ArahHarga? dari(double? selisih, {int digit = 2}) {
    final bulat = bulatkanUntukTampil(selisih, digit);
    if (bulat == null) return null;
    if (bulat > 0) return ArahHarga.naik;
    if (bulat < 0) return ArahHarga.turun;
    return ArahHarga.netral;
  }
}

/// Ikon arah berlabel pembaca layar.
class PenandaArah extends StatelessWidget {
  /// Membuat penanda.
  const PenandaArah(this.arah, {this.ukuran = 18, this.warna, super.key});

  /// Arah.
  final ArahHarga arah;

  /// Sisi ikon.
  final double ukuran;

  /// Warna pengganti (mis. tinta di atas lavender).
  final Color? warna;

  @override
  Widget build(BuildContext context) => Semantics(
    label: arah.kata,
    child: IkonSeluler(
      arah.ikon,
      ukuran: ukuran,
      tebal: 2.6,
      warna: warna ?? arah.warna,
    ),
  );
}

/// Perubahan harga: ikon arah, selisih bertanda, dan persen bertanda, mis.
/// "+62,10 (+0,84%)". Tanpa data ditulis "-" tanpa ikon.
class TeksPerubahan extends StatelessWidget {
  /// Membuat teks perubahan. [selisih] boleh null bila hanya persen yang
  /// ditampilkan.
  const TeksPerubahan({
    required this.persen,
    this.selisih,
    this.digitSelisih = 2,
    this.ukuran = 15,
    this.warna,
    this.akhiran,
    super.key,
  });

  /// Perubahan dalam persen.
  final double? persen;

  /// Selisih harga.
  final double? selisih;

  /// Desimal selisih (2 untuk indeks, 0 untuk saham).
  final int digitSelisih;

  /// Ukuran huruf.
  final double ukuran;

  /// Warna pengganti untuk teks dan ikon.
  final Color? warna;

  /// Teks biasa sesudah angka, mis. keterangan hari.
  final String? akhiran;

  @override
  Widget build(BuildContext context) {
    final arah = ArahHarga.dari(persen);
    final isi = arah == null
        ? teksKosong
        : selisih == null
        ? formatPersen(persen, 2)
        : '${formatTanda(selisih, digitSelisih)} (${formatPersen(persen, 2)})';
    final warnaPakai = warna ?? arah?.warna ?? WarnaSeluler.teks2;
    final gaya = HurufSeluler.isi(
      ukuran,
      berat: FontWeight.w700,
      warna: warnaPakai,
    );
    // Satu butir bagi pembaca layar: "naik +0,84%", bukan dua ketukan.
    return MergeSemantics(
      child: Wrap(
        spacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (arah != null)
            PenandaArah(
              arah,
              ukuran: MediaQuery.textScalerOf(context).scale(ukuran) * 1.2,
              warna: warnaPakai,
            ),
          Text(isi, style: gaya),
          if (akhiran != null)
            Text(
              akhiran!,
              style: HurufSeluler.isi(
                ukuran,
                warna: warna ?? WarnaSeluler.teks2,
              ),
            ),
        ],
      ),
    );
  }
}
