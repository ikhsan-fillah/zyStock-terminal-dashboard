import 'package:flutter/material.dart';

import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../adaptor/adaptor_grafik.dart';
import '../domain/model_hasil.dart';
import '../teks/teks_teknikal.dart';
import 'grafik_kartu.dart';
import 'kartu_kategori.dart';

/// DD72. Kartu ringkas satu kategori di sub tab Detail: judul dan kondisi,
/// grafik, lalu paling banyak tiga baris ukuran. Isi lengkap (semua kondisi,
/// syarat, legenda, catatan) ada di [KartuKategori], dibuka lewat "Rincian"
/// (DD6, DD99).
class KartuRingkasTeknikal extends StatelessWidget {
  /// Membuat kartu [kategori] dari [hasil].
  const KartuRingkasTeknikal({
    required this.hasil,
    required this.kategori,
    this.tanggalHitung,
    this.diredupkan = false,
    super.key,
  });

  /// Seluruh hasil saham.
  final HasilTeknikalSaham hasil;

  /// Kategori yang ditampilkan.
  final KategoriTeknikal kategori;

  /// Diberikan saat basi: ditulis "Dihitung dari bar ...".
  final DateTime? tanggalHitung;

  /// Redup (status basi).
  final bool diredupkan;

  /// Tinggi kartu (DD72).
  static const double tinggi = 272;

  /// Tinggi grafik; menyusut sebaris saat tanggal hitung ditulis.
  static const double tinggiGrafik = 154;
  static const double _tinggiBaris = 23;

  @override
  Widget build(BuildContext context) {
    final h = hasil.hasil[kategori]!;
    final judul = judulKategori(kategori);
    final grafik = adaptorGrafik(
      hasil,
      kategori,
      tinggiTotal: tanggalHitung == null
          ? tinggiGrafik
          : tinggiGrafik - _tinggiBaris,
    );
    final kalimat = kalimatTanpaKondisi(h);

    final baris = <(String, String)>[];
    if (h is Cocok) {
      final kondisi = h.kondisi;
      final ukuran = barisUkuran(kondisi.first, hasil.kode);
      final lain = kondisi.length > 1;
      for (final b in ukuran.take(lain ? 2 : 3)) {
        baris.add((b.label, b.nilai));
      }
      if (lain) {
        baris.add((
          'Juga',
          kondisi.skip(1).map((k) => judulKondisi(k.jenis)).join(', '),
        ));
      }
    }

    Widget isi = Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (grafik != null)
            // Legenda tidak digambar di sini; ada di "Rincian".
            SizedBox(
              height: tanggalHitung == null
                  ? tinggiGrafik
                  : tinggiGrafik - _tinggiBaris,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topLeft,
                  maxHeight: double.infinity,
                  child: GrafikKartuWidget(
                    grafik,
                    denganLegenda: false,
                    gaya: gayaKartu(kategori),
                  ),
                ),
              ),
            ),
          if (grafik != null) const SizedBox(height: 4),
          for (final (label, nilai) in baris)
            Container(
              height: _tinggiBaris,
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: ZyColors.rowLine)),
              ),
              child: Row(
                children: [
                  Text(
                    label,
                    style: ZyText.isiTabel.copyWith(color: ZyColors.dim),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      nilai,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ZyText.isiTabelAngka,
                    ),
                  ),
                ],
              ),
            ),
          if (h is! Cocok && kalimat != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                kalimat,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: ZyText.isiTabel.copyWith(
                  color: h is Galat ? ZyColors.warn : ZyColors.dim,
                ),
              ),
            ),
          // Aturan d: kartu kurang data tidak menulis nol.
          if (h is DataKurang) const Text('-', style: ZyText.isiTabelAngka),
          if (tanggalHitung != null)
            Container(
              height: _tinggiBaris,
              alignment: Alignment.centerLeft,
              child: Text(
                'Dihitung dari bar ${teksTanggal(tanggalHitung)}',
                key: const ValueKey('tanggal-hitung'),
                style: ZyText.catatan,
              ),
            ),
        ],
      ),
    );
    if (diredupkan) isi = Opacity(opacity: 0.6, child: isi);

    final ringkasSemantik = switch (h) {
      Cocok(:final kondisi, :final arahKategori) =>
        '$judul, ${teksArah(arahKategori)}, '
            '${kondisi.map((k) => judulKondisi(k.jenis)).join(', ')}',
      _ => '$judul, ${kalimat ?? ''}',
    };

    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: ringkasSemantik,
      child: SizedBox(
        height: tinggi,
        child: ZyPanel(
          judul: judul,
          judulKustom: Text(
            judul,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: ZyText.judulPanel,
          ),
          padding: EdgeInsets.zero,
          aksi: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _TagRingkas(h),
              const SizedBox(width: 8),
              _Rincian(judul: judul, onTap: () => _buka(context)),
            ],
          ),
          child: isi,
        ),
      ),
    );
  }

  void _buka(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (context) => DialogTeknikal(
        label: 'Rincian ${judulKategori(kategori)}',
        child: KartuKategori(
          hasil: hasil,
          kategori: kategori,
          tanggalHitung: tanggalHitung,
          diredupkan: diredupkan,
        ),
      ),
    );
  }
}

/// Tag kepala kartu: simbol arah dan kondisi pertama, berwarna arah
/// (aturan f: simbol dan teks, bukan hanya warna).
class _TagRingkas extends StatelessWidget {
  const _TagRingkas(this.h);

  final HasilKategori h;

  @override
  Widget build(BuildContext context) {
    final k = h;
    if (k is! Cocok) {
      return switch (k) {
        DataKurang() => const ZyTag(ZyTagVarian.sebagian, label: 'DATA KURANG'),
        Galat() => const ZyTag(ZyTagVarian.kosong, label: 'KOSONG'),
        _ => const ZyTag(ZyTagVarian.info, label: 'TIDAK ADA'),
      };
    }
    final (simbol, latar, teks) = switch (k.arahKategori) {
      ArahKondisi.naik => ('▲', ZyColors.tagSegarBg, ZyColors.up),
      ArahKondisi.turun => ('▼', ZyColors.tagNegBg, ZyColors.tagNegFg),
      ArahKondisi.netral => ('◆', ZyColors.tagInfoBg, ZyColors.textBright),
    };
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 210),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: latar,
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          '$simbol ${judulKondisi(k.kondisi.first.jenis)}',
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
          style: ZyText.tag.copyWith(color: teks),
        ),
      ),
    );
  }
}

class _Rincian extends StatelessWidget {
  const _Rincian({required this.judul, required this.onTap});

  final String judul;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ZyFocusable(
    semanticLabel: 'Rincian $judul',
    onTap: onTap,
    builder: (context, hover, _) => Text(
      'Rincian',
      style: ZyText.catatan.copyWith(
        color: ZyColors.accent,
        decoration: hover ? TextDecoration.underline : null,
      ),
    ),
  );
}

/// Dialog isi lengkap sub tab Teknikal saham.
class DialogTeknikal extends StatelessWidget {
  /// Membuat dialog.
  const DialogTeknikal({required this.label, required this.child, super.key});

  /// Judul dialog.
  final String label;

  /// Isi yang bisa digulir.
  final Widget child;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: ZyColors.panel,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(4),
      side: const BorderSide(color: ZyColors.line),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 560, maxHeight: 640),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            child: Row(
              children: [
                Expanded(child: Text(label, style: ZyText.judulPanel)),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Tutup'),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: child,
            ),
          ),
        ],
      ),
    ),
  );
}
