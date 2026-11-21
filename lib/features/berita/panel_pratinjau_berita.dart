import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/berita/tautan_aman.dart';
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../data/models/news_item.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_change_text.dart';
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

/// Isi pratinjau satu berita: judul, sumber, waktu WIB, kode, sentimen,
/// cuplikan RSS (hanya bila ada), ringkasan AI (hanya bila ada, dengan tag
/// USULAN), tombol buka tautan, dan harga di sekitar berita.
class IsiPratinjauBerita extends ConsumerWidget {
  /// Membuat pratinjau untuk [berita].
  const IsiPratinjauBerita({required this.berita, super.key});

  /// Berita yang ditampilkan.
  final NewsItem berita;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uri = uriAman(berita.url);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(berita.title, style: ZyText.judulIsi),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(berita.source ?? teksKosong,
                style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim)),
            Text(formatTerbitLengkap(berita.publishedAt),
                style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim)),
            Text('Saham ${kodeTampil(berita)}', style: ZyText.isiTabelRapat),
            TandaSentimen(labelEfektif(berita)),
          ],
        ),
        if (berita.cuplikan != null) ...[
          const SizedBox(height: 10),
          _Kotak(
            judul: 'CUPLIKAN RSS',
            isi: berita.cuplikan!,
          ),
        ],
        if (berita.ringkasanAi != null) ...[
          const SizedBox(height: 10),
          _Kotak(
            judul: 'RINGKASAN AI',
            tag: const ZyTag(ZyTagVarian.kandidat, label: 'USULAN · MODEL AI'),
            isi: berita.ringkasanAi!,
            catatan: 'Model ${berita.namaModel ?? teksKosong} · prompt '
                '${berita.versiPrompt ?? teksKosong}',
          ),
        ],
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: ZyButton(
            label: 'Buka di situs sumber ↗',
            semanticLabel: 'Buka tautan berita di browser',
            onPressed: uri == null
                ? null
                : () => ref.read(bukaTautanProvider)(uri),
          ),
        ),
        if (uri == null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              pesanTautanTidakAman,
              style: ZyText.catatan.copyWith(color: ZyColors.warn),
            ),
          ),
        const SizedBox(height: 12),
        const Text('HARGA DI SEKITAR BERITA', style: ZyText.panelJudul),
        const SizedBox(height: 4),
        _HargaSekitar(berita: berita),
        const SizedBox(height: 4),
        const Text(keteranganHargaBerita, style: ZyText.catatan),
      ],
    );
  }
}

class _Kotak extends StatelessWidget {
  const _Kotak({required this.judul, required this.isi, this.tag, this.catatan});

  final String judul;
  final String isi;
  final Widget? tag;
  final String? catatan;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: ZyColors.bg0,
          border: Border.all(color: ZyColors.line),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(judul, style: ZyText.panelJudul),
                if (tag != null) ...[const SizedBox(width: 6), tag!],
              ],
            ),
            const SizedBox(height: 4),
            Text(isi, style: ZyText.isiTabel),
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
    return ref.watch(barUtamaProvider(kode)).when(
          loading: () => const Text('Memuat harga…', style: ZyText.catatan),
          error: (_, _) =>
              const Text('Harga belum bisa dimuat.', style: ZyText.catatan),
          data: (bar) {
            final h = hargaSekitarBerita(
              [for (final b in bar) (tanggal: b.tradeDate, tutup: b.close)],
              tanggal,
            );
            if (h == null) {
              return const Text('Belum ada data harga pada tanggal berita.',
                  style: ZyText.isiTabelRapat);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 56,
                  width: double.infinity,
                  child: Semantics(
                    label: 'Grafik harga tutup di sekitar tanggal berita '
                        '${labelKode(kode)}',
                    image: true,
                    excludeSemantics: true,
                    child: CustomPaint(painter: _PelukisSekitar(h)),
                  ),
                ),
                const SizedBox(height: 4),
                _BarisUbah(
                  label: 'Hari berita vs hari sebelumnya',
                  nilai: h.perubahanHariBerita,
                ),
                _BarisUbah(
                  label: '${HargaSekitarBerita.hariSesudah} hari bursa '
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
    return Row(
      children: [
        Expanded(
          child: Text(label,
              style: ZyText.isiTabelRapat.copyWith(color: ZyColors.dim)),
        ),
        arah == ZyArah.kosong
            ? const Text(teksKosong, style: ZyText.isiTabelAngka)
            : ZyChangeText(
                arah: arah,
                besaran: '${formatDesimal(nilai!.abs(), 2)}%',
              ),
      ],
    );
  }
}

/// Garis tutup di sekitar berita dengan penanda tegak pada hari berita.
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
    double x(int i) => size.width * i / (n.length - 1);
    double y(double v) => rentang == 0
        ? size.height / 2
        : size.height - (v - rendah) / rentang * (size.height - 4) - 2;
    final jalur = Path();
    for (var i = 0; i < n.length; i++) {
      i == 0 ? jalur.moveTo(x(i), y(n[i])) : jalur.lineTo(x(i), y(n[i]));
    }
    canvas.drawPath(
      jalur,
      Paint()
        ..color = ZyColors.dim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final mx = x(h.indeksBerita);
    canvas.drawLine(
      Offset(mx, 0),
      Offset(mx, size.height),
      Paint()
        ..color = ZyColors.accent
        ..strokeWidth = 1,
    );
    canvas.drawCircle(
      Offset(mx, y(n[h.indeksBerita])),
      3,
      Paint()..color = ZyColors.accent,
    );
  }

  @override
  bool shouldRepaint(_PelukisSekitar lama) => lama.h != h;
}
