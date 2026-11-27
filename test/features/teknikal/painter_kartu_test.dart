import 'dart:io';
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

  for (final s in SubTabTeknikal.values) {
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
