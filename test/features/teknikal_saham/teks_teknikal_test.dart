import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/teknikal/model_contoh.dart';
import 'package:zystock/features/teknikal/model_contoh_v2.dart';
import 'package:zystock/features/teknikal_saham/domain/hitung_teknikal_saham.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';
import 'package:zystock/features/teknikal_saham/teks/teks_teknikal.dart';

import 'bantu_bar.dart';

/// Kata yang tidak boleh muncul di teks mana pun (aturan proyek).
final RegExp terlarang = RegExp(
  r'\b(beli|jual|target|entry|stop\s*loss|take\s*profit|sinyal\s+beli|sinyal\s+jual)\b',
  caseSensitive: false,
);

List<PriceBar> jalanAcak(int n, int seed, {double awal = 1000}) {
  final r = math.Random(seed);
  var harga = awal;
  return [
    for (var i = 0; i < n; i++)
      () {
        final buka = harga;
        harga *= 1 + (r.nextDouble() - 0.48) * 0.04 + 0.01 * math.sin(i / 9);
        return bar(
          i,
          harga,
          open: buka,
          high: math.max(buka, harga) * (1 + r.nextDouble() * 0.01),
          low: math.min(buka, harga) * (1 - r.nextDouble() * 0.01),
          volume: 500000 + r.nextInt(1000000),
        );
      }(),
  ];
}

/// Semua deret masukan: kartu edukasi (chart, candlestick), jalan acak,
/// pendek, dan datar.
List<(String, List<PriceBar>)> semuaDeret() {
  final hasil = <(String, List<PriceBar>)>[];
  final chart = uraiHalamanContoh(
    File(SubTabTeknikal.chart.jalurAset).readAsStringSync(),
    berkas: SubTabTeknikal.chart.berkas,
    harapan: SubTabTeknikal.chart,
  );
  for (final k in chart.kartu) {
    hasil.add((
      'chart ${k.id}',
      [
        for (final (i, b) in k.bar.indexed)
          bar(
            i,
            b.c,
            open: b.o,
            high: b.h,
            low: b.l,
            volume: (b.v * 1e6).round(),
          ),
      ],
    ));
  }
  final candle = uraiHalamanContohV2(
    File(SubTabV2.candlestick.jalurAset).readAsStringSync(),
    berkas: SubTabV2.candlestick.berkas,
    harapan: SubTabV2.candlestick,
  );
  for (final k in candle.kartu) {
    final g = k.grafik.single;
    hasil.add((
      'candle ${k.id}',
      [
        for (final (i, b) in g.bar.indexed)
          bar(i, b.c, open: b.o, high: b.h, low: b.l),
      ],
    ));
  }
  for (var s = 0; s < 40; s++) {
    hasil.add(('acak $s', jalanAcak(60 + s * 12, s, awal: 50.0 + s * 300)));
  }
  hasil
    ..add(('kosong', const []))
    ..add(('pendek', jalanAcak(12, 99)))
    ..add(('datar', dariTutup(List.filled(130, 100.0))));
  return hasil;
}

void main() {
  group('teks per kunci', () {
    test('semua kunci enum punya teks tidak kosong tanpa kata terlarang', () {
      final semua = <String>[
        for (final v in JenisKondisi.values) judulKondisi(v),
        for (final v in KunciSyarat.values) teksSyarat(v),
        for (final v in KunciUkuran.values) labelUkuran(v),
        for (final v in KategoriTeknikal.values) ...[
          judulKategori(v),
          catatanKaki(v),
          kalimatTidakAda(v),
        ],
        for (final v in ArahKondisi.values) teksArah(v),
        for (final v in KeyakinanPola.values) teksKeyakinan(v)!,
        peringatanEdukatif,
        catatanBentukBelumLengkap,
        kalimatTanpaBobot,
      ];
      for (final t in semua) {
        expect(t.trim(), isNotEmpty);
        expect(terlarang.hasMatch(t), isFalse, reason: t);
      }
    });

    test('catatan kaki menandai aturan arah sebagai USULAN', () {
      for (final k in KategoriTeknikal.values) {
        expect(catatanKaki(k), contains('USULAN'), reason: k.name);
      }
    });

    test('arah memakai bentuk, bukan hanya warna', () {
      expect(teksArah(ArahKondisi.naik), startsWith('▲'));
      expect(teksArah(ArahKondisi.turun), startsWith('▼'));
      expect(teksArah(ArahKondisi.netral), startsWith('◆'));
    });
  });

  group('format angka Indonesia, nol dan "-"', () {
    String nilai(KunciUkuran k, double? v, {String kode = 'BBCA'}) =>
        teksNilaiUkuran(Ukuran(k, nilai: v), kode);

    test('harga: titik ribuan, saham bulat, indeks 2 desimal', () {
      expect(nilai(KunciUkuran.close, 12345), '12.345');
      expect(nilai(KunciUkuran.close, 7123.4, kode: '^JKSE'), '7.123,40');
    });
    test('koma desimal dan minus sebenarnya', () {
      expect(nilai(KunciUkuran.macd, -1234.567), '−1.234,57');
      expect(nilai(KunciUkuran.jarakMa20Persen, -1.26), '−1,3%');
      expect(nilai(KunciUkuran.jarakMa20Persen, 2.34), '+2,3%');
      expect(nilai(KunciUkuran.lebarPitaPersen, 12.34), '12,3%');
    });
    test('nol sungguhan ditulis 0, tanpa data ditulis -', () {
      expect(nilai(KunciUkuran.volumeLembar, 0), '0');
      expect(nilai(KunciUkuran.volumeLembar, null), '-');
      expect(nilai(KunciUkuran.rataVolumeLembar, 0), '0');
      expect(nilai(KunciUkuran.rasioVolume, null), '-');
      expect(nilai(KunciUkuran.rasioVolume, 0), '0,00 kali');
      expect(nilai(KunciUkuran.jarakResistPersen, 0), '0,0%');
      expect(nilai(KunciUkuran.jarakResistPersen, null), '-');
      expect(nilai(KunciUkuran.sentuhanResist, 0), '0 sentuhan');
      expect(nilai(KunciUkuran.resist, null), '-');
      expect(nilai(KunciUkuran.persenK, 0), '0,0');
      expect(nilai(KunciUkuran.persenK, null), '-');
      for (final k in KunciUkuran.values) {
        final t = teksNilaiUkuran(Ukuran(k), 'BBCA');
        expect(t, '-', reason: '${k.name} tanpa nilai harus "-"');
      }
    });
    test('volume dalam lot (lembar dibagi 100, dibulatkan ke bawah)', () {
      expect(nilai(KunciUkuran.volumeLembar, 123456), '1.234');
      expect(nilai(KunciUkuran.rataVolumeLembar, 99), '0');
    });
    test('tanggal dan jarak bar', () {
      final u = Ukuran(
        KunciUkuran.persilangan,
        barLalu: 2,
        tanggal: DateTime.utc(2026, 11, 25),
        arah: ArahKondisi.naik,
      );
      expect(teksNilaiUkuran(u, 'BBCA'), 'ke atas, 2 bar lalu (25 Nov)');
      final a = Ukuran(
        KunciUkuran.akhirPola,
        barLalu: 0,
        tanggal: DateTime.utc(2026, 12, 1),
      );
      expect(teksNilaiUkuran(a, 'BBCA'), '1 Des (hari ini)');
    });
  });

  group('kalimat', () {
    test('data kurang menyebut punya dari butuh', () {
      expect(
        kalimatDataKurang(
          const DataKurang(KategoriTeknikal.stochRsi, butuh: 34, punya: 9),
        ),
        'Data kurang: 9 dari 34 bar.',
      );
      expect(
        kalimatDataKurang(
          const DataKurang(KategoriTeknikal.ma, butuh: 1200, punya: 0),
        ),
        'Data kurang: 0 dari 1.200 bar.',
      );
    });
    test('galat dan tidak ada', () {
      expect(
        kalimatGalat(const Galat(KategoriTeknikal.macd, pesan: 'tidak jelas')),
        'Tidak bisa dihitung: tidak jelas.',
      );
      expect(
        kalimatTanpaKondisi(const TidakAda(KategoriTeknikal.fibo)),
        kalimatTidakAda(KategoriTeknikal.fibo),
      );
      expect(
        kalimatTanpaKondisi(
          Cocok(
            KategoriTeknikal.bollinger,
            kondisi: const [
              KondisiTerdeteksi(
                jenis: JenisKondisi.bbDekatTengah,
                arah: ArahKondisi.netral,
              ),
            ],
            arahKategori: ArahKondisi.netral,
          ),
        ),
        isNull,
      );
    });
    test('chip ringkasan', () {
      expect(
        teksChipRingkasan(
          const Ringkasan(
            naik: 5,
            turun: 1,
            netral: 2,
            dataKurang: 0,
            tidakAda: 1,
          ),
        ),
        ['5 naik', '1 turun', '2 netral', '0 data kurang', '1 tidak ada'],
      );
    });
    test('tanggal data', () {
      expect(teksTanggalData(DateTime.utc(2026, 11, 25)), 'Data per 25 Nov');
      expect(teksTanggalData(null), isNot(contains('null')));
    });
  });

  test('seluruh string dari semua fixture bebas kata terlarang dan rapi', () {
    final jenisTampil = <JenisKondisi>{};
    var jumlah = 0;
    for (final (nama, b) in semuaDeret()) {
      final akhir = b.isEmpty ? DateTime.utc(2026, 12, 1) : b.last.tradeDate;
      final h = hitungTeknikalSaham('UJI', b, akhir);
      for (final e in h.hasil.values.whereType<Cocok>()) {
        jenisTampil.addAll(e.kondisi.map((k) => k.jenis));
      }
      for (final t in kumpulkanTeks(h)) {
        jumlah++;
        expect(t.trim(), isNotEmpty, reason: nama);
        expect(terlarang.hasMatch(t), isFalse, reason: '$nama: $t');
        expect(t, isNot(contains('null')), reason: '$nama: $t');
        expect(t, isNot(contains('NaN')), reason: '$nama: $t');
        expect(t, isNot(contains('Infinity')), reason: '$nama: $t');
      }
    }
    expect(jumlah, greaterThan(1000));
    // Cakupan: fixture memicu banyak jenis kondisi berbeda.
    expect(jenisTampil.length, greaterThanOrEqualTo(30));
  });
}
