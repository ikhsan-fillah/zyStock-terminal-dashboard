/// LB5. Kartu potensi untuk tanda pasti dan calon (acuan 06, BS6a). Masukannya
/// data biasa, supaya bisa dipakai lagi di luar chart.
library;

import 'package:flutter/material.dart';

import '../../../core/buy_sell/titik_balik.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import 'bingkai_kartu.dart';

/// "BUY" atau "SELL".
String namaSisi(SisiTitik s) => s == SisiTitik.buy ? 'BUY' : 'SELL';

Color warnaSisi(SisiTitik s) =>
    s == SisiTitik.buy ? ZyColors.up : ZyColors.down;

String _persen(int? p) => p == null ? teksKosong : '$p%';

String teksRentang((int, int)? r) =>
    r == null ? teksKosong : '${r.$1}%–${r.$2}%';

class KartuPotensi extends StatelessWidget {
  const KartuPotensi({
    required this.kode,
    required this.titik,
    this.onTutup,
    super.key,
  });

  final String kode;
  final TitikBalik titik;
  final VoidCallback? onTutup;

  @override
  Widget build(BuildContext context) {
    final t = titik;
    final sisi = namaSisi(t.sisi);
    final segitiga = t.sisi == SisiTitik.buy ? '▲' : '▼';
    final warna = warnaSisi(t.sisi);
    final awal = t.harian.isEmpty ? null : t.harian.first;
    final kini = t.pasti ? null : t.sekarang;
    final gabungan = (kini ?? awal?.nilai)?.gabungan;
    final rekam = kini ?? awal?.nilai;
    final angka = ZyText.hargaBar.copyWith(fontSize: 27);
    final selisih = kini?.persen == null || awal?.nilai.persen == null
        ? null
        : kini!.persen! - awal!.nilai.persen!;
    final murah = t.kelompok == KelompokHarga.murah;
    final tanpa = t.harga < 50;

    return BingkaiKartu(
      onTutup: onTutup,
      judul: [
        Text(kode, style: ZyText.kodeBar.copyWith(fontSize: 15)),
        const SizedBox(width: 10),
        TagKartu(
          [
            segitiga,
            sisi,
            if (kini?.persen != null) '${kini!.persen}%',
          ].join(' '),
          warna: warna,
          latar: t.sisi == SisiTitik.buy
              ? ZyColors.tagSegarBg
              : ZyColors.tagNegBg,
        ),
        const SizedBox(width: 10),
        Text(t.pasti ? 'pasti' : 'hari ke-${t.umur}', style: ZyText.catatan),
      ],
      bagian: [
        DuaKolom(
          kiri: [
            // Gembok: angka malam pertama tidak berubah lagi (acuan 06).
            const Row(
              spacing: 6,
              children: [
                Icon(Icons.lock_outline, size: 13, color: ZyColors.dim),
                Text('Potensi awal', style: ZyText.catatan),
              ],
            ),
            Text(_persen(awal?.nilai.persen), style: angka),
            Text(
              'rentang ${teksRentang(awal?.nilai.rentang)}',
              style: ZyText.isiTabel,
            ),
            Text(
              awal == null
                  ? teksKosong
                  : '${tanggalSingkat(awal.tanggal)}, tidak berubah lagi',
              style: ZyText.catatan,
            ),
          ],
          kanan: t.pasti
              ? [
                  const Text('Pasti', style: ZyText.catatan),
                  Text(
                    t.tanggalPasti == null
                        ? teksKosong
                        : tanggalSingkat(t.tanggalPasti!),
                    style: angka,
                  ),
                  Text(teksUbahPasti(t.ubahSaatPasti), style: ZyText.isiTabel),
                ]
              : [
                  const Text('Potensi sekarang', style: ZyText.catatan),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        _persen(kini?.persen),
                        style: angka.copyWith(color: warna),
                      ),
                      if (selisih != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          '${selisih < 0 ? '−' : '+'}${selisih.abs()} poin',
                          style: ZyText.isiTabelAngka,
                        ),
                      ],
                    ],
                  ),
                  Text(
                    'rentang ${teksRentang(kini?.rentang)}',
                    style: ZyText.isiTabel,
                  ),
                  Text(
                    t.harian.isEmpty
                        ? teksKosong
                        : '${tanggalSingkat(t.harian.last.tanggal)}, '
                              'dihitung tiap malam',
                    style: ZyText.catatan,
                  ),
                ],
        ),
        BagianKartu(
          latar: true,
          anak: [
            Row(
              children: [
                const Expanded(
                  child: Text('Gabungan semua saham', style: ZyText.isiTabel),
                ),
                Text(_persen(gabungan), style: ZyText.isiTabelAngka),
              ],
            ),
            Text(
              rekam == null
                  ? teksKosong
                  : 'Dari ${rekam.titikSaham} titik $sisi $kode, '
                        '${rekam.titikBertahan} bertahan.',
              style: ZyText.isiTabel.copyWith(color: ZyColors.textBright),
            ),
            if (tanpa)
              const Text(
                'Harga di bawah Rp50, peluang belum bisa dihitung.',
                style: ZyText.catatan,
              )
            else ...[
              if (murah)
                const Text(
                  'Harga murah, satu langkah harga 1 sampai 2%.',
                  style: ZyText.catatan,
                ),
              if (rekam?.sumber == SumberPersen.gabungan)
                const Text(
                  'Riwayat saham ini belum cukup, memakai gabungan.',
                  style: ZyText.catatan,
                ),
            ],
          ],
        ),
        if (t.harian.isNotEmpty) ...[
          Semantics(
            label: 'Potensi per hari, rincian di tabel bawah',
            child: SizedBox(
              height: 124,
              child: CustomPaint(painter: _GrafikPotensi(t.harian, warna)),
            ),
          ),
          _Tabel(t.harian, warna),
        ],
        BagianKartu(
          anak: [
            Text(
              'Titik ${t.sisi == SisiTitik.buy ? 'terendah' : 'tertinggi'} '
              '${formatHargaKode(kode, t.harga)}, ${tanggalSingkat(t.tanggal)}.'
              '${t.pasti
                  ? ''
                  : t.sisi == SisiTitik.buy
                  ? ' Calon gugur bila harga turun di bawahnya.'
                  : ' Calon gugur bila harga naik di atasnya.'}',
              style: ZyText.isiTabel,
            ),
            const SizedBox(height: 6),
            const Text(
              'Potensi adalah peluang titik ini tetap menjadi dasar atau '
              'puncak, bukan peluang untung.',
              style: ZyText.catatan,
            ),
          ],
        ),
      ],
    );
  }
}

/// IN6. "saat itu sudah naik 9,0%".
String teksUbahPasti(double? persen) => persen == null
    ? teksKosong
    : 'saat itu sudah ${persen < 0 ? 'turun' : 'naik'} '
          '${formatDesimal(persen.abs(), 1)}%';

class _Tabel extends StatelessWidget {
  const _Tabel(this.harian, this.warna);

  final List<NilaiHarian> harian;
  final Color warna;

  @override
  Widget build(BuildContext context) {
    Widget baris(List<Widget> sel, {Color? latar}) => Container(
      height: 22,
      color: latar,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          SizedBox(width: 32, child: sel[0]),
          SizedBox(width: 54, child: sel[1]),
          SizedBox(width: 48, child: sel[2]),
          SizedBox(width: 56, child: sel[3]),
          SizedBox(width: 68, child: sel[4]),
          Expanded(child: sel[5]),
        ],
      ),
    );
    Text kanan(String t, [TextStyle? g]) => Text(
      t,
      textAlign: TextAlign.right,
      maxLines: 1,
      style: g ?? ZyText.isiTabelAngka,
    );
    return Column(
      children: [
        baris([
          const Text('Hari', style: ZyText.keterangan),
          const Text('Tanggal', style: ZyText.keterangan),
          kanan('Tutup', ZyText.keterangan),
          kanan('Potensi', ZyText.keterangan),
          kanan('Gabungan', ZyText.keterangan),
          kanan('Rentang', ZyText.keterangan),
        ]),
        for (final (i, h) in harian.indexed)
          baris(latar: i == 0 ? ZyColors.panel : null, [
            Text('${h.umur}', style: ZyText.isiTabelAngka),
            Text(tanggalSingkat(h.tanggal), style: ZyText.isiTabelAngka),
            kanan(formatHarga(h.tutup)),
            kanan(
              _persen(h.nilai.persen),
              ZyText.isiTabelAngka.copyWith(
                fontWeight: FontWeight.w600,
                color: i == harian.length - 1 ? warna : null,
              ),
            ),
            kanan(_persen(h.nilai.gabungan)),
            kanan(teksRentang(h.nilai.rentang)),
          ]),
      ],
    );
  }
}

/// Potensi per hari 1 sampai 9 dengan rentangnya dan garis potensi awal.
class _GrafikPotensi extends CustomPainter {
  const _GrafikPotensi(this.harian, this.warna);

  final List<NilaiHarian> harian;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    const kiri = 42.0, atas = 12.0, bawah = 30.0;
    final tinggi = size.height - atas - bawah;
    final lebar = size.width - kiri - 16;
    double x(int umur) => kiri + lebar * (umur - 0.5) / 10;
    double y(num p) => atas + tinggi * (1 - p / 100);
    void teks(String s, Offset o, {bool tengah = false}) {
      final tp = TextPainter(
        text: TextSpan(text: s, style: ZyText.angkaKecil),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, o - Offset(tengah ? tp.width / 2 : 0, tp.height / 2));
      tp.dispose();
    }

    final grid = Paint()..color = ZyColors.gridLine;
    for (final p in [0, 50, 100]) {
      canvas.drawLine(Offset(kiri, y(p)), Offset(kiri + lebar, y(p)), grid);
      teks('$p%', Offset(8, y(p)));
    }
    for (var u = 1; u <= 9; u++) {
      teks('$u', Offset(x(u), size.height - 14), tengah: true);
    }
    teks('pasti', Offset(x(10), size.height - 14), tengah: true);
    final awal = harian.first.nilai.persen;
    if (awal != null) {
      final p = Paint()..color = ZyColors.text;
      for (var d = kiri; d < kiri + lebar; d += 7) {
        canvas.drawLine(Offset(d, y(awal)), Offset(d + 4, y(awal)), p);
      }
      teks('awal $awal%', Offset(size.width - 62, y(awal) - 10));
    }
    final jalur = Path();
    var mulai = true;
    for (final h in harian) {
      final r = h.nilai.rentang;
      if (r != null) {
        canvas.drawRect(
          Rect.fromLTRB(x(h.umur) - 11, y(r.$2), x(h.umur) + 11, y(r.$1)),
          Paint()..color = warna.withValues(alpha: 0.16),
        );
      }
      final v = h.nilai.persen;
      if (v == null) {
        mulai = true;
        continue;
      }
      mulai ? jalur.moveTo(x(h.umur), y(v)) : jalur.lineTo(x(h.umur), y(v));
      mulai = false;
      canvas.drawCircle(Offset(x(h.umur), y(v)), 3.5, Paint()..color = warna);
    }
    canvas.drawPath(
      jalur,
      Paint()
        ..color = warna
        ..strokeWidth = 1.8
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_GrafikPotensi lama) => lama.harian != harian;
}
