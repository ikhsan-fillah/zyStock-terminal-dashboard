import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/pemindai/kondisi_pasar.dart';
import 'package:zystock/core/pemindai/pasar_global.dart';
import 'package:zystock/core/pemindai/pemindai.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/features/ihsg/data_pasar.dart';
import 'package:zystock/features/ihsg/panel_kondisi_global.dart';

PriceBar _bar(String t, DateTime d, double? c) =>
    PriceBar(ticker: t, tradeDate: d, close: c);

void main() {
  group('hitungKondisiPasar', () {
    final data = [
      const BarisPemindai(
        kode: 'AAAA',
        ubahPct: 3,
        vsMa20Pct: 1,
        vsMa50Pct: 2,
        stochK: 90,
      ),
      const BarisPemindai(
        kode: 'BBBB',
        ubahPct: -2,
        vsMa20Pct: -1,
        vsMa50Pct: 1,
        stochK: 10,
      ),
      const BarisPemindai(kode: 'CCCC', ubahPct: 0, vsMa20Pct: 0),
      const BarisPemindai(kode: 'DDDD'),
      const BarisPemindai(kode: 'EEEE', ubahPct: 3, stochK: 80),
    ];

    test('menghitung naik, tetap, turun dan mengabaikan null', () {
      final k = hitungKondisiPasar(data);
      expect(k.total, 5);
      expect((k.naik, k.tetap, k.turun, k.terisiUbah), (2, 1, 1, 4));
    });

    test('di atas MA hanya dari yang terisi; nol tidak di atas', () {
      final k = hitungKondisiPasar(data);
      expect((k.diAtasMa20, k.terisiMa20), (1, 3));
      expect((k.diAtasMa50, k.terisiMa50), (2, 2));
    });

    test('Stoch: lebih dari 80 dan kurang dari 20 (batas tidak dihitung)', () {
      final k = hitungKondisiPasar(data);
      expect((k.stochAtas, k.stochBawah, k.terisiStoch), (1, 1, 3));
    });

    test('tiga terbesar: urut dan seri dipecah dengan kode', () {
      final k = hitungKondisiPasar(data);
      expect([for (final b in k.naikTerbesar) b.kode], ['AAAA', 'EEEE']);
      expect([for (final b in k.turunTerbesar) b.kode], ['BBBB']);
    });

    test('daftar kosong: semua nol dan tidak ada yang terisi', () {
      final k = hitungKondisiPasar(const []);
      expect((k.total, k.terisiUbah), (0, 0));
      expect(k.naikTerbesar, isEmpty);
      expect(statusKondisiPasar(k), FreshnessStatus.kosong);
    });

    test('status: sebagian bila ubah belum terisi semua, segar bila penuh', () {
      expect(
        statusKondisiPasar(hitungKondisiPasar(data)),
        FreshnessStatus.sebagian,
      );
      expect(
        statusKondisiPasar(
          hitungKondisiPasar(const [BarisPemindai(kode: 'AAAA', ubahPct: 1)]),
        ),
        FreshnessStatus.segar,
      );
    });
  });

  group('pasar global', () {
    final s = daftarPasarGlobal.first;
    final t = DateTime.utc(2026, 11, 20);

    test('ubah dari dua bar terakhir', () {
      final b = barisGlobalDariBar(s, [
        _bar('x', DateTime.utc(2026, 11, 19), 100),
        _bar('x', t, 102),
      ]);
      expect(b.tutup, 102);
      expect(b.ubahPct, closeTo(2, 1e-9));
    });

    test('satu bar atau bar sebelumnya nol: ubah "-" (null), bukan 0', () {
      expect(barisGlobalDariBar(s, [_bar('x', t, 5)]).ubahPct, isNull);
      expect(
        barisGlobalDariBar(s, [_bar('x', t, 0), _bar('x', t, 5)]).ubahPct,
        isNull,
      );
    });

    test('tanpa bar: baris kosong', () {
      final b = barisGlobalDariBar(s, const []);
      expect((b.tutup, b.ubahPct, b.tanggal), (null, null, null));
    });

    test('tidak memuat simbol yang belum di-ingest', () {
      final kode = [for (final x in daftarPasarGlobal) x.simbol];
      expect(kode, isNot(contains('CL=F')));
      expect(kode, isNot(contains('^IXIC')));
      expect(kode, isNot(contains('^JKSE')));
    });

    test('status lima keadaan yang relevan', () {
      final acuan = DateTime.utc(2026, 11, 20);
      BarisGlobal b(DateTime? d) => BarisGlobal(simbol: s, tanggal: d);
      expect(statusPasarGlobal([b(null)], acuan), FreshnessStatus.kosong);
      expect(
        statusPasarGlobal([b(acuan), b(null)], acuan),
        FreshnessStatus.sebagian,
      );
      expect(statusPasarGlobal([b(acuan)], acuan), FreshnessStatus.segar);
      expect(
        statusPasarGlobal([b(DateTime.utc(2026, 11, 17))], acuan),
        FreshnessStatus.basi,
      );
    });
  });
}
