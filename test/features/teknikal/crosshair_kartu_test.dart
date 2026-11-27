import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/format/format_angka.dart';
import 'package:zystock/core/indikator/indikator.dart';
import 'package:zystock/features/teknikal/data_teknikal.dart';
import 'package:zystock/features/teknikal/kartu_contoh.dart';
import 'package:zystock/features/teknikal/layer_crosshair_kartu.dart';
import 'package:zystock/features/teknikal/logika_teknikal.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';
import 'package:zystock/features/teknikal/painter_kartu.dart';

HalamanContoh _urai(SubTabTeknikal s) =>
    uraiHalamanContoh(File(s.jalurAset).readAsStringSync(), berkas: s.berkas);

/// Kartu pertama sub tab [s] mentah dari JSON aset (untuk angka harapan).
Map<String, dynamic> _mentah(SubTabTeknikal s) =>
    ((jsonDecode(File(s.jalurAset).readAsStringSync())
                    as Map<String, dynamic>)['kartu']
                as List)
            .first
        as Map<String, dynamic>;

double? _n(Object? v) => (v as num?)?.toDouble();

/// Baris info harapan untuk bar [i], dihitung dari JSON aset (bar dan
/// acuan), bukan dari kode app.
String _harapan(SubTabTeknikal s, int i) {
  final m = _mentah(s);
  final b = (m['bar'] as List)[i] as List;
  String f(Object? v, int d) => formatDesimal(_n(v), d);
  final hari = 'Hari ${i + 1}';
  final acuan = m['acuan'] as Map<String, dynamic>?;
  Object? a(String nama) => (acuan![nama] as List)[i];
  return switch (s) {
    SubTabTeknikal.chart =>
      '$hari  B ${f(b[0], 2)}  T ${f(b[1], 2)}  R ${f(b[2], 2)}  '
          'P ${f(b[3], 2)}',
    SubTabTeknikal.stochRsi =>
      '$hari  P ${f(b[3], 2)}  %K ${f(a('k'), 1)}  %D ${f(a('d'), 1)}',
    SubTabTeknikal.macd =>
      '$hari  P ${f(b[3], 2)}  MACD ${f(a('garis'), 2)}  '
          'Sinyal ${f(a('sinyal'), 2)}  Hist ${f(a('histogram'), 2)}',
    _ => throw ArgumentError('bukan sub tab versi 1: ${s.kode}'),
  };
}

final _painterKartu = find.byWidgetPredicate(
  (w) => w is CustomPaint && w.painter is PainterKartu,
);

final _info = find.byKey(const ValueKey('info-crosshair-kartu'));

/// Kanvas pencatat garis dan lingkaran.
class _KanvasCatat extends Fake implements Canvas {
  final garis = <(Offset, Offset)>[];
  final lingkaran = <(Offset, double)>[];

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => garis.add((p1, p2));

  @override
  void drawCircle(Offset c, double radius, Paint paint) =>
      lingkaran.add((c, radius));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('indeks bar dari dx', () {
    // lebar 108, 10 bar: slot 10, bar i di [4 + 10i, 14 + 10i).
    const sx = SkalaX(lebar: 108, jumlahBar: 10);

    test('tepi kiri', () {
      expect(sx.indeksDari(4), 0);
      expect(sx.indeksDari(13.99), 0);
      expect(sx.indeksDari(14), 1);
    });

    test('tepi kanan', () {
      expect(sx.indeksDari(103.99), 9);
      expect(sx.indeksDari(94), 9);
      expect(sx.indeksDari(93.99), 8);
    });

    test('di luar dijepit', () {
      expect(sx.indeksDari(0), 0);
      expect(sx.indeksDari(-50), 0);
      expect(sx.indeksDari(104), 9);
      expect(sx.indeksDari(500), 9);
    });

    test('pusat bar kembali ke bar itu, tanpa bar null', () {
      for (var i = 0; i < 10; i++) {
        expect(sx.indeksDari(sx.x(i)), i);
      }
      expect(const SkalaX(lebar: 100, jumlahBar: 0).indeksDari(50), isNull);
    });
  });

  group('painter crosshair', () {
    for (final s in SubTabTeknikal.versiSatu) {
      test('${s.kode}: x garis = pusat bar SkalaX, lingkaran di tutup', () {
        for (final k in _urai(s).kartu) {
          final deret = hitungDeret(k);
          const lebar = 428.0;
          final u = UkuranGrafik.untuk(k.panel);
          final sx = SkalaX(lebar: lebar, jumlahBar: k.bar.length);
          final sk = SkalaKartu.untuk(k, deret, lebar);
          for (final i in [0, k.bar.length ~/ 2, k.bar.length - 1]) {
            final kanvas = _KanvasCatat();
            PainterCrosshairKartu(
              kartu: k,
              deret: deret,
              indeks: ValueNotifier<int?>(i),
            ).paint(kanvas, Size(lebar, u.total));
            expect(kanvas.garis, isNotEmpty);
            for (final (a, b) in kanvas.garis) {
              expect((a.dx, b.dx), (sx.x(i), sx.x(i)));
            }
            expect(kanvas.garis.first.$1.dy, 0);
            // Pola 3/2 sampai bawah grafik: ruas terakhir berakhir di celah
            // terakhir (paling jauh 2 px di atas total).
            expect(
              kanvas.garis.last.$2.dy,
              inInclusiveRange(u.total - 2, u.total),
            );
            final tutup = kanvas.lingkaran.first;
            expect(tutup.$1, Offset(sx.x(i), sk.harga.y(k.bar[i].c)));
            expect(tutup.$2, 3.2);
            final v = nilaiIndikatorCrosshair(k, deret, i);
            expect(kanvas.lingkaran.length, v == null ? 1 : 2, reason: k.id);
            if (v != null) {
              expect(kanvas.lingkaran[1].$1.dy, sk.indikator!.y(v));
            }
          }
          if (k.panel == JenisPanel.volume) {
            expect(nilaiIndikatorCrosshair(k, deret, 0), isNull);
          }
        }
      });
    }

    test('tanpa hover tidak menggambar apa pun', () {
      final k = _urai(SubTabTeknikal.macd).kartu.first;
      final kanvas = _KanvasCatat();
      PainterCrosshairKartu(
        kartu: k,
        deret: hitungDeret(k),
        indeks: ValueNotifier<int?>(null),
      ).paint(kanvas, const Size(428, 270));
      expect(kanvas.garis, isEmpty);
      expect(kanvas.lingkaran, isEmpty);
    });

    test('lingkaran kedua: %K, garis MACD, atau histogram', () {
      final st = _urai(SubTabTeknikal.stochRsi).kartu.first;
      final ds = hitungDeret(st)! as DeretStoch;
      expect(nilaiIndikatorCrosshair(st, ds, 40), ds.hasil.k[40]);
      final kartuMacd = _urai(SubTabTeknikal.macd).kartu;
      final mc = kartuMacd.firstWhere((k) => k.panel == JenisPanel.macd);
      final dm = hitungDeret(mc)! as DeretMacd;
      expect(nilaiIndikatorCrosshair(mc, dm, 30), dm.hasil.garis[30]);
      final hi = kartuMacd.firstWhere((k) => k.panel == JenisPanel.histogram);
      final dh = hitungDeret(hi)! as DeretMacd;
      expect(nilaiIndikatorCrosshair(hi, dh, 30), dh.hasil.histogram[30]);
    });

    test('nilai null ditulis "-" dan tanpa lingkaran kedua', () {
      final k = _urai(SubTabTeknikal.macd).kartu.first;
      final n = k.bar.length;
      final kosong = DeretMacd(
        MacdHasil(
          garis: List<double?>.filled(n, null),
          sinyal: List<double?>.filled(n, null),
          histogram: List<double?>.filled(n, null),
        ),
      );
      expect(
        teksInfoCrosshair(k, kosong, 0),
        endsWith('MACD -  Sinyal -  Hist -'),
      );
      final kanvas = _KanvasCatat();
      PainterCrosshairKartu(
        kartu: k,
        deret: kosong,
        indeks: ValueNotifier<int?>(0),
      ).paint(kanvas, const Size(428, 270));
      expect(kanvas.lingkaran, hasLength(1));
    });
  });

  group('hover kartu', () {
    for (final s in SubTabTeknikal.versiSatu) {
      testWidgets('${s.kode}: baris info sesuai JSON, keluar mengosongkan', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(900, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final kartu = _urai(s).kartu.first;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 600,
                  child: TampilanKartuContoh(KartuSiap.dari(kartu)),
                ),
              ),
            ),
          ),
        );
        expect(_info, findsNothing);
        final grafik = find.byKey(ValueKey('grafik-teknikal-${kartu.id}'));
        final kotak = tester.getRect(grafik);
        final kepala = find
            .descendant(
              of: find.byKey(ValueKey('kartu-teknikal-${kartu.id}')),
              matching: find.byType(Stack),
            )
            .first;
        final kepalaSebelum = tester.getSize(kepala);
        final painterSebelum = tester
            .widget<CustomPaint>(_painterKartu)
            .painter;

        final i = kartu.bar.length ~/ 2;
        final sx = SkalaX(lebar: kotak.width, jumlahBar: kartu.bar.length);
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        addTearDown(mouse.removePointer);
        await mouse.addPointer(location: Offset.zero);
        await mouse.moveTo(kotak.topLeft + Offset(sx.x(i), kotak.height / 2));
        await tester.pump();

        expect(_info, findsOneWidget);
        expect(
          find.descendant(of: _info, matching: find.text(_harapan(s, i))),
          findsOneWidget,
        );
        // Tinggi kepala kartu tetap dan kartu tidak dibangun ulang (painter
        // grafik masih objek yang sama).
        expect(tester.getSize(kepala), kepalaSebelum);
        expect(
          tester.widget<CustomPaint>(_painterKartu).painter,
          same(painterSebelum),
        );

        await mouse.moveTo(kotak.topLeft + Offset(kotak.width - 1, 5));
        await tester.pump();
        expect(
          find.descendant(
            of: _info,
            matching: find.text(_harapan(s, kartu.bar.length - 1)),
          ),
          findsOneWidget,
        );

        await mouse.moveTo(const Offset(890, 890));
        await tester.pump();
        expect(_info, findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
