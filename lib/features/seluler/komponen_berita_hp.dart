/// Komponen berita HP: daftar judul, tag sentimen, bilah sentimen, dan pembuka
/// tautan.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/berita/tautan_aman.dart';
import '../../data/models/news_item.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../berita/data_berita.dart';
import '../berita/logika_berita.dart';

/// Keterangan wajib di dekat label sentimen.
const String catatanLabelSentimen =
    'Label sentimen dibuat otomatis oleh model dan bisa keliru; bukan saran '
    'beli atau jual.';

/// Nama label untuk tampilan; null untuk yang belum dinilai.
String? namaSentimen(SentimenLabel label) => switch (label) {
  SentimenLabel.positif => 'Positif',
  SentimenLabel.netral => 'Netral',
  SentimenLabel.negatif => 'Negatif',
  SentimenLabel.belumDinilai => null,
};

/// Membuka tautan yang sudah diperiksa; gagal diberi tahu lewat snackbar.
Future<void> bukaTautanHp(
  BuildContext context,
  Future<bool> Function(Uri) buka,
  Uri uri,
) async {
  final pesan = ScaffoldMessenger.of(context);
  var terbuka = false;
  try {
    terbuka = await buka(uri);
  } on Object {
    terbuka = false;
  }
  if (!terbuka && pesan.mounted) {
    pesan.showSnackBar(
      const SnackBar(content: Text('Tautan tidak bisa dibuka.')),
    );
  }
}

/// Membaca ulang semua sumber berita satu saham.
void cobaLagiBerita(WidgetRef ref, String kode) {
  ref
    ..invalidate(beritaSemuaProvider)
    ..invalidate(beritaKodeProvider(kode))
    ..invalidate(hariDiambilBeritaProvider(kode));
}

/// Titik bulat penanda label (artboard 3).
class TitikSentimen extends StatelessWidget {
  /// Membuat titik.
  const TitikSentimen(this.warna, {super.key});

  /// Warna.
  final Color warna;

  @override
  Widget build(BuildContext context) => Container(
    width: 9,
    height: 9,
    decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
  );
}

/// Tag Positif, Netral, atau Negatif. Selalu berteks, bukan warna saja.
class TagSentimen extends StatelessWidget {
  /// Membuat tag.
  const TagSentimen(this.label, {super.key});

  /// Label (bukan belum dinilai).
  final SentimenLabel label;

  @override
  Widget build(BuildContext context) {
    final (latar, warna) = switch (label) {
      SentimenLabel.positif => (WarnaSeluler.naikTipis, WarnaSeluler.naik),
      SentimenLabel.negatif => (WarnaSeluler.turunTipis, WarnaSeluler.turun),
      _ => (WarnaSeluler.permukaan2, WarnaSeluler.teks2),
    };
    return TagSeluler(
      namaSentimen(label) ?? '-',
      latar: latar,
      warna: warna,
      depan: label == SentimenLabel.netral
          ? IkonSeluler(JenisIkon.netral, ukuran: 11, tebal: 2.6, warna: warna)
          : TitikSentimen(warna),
    );
  }
}

/// Judul-judul dalam satu kartu. Judul tanpa penilaian tampil tanpa label.
class DaftarJudulBerita extends ConsumerWidget {
  /// Membuat daftar.
  const DaftarJudulBerita(this.berita, {super.key});

  /// Judul yang ditampilkan.
  final List<NewsItem> berita;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final buka = ref.watch(bukaTautanProvider);
    return Material(
      color: WarnaSeluler.permukaan,
      borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, b) in berita.indexed) ...[
            if (i > 0) const Divider(height: 1, color: WarnaSeluler.garis),
            _Judul(b, buka),
          ],
        ],
      ),
    );
  }
}

class _Judul extends StatelessWidget {
  const _Judul(this.berita, this.buka);

  final NewsItem berita;
  final Future<bool> Function(Uri) buka;

  @override
  Widget build(BuildContext context) {
    // Alamat berita dari luar: hanya http dan https yang dibuka.
    final uri = uriAman(berita.url);
    final ketuk = uri == null ? null : () => bukaTautanHp(context, buka, uri);
    final label = labelEfektif(berita);
    final nama = namaSentimen(label);
    final sumber = (berita.source?.trim().isEmpty ?? true)
        ? '-'
        : berita.source!.trim();
    return Semantics(
      container: true,
      link: uri != null,
      label: [
        berita.title,
        sumber,
        if (nama != null) 'sentimen $nama',
        if (uri == null) pesanTautanTidakAman,
      ].join('. '),
      excludeSemantics: true,
      onTap: ketuk,
      child: InkWell(
        onTap: ketuk,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                berita.title,
                style: HurufSeluler.isi(
                  16,
                  berat: FontWeight.w700,
                  warna: uri == null ? WarnaSeluler.teks2 : WarnaSeluler.teks,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text(
                    sumber,
                    style: HurufSeluler.isi(
                      13,
                      berat: FontWeight.w600,
                      warna: WarnaSeluler.teks3,
                    ),
                  ),
                  if (nama != null) TagSentimen(label),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bilah bersegmen sentimen. Segmen berjumlah 0 tidak digambar; yang belum
/// dinilai berupa garis tepi tipis, bukan warna netral.
class BilahSentimen extends StatelessWidget {
  /// Membuat bilah.
  const BilahSentimen(this.r, {this.diLavender = false, super.key});

  /// Hitungan.
  final RingkasanSentimen r;

  /// Apakah digambar di atas petak lavender (artboard 19).
  final bool diLavender;

  @override
  Widget build(BuildContext context) {
    Widget segmen(int n, Color? isi, [Color? garis]) => Expanded(
      flex: n,
      child: Container(
        decoration: BoxDecoration(
          color: isi,
          border: garis == null ? null : Border.all(color: garis, width: 2),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
    const ink = WarnaSeluler.dasar;
    final bagian = [
      if (r.positif > 0)
        segmen(r.positif, diLavender ? ink : WarnaSeluler.naik),
      if (r.netral > 0)
        segmen(
          r.netral,
          diLavender ? WarnaSeluler.garisDiLavender : WarnaSeluler.permukaan3,
        ),
      if (r.negatif > 0)
        diLavender
            ? segmen(r.negatif, null, ink)
            : segmen(r.negatif, WarnaSeluler.turun),
      if (r.belumDinilai > 0)
        segmen(
          r.belumDinilai,
          null,
          diLavender ? WarnaSeluler.garisDiLavender : WarnaSeluler.teks3,
        ),
    ];
    return SizedBox(
      height: 14,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, s) in bagian.indexed) ...[
            if (i > 0) const SizedBox(width: 3),
            s,
          ],
        ],
      ),
    );
  }
}
