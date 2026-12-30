import 'package:flutter/material.dart';

import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../adaptor/adaptor_grafik.dart';
import '../domain/model_hasil.dart';
import '../teks/teks_teknikal.dart';
import 'grafik_kartu.dart';
import 'tag_arah.dart';

/// Kartu satu kategori (bagian 6.1 dan 7m): judul dan tag arah, chart, baris
/// label-nilai, catatan kaki. Menampilkan hanya kondisi yang cocok (1 sampai
/// 3); tiap keadaan lain punya kalimat sendiri.
class KartuKategori extends StatelessWidget {
  /// Membuat kartu [kategori] dari [hasil].
  const KartuKategori({
    required this.hasil,
    required this.kategori,
    this.tanggalHitung,
    this.diredupkan = false,
    super.key,
  });

  /// Seluruh hasil saham (bar dan kodenya dipakai chart dan format harga).
  final HasilTeknikalSaham hasil;

  /// Kategori yang ditampilkan.
  final KategoriTeknikal kategori;

  /// Tanggal bar terakhir; bila diberikan, ditulis di kartu ("Dihitung dari
  /// bar 25 Nov") dan dipakai untuk status basi.
  final DateTime? tanggalHitung;

  /// Redup (status basi).
  final bool diredupkan;

  @override
  Widget build(BuildContext context) {
    final h = hasil.hasil[kategori]!;
    final grafik = adaptorGrafik(hasil, kategori);
    final kalimat = kalimatTanpaKondisi(h);
    final judul = judulKategori(kategori);
    final ringkasSemantik = switch (h) {
      Cocok(:final kondisi, :final arahKategori) =>
        '$judul, ${teksArah(arahKategori)}, ${kondisi.map((k) => judulKondisi(k.jenis)).join(', ')}',
      _ => '$judul, ${kalimat ?? ''}',
    };

    Widget isi = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                judul,
                style: ZyText.judulPanel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            _TagKartu(h),
          ],
        ),
        const SizedBox(height: 8),
        if (grafik != null)
          GrafikKartuWidget(grafik, gaya: gayaKartu(kategori)),
        if (grafik != null) const SizedBox(height: 8),
        if (h is Cocok)
          for (final (i, k) in h.kondisi.indexed) ...[
            if (i > 0) const Divider(height: 14, color: ZyColors.line),
            _BarisKondisi(kondisi: k, kode: hasil.kode),
          ]
        else if (kalimat != null)
          _Kalimat(kalimat, galat: h is Galat),
        if (h is DataKurang) const _BarisKosong(),
        if (grafik != null && teksLevelDiLuar(grafik.levelDiLuar) != null) ...[
          const SizedBox(height: 6),
          Text(teksLevelDiLuar(grafik.levelDiLuar)!, style: ZyText.catatan),
        ],
        if (kategori == KategoriTeknikal.bentukHarga) ...[
          const SizedBox(height: 6),
          const Text(catatanBentukBelumLengkap, style: ZyText.catatan),
        ],
        const SizedBox(height: 8),
        Text(catatanKaki(kategori), style: ZyText.catatan),
        if (tanggalHitung != null) ...[
          const SizedBox(height: 4),
          Text(
            'Dihitung dari bar ${teksTanggal(tanggalHitung)}',
            key: const ValueKey('tanggal-hitung'),
            style: ZyText.catatan,
          ),
        ],
      ],
    );
    if (diredupkan) isi = Opacity(opacity: 0.6, child: isi);

    return Semantics(
      container: true,
      label: ringkasSemantik,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ZyColors.panel,
          border: Border.all(color: ZyColors.line),
          borderRadius: BorderRadius.circular(4),
        ),
        child: isi,
      ),
    );
  }
}

class _TagKartu extends StatelessWidget {
  const _TagKartu(this.h);

  final HasilKategori h;

  @override
  Widget build(BuildContext context) => switch (h) {
    Cocok(:final arahKategori) => TagArah(arahKategori),
    TidakAda() => const ZyTag(ZyTagVarian.info, label: 'TIDAK ADA'),
    DataKurang() => const ZyTag(ZyTagVarian.sebagian, label: 'DATA KURANG'),
    Galat() => const ZyTag(ZyTagVarian.kosong, label: 'KOSONG'),
  };
}

class _Kalimat extends StatelessWidget {
  const _Kalimat(this.teks, {this.galat = false});

  final String teks;
  final bool galat;

  @override
  Widget build(BuildContext context) => Text(
    teks,
    style: ZyText.isiTabel.copyWith(
      color: galat ? ZyColors.warn : ZyColors.dim,
    ),
  );
}

/// Nilai kartu data kurang ditulis "-" (aturan d).
class _BarisKosong extends StatelessWidget {
  const _BarisKosong();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: 6),
    child: Text('-', style: ZyText.isiTabelAngka),
  );
}

class _BarisKondisi extends StatelessWidget {
  const _BarisKondisi({required this.kondisi, required this.kode});

  final KondisiTerdeteksi kondisi;
  final String kode;

  @override
  Widget build(BuildContext context) {
    final baris = barisUkuran(kondisi, kode);
    final syarat = barisSyarat(kondisi);
    final keyakinan = teksKeyakinan(kondisi.keyakinan);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            TagArah(kondisi.arah),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                judulKondisi(kondisi.jenis),
                style: ZyText.isiTabel.copyWith(
                  color: ZyColors.text,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (keyakinan != null) Text(keyakinan, style: ZyText.catatan),
          ],
        ),
        if (baris.isNotEmpty) const SizedBox(height: 6),
        for (final b in baris)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    b.label,
                    style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
                  ),
                ),
                Text(b.nilai, style: ZyText.isiTabelAngka),
              ],
            ),
          ),
        if (syarat.isNotEmpty) ...[
          const SizedBox(height: 6),
          for (final s in syarat)
            Text(
              '${s.terpenuhi ? '✓' : '✗'} ${s.teks}${s.inti ? ' (wajib)' : ''}',
              style: ZyText.catatan.copyWith(
                color: s.terpenuhi ? ZyColors.dim : ZyColors.mute,
              ),
            ),
        ],
      ],
    );
  }
}
