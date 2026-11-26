/// Isi satu sub tab Teknikal: label, judul, pengantar, tag DATA CONTOH,
/// seksi per kelompok berisi grid kartu, panel Sumber/Bukti, dan catatan
/// kaki. Termasuk keadaan memuat dan galat.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import 'data_teknikal.dart';
import 'kartu_contoh.dart';
import 'model_contoh.dart';

/// Ukuran tata letak halaman Teknikal (artboard lebar 1440).
abstract final class UkuranHalamanTeknikal {
  /// Padding halaman.
  static const double padding = 16;

  /// Lebar isi terbesar. USULAN: supaya kartu tidak terlalu lebar di layar
  /// sangat lebar.
  static const double lebarMaks = 1440;

  /// Di bawah lebar isi ini kolom turun menjadi paling banyak 2. USULAN.
  static const double batasDuaKolom = 1100;

  /// Di bawah lebar isi ini kolom turun menjadi 1. USULAN.
  static const double batasSatuKolom = 640;

  /// Jumlah kolom bawaan per sub tab (tabel 4.2).
  static int kolomBawaan(SubTabTeknikal sub) => switch (sub) {
    SubTabTeknikal.chart || SubTabTeknikal.macd => 3,
    SubTabTeknikal.stochRsi => 2,
  };

  /// Jarak antarkartu (Stoch RSI 12, lainnya 10).
  static double jarakKartu(SubTabTeknikal sub) =>
      sub == SubTabTeknikal.stochRsi ? 12 : 10;

  /// Jumlah kolom untuk [sub] pada lebar isi [lebar].
  static int kolom(SubTabTeknikal sub, double lebar) {
    final bawaan = kolomBawaan(sub);
    if (lebar < batasSatuKolom) return 1;
    if (lebar < batasDuaKolom) return bawaan < 2 ? bawaan : 2;
    return bawaan;
  }
}

/// Isi sub tab [sub], dimuat dari aset.
class TampilanHalamanContoh extends ConsumerWidget {
  /// Membuat isi sub tab.
  const TampilanHalamanContoh(this.sub, {super.key});

  /// Sub tab yang ditampilkan.
  final SubTabTeknikal sub;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(halamanTeknikalProvider(sub))
        .when(
          data: (h) => _Isi(h),
          loading: () => const Center(
            child: SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: ZyColors.mute,
              ),
            ),
          ),
          error: (e, _) => Padding(
            padding: const EdgeInsets.all(UkuranHalamanTeknikal.padding),
            child: Align(
              alignment: Alignment.topCenter,
              child: ZyEmptyState(
                key: const ValueKey('galat-teknikal'),
                judul: 'Data contoh ${sub.label} gagal dimuat',
                penjelasan: e is GalatAsetContoh
                    ? '${e.pesan}. Grafik tidak ditampilkan.'
                    : 'File aset tidak bisa dibaca. Grafik tidak ditampilkan.',
                tag: const ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIMUAT'),
              ),
            ),
          ),
        );
  }
}

class _Isi extends StatelessWidget {
  const _Isi(this.siap);

  final HalamanSiap siap;

  @override
  Widget build(BuildContext context) {
    final h = siap.halaman;
    final sub = h.subTab;
    final kaki = h.catatanKaki;
    return SingleChildScrollView(
      key: ValueKey('gulir-teknikal-${sub.kode}'),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 22),
      child: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: UkuranHalamanTeknikal.lebarMaks,
          ),
          child: LayoutBuilder(
            builder: (context, batas) {
              final kolom = UkuranHalamanTeknikal.kolom(sub, batas.maxWidth);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Kepala(h),
                  for (final (nama, kartu) in h.seksi) ...[
                    const SizedBox(height: 16),
                    _JudulSeksi('${nama.toUpperCase()} · ${kartu.length}'),
                    const SizedBox(height: 8),
                    _Grid(
                      kartu: [for (final k in kartu) siap.kartu[k.id]!],
                      kolom: kolom,
                      jarak: UkuranHalamanTeknikal.jarakKartu(sub),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _PanelSumber(h),
                  if (kaki != null) ...[
                    const SizedBox(height: 10),
                    Text(kaki, style: ZyText.catatan),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Kepala extends StatelessWidget {
  const _Kepala(this.h);

  final HalamanContoh h;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label, judul, dan pengantar mengikuti artboard 7e; tag DATA CONTOH
        // wajib (dokumen bagian 2) dan diletakkan di samping label (USULAN).
        // Field `catatan` di JSON adalah catatan untuk pengembang, jadi tidak
        // ditampilkan.
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              h.subTab == SubTabTeknikal.chart
                  ? 'TAB TEKNIKAL · BENTUK CHART'
                  : 'TAB TEKNIKAL · BENTUK INDIKATOR',
              style: ZyText.catatan.copyWith(fontSize: 10, letterSpacing: 0.8),
            ),
            const ZyTag(
              ZyTagVarian.sebagian,
              key: ValueKey('tag-data-contoh'),
              label: 'DATA CONTOH',
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          h.judul,
          style: ZyText.judulIsi.copyWith(fontSize: 20, height: 1.25),
        ),
        const SizedBox(height: 4),
        Text(
          h.pengantar,
          style: ZyText.isiTabelRapat.copyWith(
            color: ZyColors.textBright,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}

class _JudulSeksi extends StatelessWidget {
  const _JudulSeksi(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      child: Text(
        teks,
        style: ZyText.panelJudul.copyWith(fontSize: 12, letterSpacing: 0.7),
      ),
    );
  }
}

/// Grid kartu: baris berisi [kolom] kartu sama lebar dan sama tinggi.
class _Grid extends StatelessWidget {
  const _Grid({required this.kartu, required this.kolom, required this.jarak});

  final List<KartuSiap> kartu;
  final int kolom;
  final double jarak;

  @override
  Widget build(BuildContext context) {
    final baris = <Widget>[];
    for (var i = 0; i < kartu.length; i += kolom) {
      if (i > 0) baris.add(SizedBox(height: jarak));
      baris.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < kolom; j++) ...[
                if (j > 0) SizedBox(width: jarak),
                Expanded(
                  child: i + j < kartu.length
                      ? TampilanKartuContoh(kartu[i + j])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: baris,
    );
  }
}

class _PanelSumber extends StatelessWidget {
  const _PanelSumber(this.h);

  final HalamanContoh h;

  @override
  Widget build(BuildContext context) {
    final gaya = ZyText.isiTabelRapat.copyWith(
      fontSize: 11,
      color: ZyColors.textBright,
      height: 1.5,
    );
    return Container(
      key: const ValueKey('panel-sumber-teknikal'),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: ZyColors.panel,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            h.judulPanelSumber.toUpperCase(),
            style: ZyText.catatan.copyWith(fontSize: 10, letterSpacing: 0.8),
          ),
          const SizedBox(height: 2),
          for (final s in h.sumber) ...[
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                children: [
                  if (s.judul != null)
                    TextSpan(
                      text: s.judul,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: ZyColors.text,
                      ),
                    ),
                  TextSpan(text: _sambung(s)),
                ],
              ),
              style: gaya,
            ),
          ],
        ],
      ),
    );
  }

  /// Isi setelah judul tebal: tanpa spasi bila isi diawali tanda baca.
  static String _sambung(SumberContoh s) {
    if (s.judul == null) return s.isi;
    final awal = s.isi.isEmpty ? '' : s.isi[0];
    return const {':', ',', '.', ';'}.contains(awal) ? s.isi : ' ${s.isi}';
  }
}
