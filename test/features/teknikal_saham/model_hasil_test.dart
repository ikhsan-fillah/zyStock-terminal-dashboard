import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/features/teknikal_saham/domain/aturan_umum.dart';
import 'package:zystock/features/teknikal_saham/domain/model_hasil.dart';

KondisiTerdeteksi kondisi({
  ArahKondisi arah = ArahKondisi.naik,
  KeyakinanPola? keyakinan,
  int? indeksAkhir,
}) => KondisiTerdeteksi(
  jenis: JenisKondisi.uptrend,
  arah: arah,
  keyakinan: keyakinan,
  indeksAkhir: indeksAkhir,
);

Cocok cocok(KategoriTeknikal k, ArahKondisi arah) => Cocok(
  k,
  kondisi: [kondisi(arah: arah)],
  arahKategori: arah,
);

/// Sembilan hasil [TidakAda], dengan sebagian diganti.
Map<KategoriTeknikal, HasilKategori> sembilan([
  List<HasilKategori> ganti = const [],
]) => {
  for (final k in KategoriTeknikal.values) k: TidakAda(k),
  for (final h in ganti) h.kategori: h,
};

List<Syarat> syarat(List<bool> terpenuhi, {Set<int> inti = const {}}) => [
  for (var i = 0; i < terpenuhi.length; i++)
    Syarat(
      KunciSyarat.values[i],
      terpenuhi: terpenuhi[i],
      inti: inti.contains(i),
    ),
];

void main() {
  group('kecukupan data', () {
    test('tabel bar minimum bagian 2.3', () {
      expect(barMinimum, {
        KategoriTeknikal.bentukHarga: 60,
        KategoriTeknikal.stochRsi: 34,
        KategoriTeknikal.macd: 35,
        KategoriTeknikal.candlestick: 10,
        KategoriTeknikal.ma: 50,
        KategoriTeknikal.bollinger: 20,
        KategoriTeknikal.srPivot: 7,
        KategoriTeknikal.fibo: 60,
        KategoriTeknikal.volumeAtr: 20,
      });
    });

    test('minimum - 1 jadi DataKurang, minimum tidak', () {
      for (final k in KategoriTeknikal.values) {
        final min = barMinimum[k]!;
        expect(
          cekKecukupan(k, min - 1),
          DataKurang(k, butuh: min, punya: min - 1),
        );
        expect(cekKecukupan(k, min), isNull);
      }
    });
  });

  group('keyakinan', () {
    test('4/4 tinggi, 3/4 sedang, 2/4 rendah dan tidak tampil', () {
      final penuh = syarat([true, true, true, true]);
      final tiga = syarat([true, true, true, false]);
      final dua = syarat([true, true, false, false]);
      expect(keyakinanDari(penuh), KeyakinanPola.tinggi);
      expect(keyakinanDari(tiga), KeyakinanPola.sedang);
      expect(keyakinanDari(dua), KeyakinanPola.rendah);
      expect(polaTampil(penuh), isTrue);
      expect(polaTampil(tiga), isTrue);
      expect(polaTampil(dua), isFalse);
    });

    test('syarat inti gagal: tidak tampil walaupun 3/4', () {
      expect(polaTampil(syarat([false, true, true, true], inti: {0})), isFalse);
    });

    test('tanpa syarat terpenuhi selalu rendah', () {
      expect(keyakinanDari(syarat([false])), KeyakinanPola.rendah);
    });
  });

  group('maksimal 3 kondisi', () {
    test('tinggi dulu, lalu yang paling baru', () {
      final sedangBaru = kondisi(
        keyakinan: KeyakinanPola.sedang,
        indeksAkhir: 9,
      );
      final tinggiLama = kondisi(
        keyakinan: KeyakinanPola.tinggi,
        indeksAkhir: 2,
      );
      final tinggiBaru = kondisi(
        keyakinan: KeyakinanPola.tinggi,
        indeksAkhir: 8,
      );
      final sedangLama = kondisi(
        keyakinan: KeyakinanPola.sedang,
        indeksAkhir: 1,
      );
      expect(pilihTigaPola([sedangBaru, tinggiLama, tinggiBaru, sedangLama]), [
        tinggiBaru,
        tinggiLama,
        sedangBaru,
      ]);
    });

    test('Cocok menolak 0, 4, dan keyakinan rendah', () {
      Cocok buat(List<KondisiTerdeteksi> isi) => Cocok(
        KategoriTeknikal.ma,
        kondisi: isi,
        arahKategori: ArahKondisi.netral,
      );
      expect(() => buat([]), throwsArgumentError);
      expect(() => buat(List.filled(4, kondisi())), throwsArgumentError);
      expect(
        () => buat([kondisi(keyakinan: KeyakinanPola.rendah)]),
        throwsArgumentError,
      );
    });
  });

  group('ringkasan', () {
    test('TidakAda dihitung sendiri, galat ikut data kurang, total 9', () {
      final r = Ringkasan.dari(
        sembilan([
          cocok(KategoriTeknikal.bentukHarga, ArahKondisi.naik),
          cocok(KategoriTeknikal.stochRsi, ArahKondisi.naik),
          cocok(KategoriTeknikal.macd, ArahKondisi.turun),
          cocok(KategoriTeknikal.bollinger, ArahKondisi.netral),
          const DataKurang(KategoriTeknikal.ma, butuh: 50, punya: 30),
          const Galat(KategoriTeknikal.fibo, pesan: 'x'),
        ]).values,
      );
      expect(
        r,
        const Ringkasan(
          naik: 2,
          turun: 1,
          netral: 1,
          dataKurang: 2,
          tidakAda: 3,
        ),
      );
      expect(r.total, 9);
    });

    test('semua TidakAda: sembilan tidak ada, netral nol', () {
      final r = Ringkasan.dari([
        for (final k in KategoriTeknikal.values) TidakAda(k),
      ]);
      expect(
        r,
        const Ringkasan(
          naik: 0,
          turun: 0,
          netral: 0,
          dataKurang: 0,
          tidakAda: 9,
        ),
      );
      expect(r.total, 9);
    });

    test('semua Galat: sembilan data kurang', () {
      final r = Ringkasan.dari([
        for (final k in KategoriTeknikal.values) Galat(k, pesan: 'x'),
      ]);
      expect(
        r,
        const Ringkasan(
          naik: 0,
          turun: 0,
          netral: 0,
          dataKurang: 9,
          tidakAda: 0,
        ),
      );
      expect(r.total, 9);
    });
  });

  group('status', () {
    // Senin 30 Nov 2026 dan Jumat 27 Nov 2026.
    final senin = DateTime.utc(2026, 11, 30);
    final jumat = DateTime.utc(2026, 11, 27);
    const kurang = DataKurang(KategoriTeknikal.ma, butuh: 50, punya: 30);

    FreshnessStatus status(
      Map<KategoriTeknikal, HasilKategori> hasil, {
      DateTime? bar,
      DateTime? acuan,
      bool dimatikan = false,
    }) => statusTeknikal(
      hasil: hasil.values,
      tanggalBarTerakhir: bar,
      hariBursaTerakhir: acuan ?? senin,
      dimatikan: dimatikan,
    );

    test('segar', () {
      expect(status(sembilan(), bar: senin), FreshnessStatus.segar);
      // Akhir pekan bukan ketertinggalan.
      expect(
        status(sembilan(), bar: jumat, acuan: DateTime.utc(2026, 11, 29)),
        FreshnessStatus.segar,
      );
    });

    test('sebagian: ada data kurang atau galat, tidak semua', () {
      expect(status(sembilan([kurang]), bar: senin), FreshnessStatus.sebagian);
      expect(
        status(
          sembilan([const Galat(KategoriTeknikal.fibo, pesan: 'x')]),
          bar: senin,
        ),
        FreshnessStatus.sebagian,
      );
    });

    test('basi: tertinggal 1 hari bursa, menang atas sebagian', () {
      expect(status(sembilan(), bar: jumat), FreshnessStatus.basi);
      expect(status(sembilan([kurang]), bar: jumat), FreshnessStatus.basi);
    });

    test('kosong: tanpa bar, atau semua kategori tanpa nilai', () {
      expect(status(sembilan()), FreshnessStatus.kosong);
      final semua = {
        for (final k in KategoriTeknikal.values)
          k: DataKurang(k, butuh: barMinimum[k]!, punya: 0),
      };
      expect(status(semua, bar: senin), FreshnessStatus.kosong);
    });

    test('dimatikan mengalahkan semuanya', () {
      expect(
        status(sembilan(), bar: senin, dimatikan: true),
        FreshnessStatus.dimatikan,
      );
    });
  });

  group('model', () {
    HasilTeknikalSaham buat(Map<KategoriTeknikal, HasilKategori> hasil) =>
        HasilTeknikalSaham(
          kode: 'BBCA',
          tanggalBarTerakhir: null,
          status: FreshnessStatus.kosong,
          hasil: hasil,
          bar: const [],
        );

    test('wajib sembilan kategori dengan kunci yang sesuai', () {
      expect(
        () => buat(sembilan()..remove(KategoriTeknikal.fibo)),
        throwsArgumentError,
      );
      expect(
        () => buat(
          sembilan()
            ..[KategoriTeknikal.fibo] = const TidakAda(KategoriTeknikal.ma),
        ),
        throwsArgumentError,
      );
    });

    test('kesetaraan nilai dan daftar aktif hanya Cocok', () {
      final isi = [cocok(KategoriTeknikal.macd, ArahKondisi.turun)];
      expect(buat(sembilan(isi)), buat(sembilan(isi)));
      expect(buat(sembilan(isi)).hashCode, buat(sembilan(isi)).hashCode);
      expect(buat(sembilan(isi)), isNot(buat(sembilan())));
      expect(buat(sembilan(isi)).aktif, isi);
    });
  });

  test(
    'logika domain dan teks tidak mengimpor Flutter atau klien Supabase',
    () {
      final berkas = [
        for (final d in ['domain', 'teks', 'adaptor'])
          ...Directory('lib/features/teknikal_saham/$d')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart')),
      ];
      expect(berkas, isNotEmpty);
      for (final f in berkas) {
        final impor = f.readAsLinesSync().where(
          (b) => b.startsWith('import ') || b.startsWith('export '),
        );
        for (final b in impor) {
          expect(
            b,
            isNot(anyOf(contains('package:flutter'), contains('supabase'))),
            reason: f.path,
          );
        }
      }
    },
  );
}
