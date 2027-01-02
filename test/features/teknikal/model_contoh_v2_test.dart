import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';
import 'package:zystock/features/teknikal/model_contoh_v2.dart';

String _baca(SubTabV2 s) => File(s.jalurAset).readAsStringSync();

HalamanContohV2 _urai(SubTabV2 s) =>
    uraiHalamanContohV2(_baca(s), berkas: s.berkas, harapan: s);

typedef _Peta = Map<String, dynamic>;

/// Salinan JSON [sub] yang diubah oleh [ubah], diurai ulang.
void Function() _rusak(void Function(_Peta json) ubah, [SubTabV2? sub]) {
  final json = jsonDecode(_baca(sub ?? SubTabV2.bollingerAtrVolume)) as _Peta;
  ubah(json);
  return () => uraiHalamanContohV2(jsonEncode(json), berkas: 'x.json');
}

_Peta _kartu0(_Peta j) => (j['kartu'] as List).first as _Peta;

_Peta _grafik0(_Peta j) => (_kartu0(j)['grafik'] as List).first as _Peta;

Matcher _galat(String potongan) => throwsA(
  isA<GalatAsetContoh>().having((g) => g.pesan, 'pesan', contains(potongan)),
);

void main() {
  group('enam aset versi 2 ter-parse', () {
    test('jumlah kartu 10, 10, 14, 10, 10, 8', () {
      const harapan = {
        SubTabV2.srPivot: 10,
        SubTabV2.fibo: 10,
        SubTabV2.candlestick: 14,
        SubTabV2.ma: 10,
        SubTabV2.bollingerAtrVolume: 10,
        SubTabV2.multiTimeframe: 8,
      };
      expect(harapan.keys.toSet(), SubTabV2.values.toSet());
      for (final MapEntry(key: s, value: n) in harapan.entries) {
        expect(_urai(s).kartu, hasLength(n), reason: s.kode);
      }
    });

    test('MTF tiap kartu dua grafik, lainnya satu', () {
      for (final s in SubTabV2.values) {
        for (final k in _urai(s).kartu) {
          expect(
            k.grafik,
            hasLength(s == SubTabV2.multiTimeframe ? 2 : 1),
            reason: k.id,
          );
        }
      }
    });

    test('jumlah bar tampil dan pemanasan sesuai dokumen', () {
      const harapan = {
        SubTabV2.srPivot: (60, 0),
        SubTabV2.fibo: (60, 0),
        SubTabV2.candlestick: (21, 0),
        SubTabV2.ma: (60, 50),
        SubTabV2.bollingerAtrVolume: (60, 30),
      };
      for (final MapEntry(key: s, value: (nBar, nPem)) in harapan.entries) {
        for (final k in _urai(s).kartu) {
          final g = k.grafik.single;
          expect(g.bar, hasLength(nBar), reason: k.id);
          expect(g.barPemanasan, hasLength(nPem), reason: k.id);
          expect(g.barLengkap, hasLength(nBar + nPem), reason: k.id);
        }
      }
      for (final k in _urai(SubTabV2.multiTimeframe).kartu) {
        final [harian, mingguan] = k.grafik;
        expect(harian.bar, hasLength(60), reason: k.id);
        expect(harian.barPemanasan.length, inInclusiveRange(59, 155));
        expect(harian.hariPerMinggu, isEmpty, reason: k.id);
        expect(mingguan.bar, hasLength(24), reason: k.id);
        expect(mingguan.hariPerMinggu, hasLength(24), reason: k.id);
        expect(
          mingguan.hariPerMingguPemanasan,
          hasLength(mingguan.barPemanasan.length),
          reason: k.id,
        );
      }
    });

    test('candlestick: kotak pola lalu kotak 10 bar sesudahnya', () {
      final hasil = <String, int>{};
      for (final k in _urai(SubTabV2.candlestick).kartu) {
        final g = k.grafik.single;
        final [pola, sesudah] = g.kotak;
        expect(pola.i1, 10, reason: k.id);
        expect((sesudah.i0, sesudah.i1), (11, g.bar.length - 1), reason: k.id);
        expect(sesudah.teks, startsWith('sesudah: '), reason: k.id);
        final akhir = sesudah.teks.split(' ').last;
        hasil[akhir] = (hasil[akhir] ?? 0) + 1;
      }
      // Perbandingan ini pilihan contoh, bukan peluang (lihat panel Bukti).
      expect(hasil, {'konfirmasi': 5, 'gagal': 5, 'datar': 4});
    });

    test('ukuran dan skala sesuai dokumen', () {
      for (final s in SubTabV2.values) {
        for (final k in _urai(s).kartu) {
          for (final (i, g) in k.grafik.indexed) {
            final mingguan = i == 1;
            expect(g.tinggiHarga, mingguan ? 170 : 250, reason: k.id);
            expect(g.tinggiVolume, mingguan ? 36 : 44, reason: k.id);
            expect(
              g.skalaLog,
              s == SubTabV2.candlestick ? 0.20 : (mingguan ? 0.42 : 0.29),
              reason: k.id,
            );
          }
        }
      }
    });

    test('teksVolume hanya S/R pivot dan Fibonacci', () {
      for (final s in SubTabV2.values) {
        final ada = s == SubTabV2.srPivot || s == SubTabV2.fibo;
        for (final k in _urai(s).kartu) {
          expect(k.teksVolume != null, ada, reason: k.id);
        }
      }
    });

    test('pita, panel bawah, dan garis putus terbaca', () {
      final bav = _urai(SubTabV2.bollingerAtrVolume);
      final pita = bav.kartu.first.grafik.single.pita!;
      expect(pita.indikator, NamaIndikator.bollinger);
      expect(pita.atas, hasLength(60));
      final vol = bav.kartu
          .firstWhere((k) => k.id == 'volume-di-bawah-rata-rata')
          .grafik
          .single;
      expect(vol.garisVolume!.indikator, NamaIndikator.rataVolume20);
      expect(vol.panelBawah!.batang!.indikator, NamaIndikator.rasioVolume);
      expect(vol.panelBawah!.batang!.ambang, 2);
      expect(vol.panelBawah!.deret, isEmpty);
      final putus = [
        for (final k in _urai(SubTabV2.ma).kartu)
          for (final g in k.grafik.single.garis) g.putus,
      ];
      expect(
        putus,
        contains(equals([5.0, 3.0])),
        reason: 'pola "5 3" menjadi dua angka',
      );
      expect(putus, contains(isNull));
    });

    test('seksi mengikuti urutan kemunculan pertama dan lengkap', () {
      for (final s in SubTabV2.values) {
        final h = _urai(s);
        final nama = [for (final (n, _) in h.seksi) n];
        expect(nama.toSet(), hasLength(nama.length), reason: s.kode);
        expect(
          h.seksi.fold(0, (n, e) => n + e.$2.length),
          h.kartu.length,
          reason: s.kode,
        );
      }
    });
  });

  group('JSON v2 rusak menghasilkan galat yang jelas', () {
    test('bukan JSON, versi 1, subTab asing atau tidak sesuai', () {
      expect(
        () => uraiHalamanContohV2('{', berkas: 'x.json'),
        _galat('bukan JSON yang valid'),
      );
      expect(_rusak((j) => j['versi'] = 1), _galat('versi 1 tidak dikenal'));
      expect(
        _rusak((j) => j['subTab'] = 'lain'),
        _galat('"lain" tidak dikenal'),
      );
      expect(
        () => uraiHalamanContohV2(
          _baca(SubTabV2.ma),
          berkas: 'x.json',
          harapan: SubTabV2.fibo,
        ),
        _galat('diharapkan "fibo"'),
      );
    });

    test('id kembar', () {
      expect(
        _rusak((j) {
          final kartu = j['kartu'] as List;
          (kartu[1] as _Peta)['id'] = _kartu0(j)['id'];
        }),
        _galat('id "pita-bollinger-20-2" kembar'),
      );
    });

    test('bar bukan 5 angka, high atau low salah', () {
      expect(
        _rusak((j) => (_grafik0(j)['bar'] as List)[3] = [1, 2, 3]),
        _galat('grafik[0].bar[3]: harus 5 angka'),
      );
      expect(
        _rusak(
          (j) => (_grafik0(j)['barPemanasan'] as List)[0] = [10, 11, 9, 12, 1],
        ),
        _galat('barPemanasan[0]: high lebih kecil'),
      );
      expect(
        _rusak((j) => (_grafik0(j)['bar'] as List)[0] = [10, 12, 10.5, 11, 1]),
        _galat('low lebih besar'),
      );
    });

    test('indeks di luar rentang bar', () {
      expect(
        _rusak(
          (j) => _grafik0(j)['label'] = [
            {'i': 60, 'teks': 'x', 'posisi': 'atas'},
          ],
        ),
        _galat('label[0].i: indeks 60 di luar rentang bar 0 sampai 59'),
      );
      expect(
        _rusak(
          (j) => _grafik0(j)['kotak'] = [
            {'i0': 5, 'i1': 4, 'teks': 'x'},
          ],
        ),
        _galat('lebih kecil dari i0'),
      );
      expect(
        _rusak(
          (j) => _grafik0(j)['garisVertikal'] = [
            {'i': -1, 'label': 'x'},
          ],
        ),
        _galat('garisVertikal[0].i: indeks -1'),
      );
    });

    test('panjang acuan tidak sama dengan jumlah bar', () {
      expect(
        _rusak((j) => (_grafik0(j)['pita'] as _Peta)['atas'] = [1.0, 2.0]),
        _galat('pita.atas: panjang 2, harus 60'),
      );
    });

    test('skala dan tinggi harus positif', () {
      for (final kunci in ['skalaLog', 'tinggiHarga', 'tinggiVolume']) {
        expect(
          _rusak((j) => _grafik0(j)[kunci] = 0),
          _galat('$kunci: harus lebih besar dari 0'),
        );
      }
    });

    test('indikator dan warna harus dikenal', () {
      _Peta garis0(_Peta j) => (_grafik0(j)['garis'] as List).first as _Peta;
      expect(
        _rusak((j) => garis0(j)['indikator'] = 'rsi'),
        _galat('"rsi" bukan salah satu dari'),
      );
      expect(
        _rusak((j) => garis0(j)['warna'] = 'merah'),
        _galat('"merah" bukan salah satu dari'),
      );
      expect(
        _rusak((j) => garis0(j)['indikator'] = 'bollinger'),
        _galat('hanya untuk pita'),
      );
      expect(
        _rusak((j) => (_grafik0(j)['pita'] as _Peta)['indikator'] = 'sma20'),
        _galat('pita hanya mengenal "bollinger"'),
      );
    });

    test('indikator null diterima', () {
      expect(
        _rusak((j) {
          ((_grafik0(j)['garis'] as List).first as _Peta)['indikator'] = null;
        }),
        returnsNormally,
      );
    });

    test('pola putus rusak', () {
      for (final salah in ['5', '5 x', '0 3']) {
        expect(
          _rusak((j) {
            ((_grafik0(j)['garis'] as List).first as _Peta)['putus'] = salah;
          }),
          _galat('pola putus'),
          reason: salah,
        );
      }
    });

    test('jumlah grafik dan hari per minggu', () {
      expect(
        _rusak(
          (j) => (_kartu0(j)['grafik'] as List).removeLast(),
          SubTabV2.multiTimeframe,
        ),
        _galat('1 grafik, multiTimeframe harus 2'),
      );
      expect(
        _rusak((j) {
          final mingguan = (_kartu0(j)['grafik'] as List)[1] as _Peta;
          (mingguan['hariPerMinggu'] as List).removeLast();
        }, SubTabV2.multiTimeframe),
        _galat('hariPerMinggu: panjang 23, harus 24'),
      );
    });
  });
}
