import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/teknikal/logika_teknikal.dart';
import 'package:zystock/features/teknikal/model_contoh_v2.dart';
import 'package:zystock/features/teknikal/painter_grafik_v2.dart';
import 'package:zystock/ui/tema/zy_colors.dart';

HalamanContohV2 _urai(SubTabV2 s) => uraiHalamanContohV2(
  File(s.jalurAset).readAsStringSync(),
  berkas: s.berkas,
  harapan: s,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  GrafikContoh grafik(SubTabV2 s, String id) =>
      _urai(s).kartu.firstWhere((k) => k.id == id).grafik.first;

  test('tinggi kanvas: candle + volume + panel bawah', () {
    expect(tinggiGrafikV2(grafik(SubTabV2.ma, 'tag-naik')), 250 + 44);
    expect(
      tinggiGrafikV2(grafik(SubTabV2.bollingerAtrVolume, 'pita-melebar')),
      250 + 44 + 8 + 80,
    );
    final mingguan = _urai(SubTabV2.multiTimeframe).kartu.first.grafik[1];
    expect(tinggiGrafikV2(mingguan), 170 + 36);
  });

  test('deret gambar = hasil hitung app, sejajar dengan grafik', () {
    for (final s in SubTabV2.values) {
      for (final k in _urai(s).kartu) {
        for (final g in k.grafik) {
          final d = hitungDeretGrafik(g);
          expect(d.garis, hasLength(g.garis.length), reason: k.id);
          for (final (i, garis) in g.garis.indexed) {
            expect(d.garis[i], hitungIndikatorV2(garis.indikator!, g));
          }
          expect(d.pitaAtas == null, g.pita == null, reason: k.id);
          expect(d.garisVolume == null, g.garisVolume == null, reason: k.id);
          expect(d.panel, hasLength(g.panelBawah?.deret.length ?? 0));
          expect(d.batang == null, g.panelBawah?.batang == null);
        }
      }
    }
  });

  test('deret tanpa nama indikator memakai acuan', () {
    final asal = grafik(SubTabV2.ma, 'tag-naik');
    final garis = asal.garis.first;
    final g = GrafikContoh(
      judul: null,
      tinggiHarga: asal.tinggiHarga,
      tinggiVolume: asal.tinggiVolume,
      skalaLog: asal.skalaLog,
      tengahLog: asal.tengahLog,
      barPemanasan: const [],
      bar: asal.bar,
      garis: [
        GarisIndikator(
          indikator: null,
          warna: garis.warna,
          putus: null,
          tebal: 1,
          acuan: garis.acuan,
        ),
      ],
      pita: null,
      garisVolume: null,
      garisLevel: const [],
      garisMiring: const [],
      label: const [],
      kotak: const [],
      lingkaran: const [],
      garisVertikal: const [],
      panelBawah: null,
      hariPerMinggu: const [],
      hariPerMingguPemanasan: const [],
      sumberLevel: null,
    );
    expect(identical(hitungDeretGrafik(g).garis.single, garis.acuan), isTrue);
  });

  for (final s in SubTabV2.values) {
    test('semua grafik ${s.kode} tergambar tanpa galat di beberapa lebar', () {
      for (final k in _urai(s).kartu) {
        for (final g in k.grafik) {
          final p = PainterGrafikV2(grafik: g, deret: hitungDeretGrafik(g));
          for (final lebar in [120.0, 320.0, 664.0]) {
            final rekam = PictureRecorder();
            p.paint(Canvas(rekam), Size(lebar, tinggiGrafikV2(g)));
            rekam.endRecording().dispose();
          }
        }
      }
    });
  }

  test('token warna memakai ZyColors', () {
    expect(warnaContoh(WarnaContoh.accent), ZyColors.accent);
    expect(warnaContoh(WarnaContoh.warn), ZyColors.warn);
    expect({for (final w in WarnaContoh.values) warnaContoh(w)}, hasLength(7));
  });

  test('label bar dirapatkan ke tepi dan memilih bar yang tertutup', () {
    // lebar 608, 60 bar: slot 10, pusat bar i di 4 + 10 (i + 0,5).
    const sx = SkalaX(lebar: 608, jumlahBar: 60);
    final tengah = letakLabelBar(sx, 30, 40);
    expect((tengah.x, tengah.rata), (sx.x(30), RataLabel.tengah));
    // Teks 309..289±: pusat bar di [289 − 10, 329 + 10].
    expect((tengah.bar.first, tengah.bar.last), (27, 33));
    final kiri = letakLabelBar(sx, 0, 80);
    expect((kiri.x, kiri.rata), (2, RataLabel.kiri));
    expect(kiri.bar.first, 0);
    final kanan = letakLabelBar(sx, 59, 80);
    expect((kanan.x, kanan.rata), (606, RataLabel.kanan));
    expect(kanan.bar.last, 59);
  });

  test('label garis vertikal: pertama di kiri, dekat tepi kanan di kiri', () {
    ({double x, RataLabel rata}) letak(int urutan, int jumlah, double x) =>
        letakLabelVertikal(
          urutan: urutan,
          jumlah: jumlah,
          xGaris: x,
          lebar: 600,
        );
    expect(letak(0, 2, 200), (x: 196, rata: RataLabel.kanan));
    expect(letak(1, 2, 300), (x: 304, rata: RataLabel.kiri));
    expect(letak(0, 1, 200), (x: 204, rata: RataLabel.kiri));
    expect(letak(0, 1, 560), (x: 556, rata: RataLabel.kanan));
  });

  test('shouldRepaint hanya bila grafik atau deret berganti', () {
    final g = grafik(SubTabV2.ma, 'tag-naik');
    final d = hitungDeretGrafik(g);
    final a = PainterGrafikV2(grafik: g, deret: d);
    expect(a.shouldRepaint(PainterGrafikV2(grafik: g, deret: d)), isFalse);
    expect(
      a.shouldRepaint(PainterGrafikV2(grafik: g, deret: hitungDeretGrafik(g))),
      isTrue,
    );
  });
}
