import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/indikator/indikator.dart';

/// Membandingkan indikator Dart dengan nilai acuan buatan skrip Python
/// independen. Cara membuat ulang fixture: `python tool/acuan_indikator.py`
/// (lihat docstring skrip). Toleransi selisih absolut 1e-9.
void main() {
  const toleransi = 1e-9;

  late Map<String, dynamic> acuan;
  late List<double> tutup;
  late List<double> tinggi;
  late List<double> rendah;
  late List<double> volume;

  List<double> daftar(dynamic j) =>
      (j as List).map((e) => (e as num).toDouble()).toList();

  void cocok(String nama, List<double?> aktual) {
    final harapan = (acuan[nama] as List).map((e) => (e as num?)?.toDouble());
    final h = harapan.toList();
    expect(aktual.length, h.length, reason: nama);
    var dibandingkan = 0;
    for (var i = 0; i < h.length; i++) {
      if (h[i] == null) {
        expect(aktual[i], isNull, reason: '$nama[$i] harus null');
      } else {
        expect(aktual[i], isNotNull, reason: '$nama[$i] tidak boleh null');
        expect((aktual[i]! - h[i]!).abs(), lessThan(toleransi),
            reason: '$nama[$i]: ${aktual[i]} vs ${h[i]}');
        dibandingkan++;
      }
    }
    expect(dibandingkan, greaterThan(0), reason: '$nama: tidak ada nilai');
  }

  setUpAll(() {
    acuan = jsonDecode(
            File('test/fixtures/acuan_indikator.json').readAsStringSync())
        as Map<String, dynamic>;
    final masukan = acuan['masukan'] as Map<String, dynamic>;
    tutup = daftar(masukan['tutup']);
    tinggi = daftar(masukan['tinggi']);
    rendah = daftar(masukan['rendah']);
    volume = daftar(masukan['volume']);
  });

  test('SMA 5 dan 20', () {
    cocok('sma5', sma(tutup, 5));
    cocok('sma20', sma(tutup, 20));
  });

  test('EMA 12 dan 26', () {
    cocok('ema12', ema(tutup, 12));
    cocok('ema26', ema(tutup, 26));
  });

  test('RSI Wilder 14', () => cocok('rsi14', rsiWilder(tutup)));

  test('MACD 12-26-9', () {
    final m = macd(tutup);
    cocok('macd_garis', m.garis);
    cocok('macd_sinyal', m.sinyal);
    cocok('macd_histogram', m.histogram);
  });

  test('ATR Wilder 14', () => cocok('atr14', atrWilder(tinggi, rendah, tutup)));

  test('Bollinger 20,2 (simpangan baku populasi)', () {
    final b = bollinger(tutup);
    cocok('bb_tengah', b.tengah);
    cocok('bb_atas', b.atas);
    cocok('bb_bawah', b.bawah);
  });

  test('support dan resist 20', () {
    final r = supportResist(rendah, tinggi);
    expect(r.support!, closeTo(acuan['support20'] as double, toleransi));
    expect(r.resist!, closeTo(acuan['resist20'] as double, toleransi));
  });

  test('volume vs rata-rata 20', () {
    cocok('vol_vs_rata20', volumeVsRataRata(volume));
  });
}
