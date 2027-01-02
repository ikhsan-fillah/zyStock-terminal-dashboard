// Sembilan kasus dari docs/2026-12-23/chat-desktop/contoh/cek_angka_uji.dart
// (CH9).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/cek_angka.dart';

void main() {
  final teks = File('docs/2026-12-23/chat-desktop/contoh/data_BBCA.txt')
      .readAsStringSync()
      .replaceAll('\r\n', '\n');
  final baris = teks
      .split('\n')
      .where((b) => RegExp(r'^\d{4}-').hasMatch(b) && b.split('|').length > 7)
      .toList();
  double n(String s) => double.parse(
    s.trim().replaceAll('−', '-').replaceAll('.', '').replaceAll(',', '.'),
  );
  final bbca = DataCek(
    teks: teks,
    tutup: 5800,
    level: const {
      'S1': 5425,
      'S2': 5325,
      'S3': 4810,
      'R1': 5950,
      'R2': 6150,
      'R3': 6200,
    },
    kolom: {
      'MA20': [for (final b in baris) n(b.split('|')[2])],
      'MA50': [for (final b in baris) n(b.split('|')[3])],
      'RSI': [for (final b in baris) n(b.split('|')[7])],
    },
  );
  const murah = DataCek(
    teks: 'Tutup 825. MA20 823. MA50 852. S1 805 S2 790 R1 840',
    tutup: 825,
    level: {'S1': 805, 'S2': 790, 'R1': 840},
    kolom: {
      'MA20': [823],
      'MA50': [852],
    },
  );

  final kasus = <(String, DataCek, String, List<String>)>[
    (
      'jawaban asli uji 5a',
      bbca,
      'Harga 5.800 di bawah MA20 (5.880), histogram MACD negatif (−21,45), '
          'volume 878.323 lot (rata-rata 1.686.111). MA50 (5.584), RSI netral '
          '(49,9). S1 5.425 sekitar 6,5% di bawah harga terakhir. Skor ML '
          'netral (27,21% vs base rate 27,22%).',
      [],
    ),
    (
      'angka karangan',
      bbca,
      'Area berikutnya 5.111, MACD 77,7, turun 9,9%.',
      ['5.111', '77,7', '9,9'],
    ),
    ('salah pasang S1', bbca, 'Tunggu di S1 5.325 dulu.', ['5.325']),
    ('salah pasang MA20', bbca, 'MA20 (5.584) jadi penahan.', ['5.584']),
    ('RSI tanggal lama tetap sah', bbca, 'RSI 14 pada 22 September 39,5.', []),
    (
      'nama indikator dan durasi',
      bbca,
      'MA20 dan MA50 dihitung dari 20 dan 50 hari. RSI 14 dari 120 bar.',
      [],
    ),
    ('tanggal', bbca, 'Penutupan 14 Desember 2026 di 5.800.', []),
    (
      'saham di bawah 1.000',
      murah,
      'Harga 825 di atas MA20 (823). S1 di 805. Kalau tembus 790, area '
          'berikutnya 765.',
      ['765'],
    ),
    (
      'bilangan kecil bukan harga',
      murah,
      'Dari 120 bar, ada 60 hari turun. RSI 14 dan Stoch RSI 80.',
      [],
    ),
  ];

  for (final (nama, data, jawaban, harap) in kasus) {
    test('cek angka: $nama', () {
      expect(angkaPerluDicek(jawaban, data), harap);
    });
  }

  test('angka yang ditulis pengguna ikut dianggap ada', () {
    final data = DataCek(
      teks: '${murah.teks}\nKalau saya beli di 777?',
      tutup: 825,
      level: murah.level,
    );
    expect(angkaPerluDicek('Di 777 risikonya besar.', data), isEmpty);
  });
}
