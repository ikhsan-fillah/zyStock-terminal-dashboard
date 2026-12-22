// Fundamental Yahoo (perkiraan) untuk saham non-broker, PUTUSAN 22 Des 2026.
// Angka di sini karangan, bukan data perusahaan mana pun.
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/fundamental/fundamental_sumber.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/fundamental_models.dart';
import 'package:zystock/data/repositories/fundamental_repository_live.dart';
import 'package:zystock/features/fundamental/data_fundamental.dart';
import 'package:zystock/features/fundamental/panel_kpi.dart';
import 'package:zystock/features/fundamental/panel_kuartal.dart';

final _diambil = DateTime.utc(2026, 12, 22, 13, 25);

FundamentalSnapshot _snap({
  String source = 'yahoo-timeseries',
  double? eps = 100,
  double? nilaiBuku = 500,
  double? dividen = 20,
  String kualitas = 'lengkap',
}) => FundamentalSnapshot(
  ticker: 'ZZZZ',
  periodeKode: '2026-Q3',
  epsTtm: eps,
  nilaiBukuPerSaham: nilaiBuku,
  dividenTtm: dividen,
  sahamBeredar: 1e9,
  roeTtm: 0.2,
  der: 0.5,
  kualitas: kualitas,
  source: source,
  capturedAt: _diambil,
);

final _harga = HargaAcuan(close: 1000, tanggal: DateTime.utc(2026, 12, 21));

Map<String, Kpi> _kpi(FundamentalSnapshot? s) => {
  for (final k in susunKpi(s, _harga)) k.label: k,
};

Map<String, Object?> _baris(String periode, String source) => {
  'ticker': 'ZZZZ',
  'periode_kode': periode,
  'source': source,
};

void main() {
  group('keterangan sumber', () {
    test('Yahoo dan Stockbit: sumber, periode, tanggal ambil', () {
      expect(
        keteranganSumber('yahoo-timeseries', '2026-Q3', _diambil),
        'Yahoo · 2026-Q3 · diambil 22 Des 2026',
      );
      expect(
        keteranganSumber(
          'stockbit-keystats',
          '2026-Q3',
          DateTime.utc(2026, 12, 20, 3),
        ),
        'Stockbit · 2026-Q3 · diambil 20 Des 2026',
      );
    });

    test('laporan USD: dikonversi kurs', () {
      expect(
        keteranganSumber('yahoo-timeseries-kurs', '2026-Q3', _diambil),
        'Yahoo · 2026-Q3 · diambil 22 Des 2026 · dikonversi kurs',
      );
    });

    test('tanggal menurut WIB; tanpa waktu ambil ditulis "-"', () {
      expect(
        keteranganSumber(
          'yahoo-timeseries',
          '2026-Q3',
          DateTime.utc(2026, 12, 21, 20),
        ),
        'Yahoo · 2026-Q3 · diambil 22 Des 2026',
      );
      expect(
        keteranganSumber('yahoo-timeseries', '2026-Q3', null),
        'Yahoo · 2026-Q3 · diambil -',
      );
    });

    test('hanya sumber berawalan yahoo yang perkiraan', () {
      expect(sumberPerkiraan('yahoo-timeseries'), isTrue);
      expect(sumberPerkiraan('yahoo-timeseries-kurs'), isTrue);
      expect(sumberPerkiraan('stockbit-keystats'), isFalse);
      expect(sumberPerkiraan(null), isFalse);
    });

    test('kuartal: rentang periode, sumber campuran disebut keduanya', () {
      expect(
        keteranganSumberKuartal([
          KuartalLaba(
            periodeKode: '2025-Q3',
            source: 'stockbit-keystats',
            capturedAt: DateTime.utc(2026, 12, 20, 3),
          ),
          KuartalLaba(
            periodeKode: '2026-Q3',
            source: 'yahoo-timeseries',
            capturedAt: _diambil,
          ),
        ]),
        'Stockbit dan Yahoo · 2025-Q3 sampai 2026-Q3 · '
        'diambil 20 Des 2026 sampai 22 Des 2026',
      );
    });
  });

  group('rasio dari data Yahoo', () {
    test('PER, PBV, yield, kapitalisasi dari penutupan', () {
      final k = _kpi(_snap());
      expect(k['PER (TTM)']!.nilai, '10,00');
      expect(k['PBV']!.nilai, '2,00');
      expect(k['Dividend yield']!.nilai, '2,00%');
      expect(k['Kapitalisasi']!.nilai, 'Rp 1,0 T');
      expect(k['ROE (TTM)']!.nilai, '20,00%');
    });

    test('nilai buku null atau negatif: PBV "-"', () {
      expect(_kpi(_snap(nilaiBuku: null))['PBV']!.nilai, '-');
      expect(_kpi(_snap(nilaiBuku: -50))['PBV']!.nilai, '-');
    });

    test('dividen 0 ditulis nol, dividen tidak ada "-"', () {
      expect(_kpi(_snap(dividen: 0))['Dividend yield']!.nilai, '0,00%');
      expect(_kpi(_snap(dividen: null))['Dividend yield']!.nilai, '-');
    });

    test('saham laporan USD: PER "-" dengan alasan, PBV diberi catatan', () {
      final k = _kpi(_snap(source: 'yahoo-timeseries-kurs', eps: null));
      expect(k['PER (TTM)']!.nilai, '-');
      expect(k['PER (TTM)']!.ket, 'laporan USD: EPS dikosongkan');
      expect(k['PBV']!.ket, 'harga ÷ nilai buku · dikonversi kurs');
    });

    test('tag perkiraan hanya pada angka Yahoo yang ada', () {
      final yahoo = _kpi(_snap(nilaiBuku: null));
      expect(yahoo['PER (TTM)']!.perkiraan, isTrue);
      expect(yahoo['PBV']!.perkiraan, isFalse, reason: 'isinya "-"');
      expect(yahoo['Free float']!.perkiraan, isFalse);
      expect(yahoo['Free float']!.ket, 'tidak tersedia dari Yahoo');

      final stockbit = _kpi(_snap(source: 'stockbit-keystats'));
      expect(stockbit.values.where((k) => k.perkiraan), isEmpty);
    });
  });

  group('pemilihan baris', () {
    FundamentalSnapshot? pilih(List<Map<String, dynamic>> baris) =>
        FundamentalRepositoryLive.susun(snapshot: baris).snapshot;

    test('Stockbit diutamakan walau periode Yahoo lebih baru', () {
      final s = pilih([
        _baris('2026-Q3', 'yahoo-timeseries'),
        _baris('2026-Q1', 'stockbit-keystats'),
        _baris('2026-Q2', 'stockbit-keystats'),
      ]);
      expect(s!.source, 'stockbit-keystats');
      expect(s.periodeKode, '2026-Q2');
    });

    test('tanpa Stockbit: periode Yahoo terbaru', () {
      final s = pilih([
        _baris('2026-Q1', 'yahoo-timeseries'),
        _baris('2026-Q3', 'yahoo-timeseries-kurs'),
      ]);
      expect(s!.periodeKode, '2026-Q3');
    });

    test('sumber kuartal ikut dibaca', () {
      final d = FundamentalRepositoryLive.susun(
        kuartal: [_baris('2026-Q3', 'yahoo-timeseries')],
      );
      expect(d.kuartal.single.source, 'yahoo-timeseries');
    });
  });

  group('status', () {
    TampilanFundamental tampilan(FundamentalSnapshot s) =>
        TampilanFundamental.dari(
          DataFundamental(snapshot: s),
          sekarang: DateTime.utc(2026, 12, 23),
        );

    test('Yahoo lengkap tidak jadi sebagian hanya karena free float', () {
      expect(tampilan(_snap()).keystats, FreshnessStatus.segar);
    });

    test('kualitas sebagian tetap sebagian', () {
      expect(
        tampilan(_snap(kualitas: 'sebagian')).keystats,
        FreshnessStatus.sebagian,
      );
    });

    test('tidak diperbarui lama: basi', () {
      expect(
        TampilanFundamental.dari(
          DataFundamental(snapshot: _snap()),
          sekarang: DateTime.utc(2027, 2),
        ).keystats,
        FreshnessStatus.basi,
      );
    });
  });
}
