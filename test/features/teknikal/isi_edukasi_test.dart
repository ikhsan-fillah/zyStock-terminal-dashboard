import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/teknikal/logika_teknikal.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';
import 'package:zystock/features/teknikal/model_contoh_v2.dart';

/// Isi edukasi tab Teknikal: tanpa kata anjuran transaksi, label DATA
/// CONTOH, teks kartu terisi, dan bentuk divergensi sesuai judul kartu.
HalamanContoh _urai(SubTabTeknikal s) => uraiHalamanContoh(
  File(s.jalurAset).readAsStringSync(),
  berkas: s.berkas,
  harapan: s,
);

/// Kata yang dilarang di teks kartu (dokumen bagian 2). "Sinyal" tidak
/// dilarang di kartu karena "garis sinyal" adalah nama garis MACD.
final RegExp _kataTerlarang = RegExp(
  r'\b(beli|jual|target|stop\s*loss|entry|take\s*profit)\b',
  caseSensitive: false,
);

/// Semua teks yang tampil di satu kartu versi 2, termasuk yang digambar di
/// grafik.
Iterable<String> _teksKartu(KartuContohV2 k) => [
  k.kelompok,
  k.judul,
  k.teks,
  ?k.teksVolume,
  for (final l in k.legenda) l.teks,
  for (final g in k.grafik) ...[
    ?g.judul,
    ?g.panelBawah?.judul,
    for (final a in g.panelBawah?.acuanGaris ?? const <AcuanGaris>[]) a.teks,
    for (final x in g.garisLevel) x.label,
    for (final x in g.garisVertikal) x.label,
    for (final x in g.label) x.teks,
    for (final x in g.kotak) x.teks,
  ],
];

enum _Relasi { lebihTinggi, lebihRendah, setara }

/// Harga "setara" bila selisih < 0,8%.
_Relasi _relasiHarga(double a, double b) {
  if ((b - a).abs() / a < 0.008) return _Relasi.setara;
  return b > a ? _Relasi.lebihTinggi : _Relasi.lebihRendah;
}

/// %K "setara" bila selisih < 5 poin; MACD tanpa ambang setara.
_Relasi _relasiIndikator(double a, double b, {required bool stoch}) {
  if (stoch && (b - a).abs() < 5) return _Relasi.setara;
  return b > a ? _Relasi.lebihTinggi : _Relasi.lebihRendah;
}

const _t = _Relasi.lebihTinggi;
const _r = _Relasi.lebihRendah;
const _s = _Relasi.setara;

/// Relasi (harga, indikator) per id kartu, dokumen bagian T7.
const Map<String, (_Relasi, _Relasi)> _harapanDivergensi = {
  'bullish-kuat': (_r, _t),
  'bearish-kuat': (_t, _r),
  'bullish-sedang': (_s, _t),
  'bearish-sedang': (_s, _r),
  'bullish-lemah': (_r, _s),
  'bearish-lemah': (_t, _s),
  'bullish-tersembunyi-hidden': (_t, _r),
  'bearish-tersembunyi-hidden': (_r, _t),
  'bearish-divergence': (_t, _r),
  'bullish-divergence': (_r, _t),
};

void main() {
  final semua = {for (final s in SubTabTeknikal.versiSatu) s: _urai(s)};

  group('isi edukasi', () {
    for (final MapEntry(key: s, value: h) in semua.entries) {
      test('${s.kode}: teks kartu tanpa kata anjuran transaksi', () {
        for (final k in h.kartu) {
          for (final teks in [k.judul, k.teks, ?k.teksVolume]) {
            expect(
              _kataTerlarang.hasMatch(teks),
              isFalse,
              reason: '${k.id}: "$teks"',
            );
          }
        }
      });

      test('${s.kode}: halaman memuat "DATA CONTOH"', () {
        expect('${h.pengantar} ${h.catatan}', contains('DATA CONTOH'));
      });

      test('${s.kode}: setiap kartu punya judul dan teks', () {
        for (final k in h.kartu) {
          expect(k.judul.trim(), isNotEmpty, reason: k.id);
          expect(k.teks.trim(), isNotEmpty, reason: k.id);
        }
      });
    }

    test('kartu Chart punya teks Volume', () {
      for (final k in semua[SubTabTeknikal.chart]!.kartu) {
        expect(k.teksVolume, isNotNull, reason: k.id);
      }
    });
  });

  group('isi edukasi enam sub tab versi 2', () {
    for (final s in SubTabV2.values) {
      final h = uraiHalamanContohV2(
        File(s.jalurAset).readAsStringSync(),
        berkas: s.berkas,
        harapan: s,
      );

      test('${s.kode}: teks kartu tanpa kata anjuran transaksi', () {
        for (final k in h.kartu) {
          for (final teks in _teksKartu(k)) {
            expect(
              _kataTerlarang.hasMatch(teks),
              isFalse,
              reason: '${k.id}: "$teks"',
            );
          }
        }
      });

      test('${s.kode}: pengantar memuat "DATA CONTOH"', () {
        expect(h.pengantar, contains('DATA CONTOH'));
      });

      test('${s.kode}: semua teks kartu terisi', () {
        for (final k in h.kartu) {
          for (final teks in _teksKartu(k)) {
            expect(teks.trim(), isNotEmpty, reason: k.id);
          }
        }
      });
    }
  });

  group('bentuk divergensi sesuai judul', () {
    final kartuDiv = [
      for (final s in [SubTabTeknikal.stochRsi, SubTabTeknikal.macd])
        for (final k in semua[s]!.kartu)
          if (k.divergensi != null) (s, k),
    ];

    test('ada 10 kartu berdivergensi, semuanya tercantum di tabel', () {
      expect(
        kartuDiv.map((e) => e.$2.id).toSet(),
        _harapanDivergensi.keys.toSet(),
      );
    });

    for (final (s, k) in kartuDiv) {
      test('${s.kode} ${k.id}', () {
        final d = k.divergensi!;
        final puncak = d.jenis == JenisDivergensi.puncak;
        double harga(int i) => puncak ? k.bar[i].h : k.bar[i].l;
        final ind = switch (hitungDeret(k)) {
          DeretStoch(:final hasil) => hasil.k,
          DeretMacd(:final hasil) => hasil.garis,
          null => fail('tanpa deret'),
        };
        final stoch = s == SubTabTeknikal.stochRsi;
        final (rh, ri) = _harapanDivergensi[k.id]!;
        expect(_relasiHarga(harga(d.hargaI0), harga(d.hargaI1)), rh);
        expect(
          _relasiIndikator(ind[d.indI0]!, ind[d.indI1]!, stoch: stoch),
          ri,
        );
        // Judul dan jenis titik sejalan: bullish di lembah, bearish di puncak.
        expect(puncak, k.id.startsWith('bearish'));
      });
    }
  });
}
