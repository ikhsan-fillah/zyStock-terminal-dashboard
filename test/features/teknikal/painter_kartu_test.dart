import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/teknikal/logika_teknikal.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';
import 'package:zystock/features/teknikal/painter_kartu.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ukuran grafik per panel sesuai tabel 4.2', () {
    final chart = UkuranGrafik.untuk(JenisPanel.volume);
    expect(
      (chart.tinggiHarga, chart.tinggiVolume, chart.total),
      (150, 36, 150),
    );
    final st = UkuranGrafik.untuk(JenisPanel.stochRsi);
    expect((st.tinggiHarga, st.tinggiVolume, st.tinggiBawah), (150, 30, 78));
    expect(st.total, 150 + UkuranGrafik.jarak + 78);
    final mc = UkuranGrafik.untuk(JenisPanel.macd);
    expect((mc.tinggiHarga, mc.tinggiVolume, mc.tinggiBawah), (120, 0, 100));
    expect(mc.tinggiCandle, 120);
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
