import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/teknikal/logika_teknikal.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';
import 'package:zystock/features/teknikal/painter_kartu.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ukuran grafik per panel sesuai tabel 4.2 (revisi 27 Nov)', () {
    final chart = UkuranGrafik.untuk(JenisPanel.volume);
    expect(
      (chart.tinggiCandle, chart.jarakVolume, chart.tinggiVolume, chart.total),
      (170, 6, 30, 206),
    );
    expect(chart.tinggiBawah, 0);
    final st = UkuranGrafik.untuk(JenisPanel.stochRsi);
    expect((st.tinggiCandle, st.jarakVolume, st.tinggiVolume), (170, 4, 30));
    expect((st.jarakBawah, st.tinggiBawah), (10, 78));
    expect(st.atasBawah, 170 + 4 + 30 + 10);
    expect(st.total, 170 + 4 + 30 + 10 + 78);
    final mc = UkuranGrafik.untuk(JenisPanel.macd);
    expect((mc.tinggiCandle, mc.tinggiVolume, mc.jarakBawah), (160, 0, 10));
    expect((mc.atasBawah, mc.total), (170, 270));
    expect(UkuranGrafik.untuk(JenisPanel.histogram).total, mc.total);
  });

  for (final s in SubTabTeknikal.versiSatu) {
    test('semua kartu ${s.kode} tergambar tanpa galat di beberapa lebar', () {
      final h = uraiHalamanContoh(
        File(s.jalurAset).readAsStringSync(),
        berkas: s.berkas,
        harapan: s,
      );
      for (final k in h.kartu) {
        final deret = hitungDeret(k);
        final p = PainterKartu(
          kartu: k,
          deret: deret,
          lingkaran: persilanganKartu(k, deret),
        );
        for (final lebar in [120.0, 320.0, 640.0]) {
          final rekam = PictureRecorder();
          p.paint(
            Canvas(rekam),
            Size(lebar, UkuranGrafik.untuk(k.panel).total),
          );
          rekam.endRecording().dispose();
        }
      }
    });
  }

  group('skala harga log tetap', () {
    for (final s in SubTabTeknikal.versiSatu) {
      final h = uraiHalamanContoh(
        File(s.jalurAset).readAsStringSync(),
        berkas: s.berkas,
      );

      test('${s.kode}: high dan low semua bar di dalam area candle', () {
        for (final k in h.kartu) {
          final sk = SkalaKartu.untuk(k, hitungDeret(k), 428);
          final t = sk.ukuran.tinggiCandle;
          for (final (i, b) in k.bar.indexed) {
            expect(
              sk.harga.y(b.h),
              inInclusiveRange(0, t),
              reason: '${k.id} bar $i high',
            );
            expect(
              sk.harga.y(b.l),
              inInclusiveRange(0, t),
              reason: '${k.id} bar $i low',
            );
          }
        }
      });

      test('${s.kode}: y(close) bar pertama sama dengan rumus dokumen', () {
        // Angka dari JSON mentah, bukan dari model app.
        final m =
            ((jsonDecode(File(s.jalurAset).readAsStringSync())
                            as Map<String, dynamic>)['kartu']
                        as List)
                    .first
                as Map<String, dynamic>;
        final skala = (m['skalaLog'] as num).toDouble();
        final tengah = (m['tengahLog'] as num).toDouble();
        final tutup = (((m['bar'] as List).first as List)[3] as num).toDouble();
        final k = h.kartu.first;
        final t = UkuranGrafik.untuk(k.panel).tinggiCandle;
        final harapan = t / 2 - (math.log(tutup) - tengah) / skala * t;
        final sk = SkalaKartu.untuk(k, hitungDeret(k), 428);
        expect((sk.harga.y(k.bar.first.c) - harapan).abs(), lessThan(0.01));
      });
    }
  });

  test('shouldRepaint hanya bila kartu atau deret berganti', () {
    final h = uraiHalamanContoh(
      File(SubTabTeknikal.macd.jalurAset).readAsStringSync(),
      berkas: 'x',
    );
    final k = h.kartu.first;
    final d = hitungDeret(k);
    final a = PainterKartu(kartu: k, deret: d, lingkaran: const []);
    expect(
      a.shouldRepaint(PainterKartu(kartu: k, deret: d, lingkaran: const [])),
      isFalse,
    );
    expect(
      a.shouldRepaint(
        PainterKartu(kartu: h.kartu[1], deret: d, lingkaran: const []),
      ),
      isTrue,
    );
    expect(
      a.shouldRepaint(
        PainterKartu(kartu: k, deret: hitungDeret(k), lingkaran: const []),
      ),
      isTrue,
    );
  });
}
