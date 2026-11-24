import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/berita/tautan_aman.dart';
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../data/models/news_item.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_change_text.dart';
import '../../ui/komponen/zy_kv_row.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../utama/data_utama.dart';
import 'data_berita.dart';
import 'logika_berita.dart';
import 'tanda_sentimen.dart';

/// Keterangan wajib di bawah "Harga di sekitar berita".
const String keteranganHargaBerita =
    'Hanya urutan waktu. Ini bukan bukti bahwa berita yang menggerakkan harga.';

/// Pesan untuk berita tanpa kode saham.
const String pesanTanpaHarga = 'Tidak ada harga yang dikaitkan.';

/// Label kecil berhuruf kapital (gaya `.lb` di kanvas Berita).
final TextStyle _gayaLabel = ZyText.catatan.copyWith(
  fontWeight: FontWeight.w600,
  letterSpacing: 0.63,
);

/// Isi pratinjau satu berita (kanvas Berita): judul, sumber dan waktu WIB,
/// kode dan sentimen, cuplikan RSS (hanya bila ada, tanpa tag HTML), ringkasan
/// AI (hanya bila ada, dengan tag USULAN), tombol buka tautan, dan harga di
/// sekitar berita.
class IsiPratinjauBerita extends ConsumerWidget {
  /// Membuat pratinjau untuk [berita].
  const IsiPratinjauBerita({required this.berita, super.key});

  /// Berita yang ditampilkan.
  final NewsItem berita;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uri = uriAman(berita.url);
    final cuplikan = bersihkanCuplikan(berita.cuplikan);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          berita.title,
          style: ZyText.judulIsi.copyWith(fontSize: 15, height: 1.35),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Flexible(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: ZyColors.rowSel,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: ZyColors.lineControl),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  child: Text(
                    berita.source ?? teksKosong,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.tag.copyWith(color: ZyColors.textBright),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              formatTerbitPratinjau(berita.publishedAt),
              maxLines: 1,
              style: ZyText.isiTabelRapat.copyWith(
                fontSize: 11,
                color: ZyColors.dim,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Text('Saham', style: ZyText.catatan),
            const SizedBox(width: 8),
            Text(
              kodeTampil(berita),
              style: ZyText.isiTabelAngka.copyWith(
                color: kodeTampil(berita) == teksKosong
                    ? ZyColors.mute
                    : ZyColors.accent,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            TandaSentimen(labelEfektif(berita)),
          ],
        ),
        if (cuplikan != null) ...[
          const SizedBox(height: 12),
          _Kotak(judul: 'CUPLIKAN RSS', isi: cuplikan),
        ],
        if (berita.ringkasanAi != null) ...[
          const SizedBox(height: 8),
          _Kotak(
            judul: 'RINGKASAN AI',
            warnaJudul: ZyColors.ml,
            garis: ZyColors.lineControl,
            tag: const ZyTag(ZyTagVarian.kandidat, label: 'USULAN · MODEL AI'),
            isi: berita.ringkasanAi!,
            catatan:
                'Model ${berita.namaModel ?? teksKosong} · prompt '
                '${berita.versiPrompt ?? teksKosong}',
          ),
        ],
        const SizedBox(height: 10),
        ZyButton(
          label: 'Buka di situs sumber ↗',
          semanticLabel: 'Buka tautan berita di browser',
          penuh: true,
          onPressed: uri == null
              ? null
              : () => ref.read(bukaTautanProvider)(uri),
        ),
        if (uri == null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              pesanTautanTidakAman,
              style: ZyText.catatan.copyWith(color: ZyColors.warn),
            ),
          ),
        const SizedBox(height: 14),
        Text('HARGA DI SEKITAR BERITA', style: _gayaLabel),
        const SizedBox(height: 6),
        _HargaSekitar(berita: berita),
        const SizedBox(height: 4),
        const Text(keteranganHargaBerita, style: ZyText.catatan),
      ],
    );
  }
}

class _Kotak extends StatelessWidget {
  const _Kotak({
    required this.judul,
    required this.isi,
    this.tag,
    this.catatan,
    this.warnaJudul,
    this.garis,
  });

  final String judul;
  final String isi;
  final Widget? tag;
  final String? catatan;
  final Color? warnaJudul;
  final Color? garis;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: ZyColors.bg1,
      border: Border.all(color: garis ?? ZyColors.line),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              judul,
              style: ZyText.catatan.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: warnaJudul ?? ZyColors.mute,
              ),
            ),
            if (tag != null) ...[const SizedBox(width: 6), tag!],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          isi,
          style: ZyText.isiTabelRapat.copyWith(
            height: 1.55,
            color: ZyColors.textBright,
          ),
        ),
        if (catatan != null) ...[
          const SizedBox(height: 4),
          Text(catatan!, style: ZyText.catatan),
        ],
      ],
    ),
  );
}

class _HargaSekitar extends ConsumerWidget {
  const _HargaSekitar({required this.berita});

  final NewsItem berita;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = berita.kodeSaham;
    final tanggal = tanggalTerbit(berita);
    if (kode == null || tanggal == null) {
      return const Text(pesanTanpaHarga, style: ZyText.isiTabelRapat);
    }
    return ref
        .watch(barUtamaProvider(kode))
        .when(
          loading: () => const Text('Memuat harga…', style: ZyText.catatan),
          error: (_, _) =>
              const Text('Harga belum bisa dimuat.', style: ZyText.catatan),
          data: (bar) {
            final h = hargaSekitarBerita([
              for (final b in bar) (tanggal: b.tradeDate, tutup: b.close),
            ], tanggal);
            if (h == null) {
              return const Text(
                'Belum ada data harga pada tanggal berita.',
                style: ZyText.isiTabelRapat,
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 88,
                  width: double.infinity,
                  child: Semantics(
                    label:
                        'Grafik harga tutup di sekitar tanggal berita '
                        '${labelKode(kode)}',
                    image: true,
                    excludeSemantics: true,
                    child: CustomPaint(painter: _PelukisSekitar(h)),
                  ),
                ),
                _BarisUbah(
                  label: 'Tutup hari berita vs hari sebelumnya',
                  nilai: h.perubahanHariBerita,
                ),
                _BarisUbah(
                  label:
                      'Tutup ${HargaSekitarBerita.hariSesudah} hari bursa '
                      'sesudahnya vs hari berita',
                  nilai: h.perubahanSesudah,
                ),
              ],
            );
          },
        );
  }
}

class _BarisUbah extends StatelessWidget {
  const _BarisUbah({required this.label, required this.nilai});

  final String label;
  final double? nilai;

  @override
  Widget build(BuildContext context) {
    final arah = ZyArah.dari(nilai);
    return ZyKvRow(
      label: label,
      tinggi: 24,
      nilaiWidget: arah == ZyArah.kosong
          ? const Text(teksKosong, style: ZyText.isiTabelAngka)
          : ZyChangeText(
              arah: arah,
              besaran: '${formatDesimal(nilai!.abs(), 2)}%',
            ),
    );
  }
}

/// Garis tutup di sekitar berita dengan penanda tegak putus-putus pada hari
/// berita dan tulisan "berita terbit" (kanvas Berita).
class _PelukisSekitar extends CustomPainter {
  const _PelukisSekitar(this.h);

  final HargaSekitarBerita h;

  @override
  void paint(Canvas canvas, Size size) {
    final n = h.tutup;
    if (n.length < 2) return;
    var rendah = n.first;
    var tinggi = n.first;
    for (final v in n) {
      if (v < rendah) rendah = v;
      if (v > tinggi) tinggi = v;
    }
    final rentang = tinggi - rendah;
    // Area gambar: 6 px dari atas sampai 68 px; sisanya untuk tulisan.
    const atas = 6.0;
    const bawah = 68.0;
    double x(int i) => 8 + (size.width - 16) * i / (n.length - 1);
    double y(double v) => rentang == 0
        ? (atas + bawah) / 2
        : atas + (1 - (v - rendah) / rentang) * (bawah - atas);
    final mx = x(h.indeksBerita);

    // Penanda tegak putus-putus.
    final garis = Paint()
      ..color = ZyColors.warn
      ..strokeWidth = 1;
    for (double d = 4; d < 72; d += 6) {
      canvas.drawLine(Offset(mx, d), Offset(mx, d + 3), garis);
    }

    final jalur = Path();
    for (var i = 0; i < n.length; i++) {
      i == 0 ? jalur.moveTo(x(i), y(n[i])) : jalur.lineTo(x(i), y(n[i]));
    }
    canvas.drawPath(
      jalur,
      Paint()
        ..color = ZyColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      Offset(mx, y(n[h.indeksBerita])),
      3.5,
      Paint()..color = ZyColors.warn,
    );

    final tulisan = TextPainter(
      text: const TextSpan(
        text: 'berita terbit',
        style: TextStyle(
          fontFamily: ZyText.sans,
          fontFamilyFallback: ZyText.cadangan,
          fontSize: 9.5,
          color: ZyColors.warn,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final kiri = (mx - tulisan.width / 2).clamp(
      0.0,
      size.width - tulisan.width,
    );
    tulisan.paint(canvas, Offset(kiri, size.height - tulisan.height - 1));
  }

  @override
  bool shouldRepaint(_PelukisSekitar lama) => lama.h != h;
}
