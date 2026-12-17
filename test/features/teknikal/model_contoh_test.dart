import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';

String _baca(SubTabTeknikal s) => File(s.jalurAset).readAsStringSync();

HalamanContoh _urai(SubTabTeknikal s) =>
    uraiHalamanContoh(_baca(s), berkas: s.berkas, harapan: s);

/// JSON Stoch RSI yang diubah oleh [ubah] (salinan, bukan file aset).
String _rusak(void Function(Map<String, dynamic> json) ubah) {
  final json =
      jsonDecode(_baca(SubTabTeknikal.stochRsi)) as Map<String, dynamic>;
  ubah(json);
  return jsonEncode(json);
}

Map<String, dynamic> _kartu0(Map<String, dynamic> json) =>
    (json['kartu'] as List).first as Map<String, dynamic>;

Matcher _galat(String potongan) => throwsA(
  isA<GalatAsetContoh>().having((g) => g.pesan, 'pesan', contains(potongan)),
);

void main() {
  group('tiga aset ter-parse', () {
    test('jumlah kartu 21, 14, 11', () {
      expect(_urai(SubTabTeknikal.chart).kartu, hasLength(21));
      expect(_urai(SubTabTeknikal.stochRsi).kartu, hasLength(14));
      expect(_urai(SubTabTeknikal.macd).kartu, hasLength(11));
    });

    test('jumlah bar tampil dan pemanasan sesuai dokumen', () {
      const harapan = {
        SubTabTeknikal.chart: (60, 0),
        SubTabTeknikal.stochRsi: (80, 70),
        SubTabTeknikal.macd: (60, 60),
      };
      for (final MapEntry(key: s, value: (nBar, nPem)) in harapan.entries) {
        for (final k in _urai(s).kartu) {
          expect(k.bar, hasLength(nBar), reason: k.id);
          expect(k.tutupPemanasan, hasLength(nPem), reason: k.id);
          expect(k.tutupLengkap, hasLength(nBar + nPem), reason: k.id);
        }
      }
    });

    test('seksi Chart: 5 tren, 9 pembalikan, 7 kelanjutan', () {
      final seksi = _urai(SubTabTeknikal.chart).seksi;
      expect(
        [for (final (nama, k) in seksi) '$nama ${k.length}'],
        ['Tren dan kejadian 5', 'Pola pembalikan 9', 'Pola kelanjutan 7'],
      );
    });

    test('acuan ada untuk Stoch RSI dan MACD, tidak untuk Chart', () {
      expect(
        _urai(SubTabTeknikal.chart).kartu.every((k) => k.acuan == null),
        isTrue,
      );
      final st = _urai(SubTabTeknikal.stochRsi).kartu.first.acuan!;
      expect(st.deret.keys, ['k', 'd']);
      final mc = _urai(SubTabTeknikal.macd).kartu.first.acuan!;
      expect(mc.deret.keys, ['garis', 'sinyal', 'histogram']);
    });

    test('anotasi terbaca', () {
      final hs = _urai(SubTabTeknikal.chart).kartu
          .firstWhere((k) => k.id == 'cup-and-handle');
      expect(hs.garisLevel.single.label, 'bibir');
      expect(hs.garisLevel.single.sisiLabel, SisiLabel.kanan);
      final rect = _urai(SubTabTeknikal.chart).kartu
          .firstWhere((k) => k.id == 'rectangle');
      expect(rect.garisLevel.map((g) => g.sisiLabel), [
        SisiLabel.kiri,
        SisiLabel.kanan,
      ]);
      expect(hs.label.map((l) => l.teks), contains('pegangan'));
      final lag = _urai(SubTabTeknikal.macd).kartu
          .firstWhere((k) => k.id == 'tertinggal-lag');
      expect(lag.garisVertikal.map((g) => g.label), [
        'puncak harga',
        'MACD < 0',
      ]);
      final bk = _urai(SubTabTeknikal.stochRsi).kartu
          .firstWhere((k) => k.id == 'bearish-kuat');
      expect(bk.divergensi!.jenis, JenisDivergensi.puncak);
      expect(bk.divergensi!.labelHarga, 'puncak lebih tinggi');
    });
  });

  group('JSON rusak menghasilkan galat yang jelas', () {
    test('bukan JSON', () {
      expect(
        () => uraiHalamanContoh('{', berkas: 'x.json'),
        _galat('bukan JSON yang valid'),
      );
    });

    test('versi lain', () {
      expect(
        () =>
            uraiHalamanContoh(_rusak((j) => j['versi'] = 2), berkas: 'x.json'),
        _galat('versi 2 tidak dikenal'),
      );
    });

    test('subTab versi 2 di file versi 1 ditolak sebagai tidak dikenal', () {
      expect(
        () => uraiHalamanContoh(
          _rusak((j) => j['subTab'] = 'ma'),
          berkas: 'x.json',
        ),
        _galat('"ma" tidak dikenal'),
      );
    });

    test('subTab tidak sesuai harapan', () {
      expect(
        () => uraiHalamanContoh(
          _baca(SubTabTeknikal.stochRsi),
          berkas: 'x.json',
          harapan: SubTabTeknikal.macd,
        ),
        _galat('diharapkan "macd"'),
      );
    });

    test('bar kurang dari 5 angka', () {
      final teks = _rusak((j) => (_kartu0(j)['bar'] as List)[3] = [1, 2, 3]);
      expect(
        () => uraiHalamanContoh(teks, berkas: 'x.json'),
        _galat('kartu[0] (bolak-balik-penuh).bar[3]: harus 5 angka'),
      );
    });

    test('high di bawah close', () {
      final teks = _rusak(
        (j) => (_kartu0(j)['bar'] as List)[0] = [10, 11, 9, 12, 1],
      );
      expect(
        () => uraiHalamanContoh(teks, berkas: 'x.json'),
        _galat('high lebih kecil'),
      );
    });

    test('low di atas open', () {
      final teks = _rusak(
        (j) => (_kartu0(j)['bar'] as List)[0] = [10, 12, 10.5, 11, 1],
      );
      expect(
        () => uraiHalamanContoh(teks, berkas: 'x.json'),
        _galat('low lebih besar'),
      );
    });

    test('indeks anotasi di luar rentang bar', () {
      final teks = _rusak((j) => _kartu0(j)['lingkaran'] = [80]);
      expect(
        () => uraiHalamanContoh(teks, berkas: 'x.json'),
        _galat('lingkaran[0]: indeks 80 di luar rentang bar 0 sampai 79'),
      );
      final teks2 = _rusak(
        (j) => _kartu0(j)['divergensi'] = {
          'jenis': 'puncak',
          'hargaI0': -1,
          'hargaI1': 5,
          'indI0': 1,
          'indI1': 5,
        },
      );
      expect(
        () => uraiHalamanContoh(teks2, berkas: 'x.json'),
        _galat('divergensi.hargaI0: indeks -1'),
      );
    });

    test('id kembar', () {
      final teks = _rusak((j) {
        final kartu = j['kartu'] as List;
        (kartu[1] as Map<String, dynamic>)['id'] = _kartu0(j)['id'];
      });
      expect(
        () => uraiHalamanContoh(teks, berkas: 'x.json'),
        _galat('id "bolak-balik-penuh" kembar'),
      );
    });

    test('peran tidak dikenal dan teks kosong', () {
      expect(
        () => uraiHalamanContoh(
          _rusak((j) => _kartu0(j)['peran'] = 'beli'),
          berkas: 'x.json',
        ),
        _galat('"beli" bukan salah satu dari naik, turun, netral, perhatian'),
      );
      expect(
        () => uraiHalamanContoh(
          _rusak((j) => _kartu0(j)['teks'] = ' '),
          berkas: 'x.json',
        ),
        _galat('teks kosong'),
      );
    });

    test('sisiLabel garis level tidak sah atau tidak ada', () {
      String chartRusak(void Function(Map<String, dynamic> g) ubah) {
        final json =
            jsonDecode(_baca(SubTabTeknikal.chart)) as Map<String, dynamic>;
        final kartu = (json['kartu'] as List).cast<Map<String, dynamic>>();
        final bo = kartu.firstWhere((k) => k['id'] == 'breakout');
        ubah((bo['garisLevel'] as List).first as Map<String, dynamic>);
        return jsonEncode(json);
      }

      expect(
        () => uraiHalamanContoh(
          chartRusak((g) => g['sisiLabel'] = 'tengah'),
          berkas: 'x.json',
        ),
        _galat(
          'garisLevel[0].sisiLabel: "tengah" bukan salah satu dari kiri, kanan',
        ),
      );
      expect(
        () => uraiHalamanContoh(
          chartRusak((g) => g.remove('sisiLabel')),
          berkas: 'x.json',
        ),
        _galat('garisLevel[0].sisiLabel'),
      );
    });

    test('skalaLog dan tengahLog wajib, skalaLog > 0', () {
      expect(
        () => uraiHalamanContoh(
          _rusak((j) => _kartu0(j).remove('skalaLog')),
          berkas: 'x.json',
        ),
        _galat('skalaLog: wajib ada'),
      );
      expect(
        () => uraiHalamanContoh(
          _rusak((j) => _kartu0(j).remove('tengahLog')),
          berkas: 'x.json',
        ),
        _galat('tengahLog: wajib ada'),
      );
      expect(
        () => uraiHalamanContoh(
          _rusak((j) => _kartu0(j)['tengahLog'] = 'x'),
          berkas: 'x.json',
        ),
        _galat('tengahLog: bukan angka'),
      );
      for (final v in [0, -0.2]) {
        expect(
          () => uraiHalamanContoh(
            _rusak((j) => _kartu0(j)['skalaLog'] = v),
            berkas: 'x.json',
          ),
          _galat('skalaLog: harus lebih besar dari 0'),
        );
      }
    });

    test('acuan tidak sepanjang bar', () {
      final teks = _rusak(
        (j) => ((_kartu0(j)['acuan'] as Map)['k'] as List).removeLast(),
      );
      expect(
        () => uraiHalamanContoh(teks, berkas: 'x.json'),
        _galat('acuan.k: panjang 79, harus 80'),
      );
    });

    test('panel tidak berlaku untuk sub tab', () {
      final teks = _rusak((j) => _kartu0(j)['panel'] = 'macd');
      expect(
        () => uraiHalamanContoh(teks, berkas: 'x.json'),
        _galat('tidak berlaku untuk stochRsi'),
      );
    });

    test('pesan menyebut nama file', () {
      expect(
        () => uraiHalamanContoh('[]', berkas: 'contoh_macd.json'),
        _galat('contoh_macd.json'),
      );
    });
  });
}
