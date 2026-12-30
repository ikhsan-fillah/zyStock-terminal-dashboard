// H3: rasio harga memakai harga siang (FS1 sampai FS5).
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/fundamental_models.dart';
import 'package:zystock/features/fundamental/panel_kpi.dart';

final _tanggal = DateTime.utc(2026, 12, 28);

final _siang = HargaAcuan(
  close: 6000,
  tanggal: _tanggal,
  waktuSiang: DateTime.utc(2026, 12, 29, 6, 38),
  penutupan: 5000,
);
final _tutup = HargaAcuan(close: 5000, tanggal: _tanggal);

FundamentalSnapshot _snap({double? eps = 500}) => FundamentalSnapshot(
  ticker: 'AAAA',
  periodeKode: '2026-Q3',
  source: 'stockbit',
  capturedAt: DateTime.utc(2026, 12, 22),
  epsTtm: eps,
  nilaiBukuPerSaham: 2000,
  roeTtm: 0.2,
  sahamBeredar: 1000000,
  dividenTtm: 300,
);

Map<String, Kpi> _kpi(HargaAcuan h, {double? eps = 500}) => {
  for (final k in susunKpi(_snap(eps: eps), h)) k.label: k,
};

void main() {
  test('FS1: PER, PBV, kapitalisasi, yield ikut harga; ROE tidak', () {
    final siang = _kpi(_siang);
    final tutup = _kpi(_tutup);
    for (final label in [
      'PER (TTM)',
      'PBV',
      'Kapitalisasi',
      'Dividend yield',
    ]) {
      expect(siang[label]!.nilai, isNot(tutup[label]!.nilai), reason: label);
      expect(siang[label]!.ket, startsWith('sementara, harga 13.38'));
      expect(tutup[label]!.ket, startsWith('penutupan 28 Des'));
    }
    expect(siang['ROE (TTM)']!.nilai, tutup['ROE (TTM)']!.nilai);
    expect(siang['ROE (TTM)']!.ket, tutup['ROE (TTM)']!.ket);
  });

  test('FS3, FS4: kalimat asal harga', () {
    expect(
      teksAcuanHarga(_siang),
      'dihitung dari harga 13.38 WIB, sementara',
    );
    expect(
      teksAcuanHarga(
        HargaAcuan(
          close: 5000,
          tanggal: _tanggal,
          catatan: 'belum ada transaksi hari ini',
        ),
      ),
      startsWith('belum ada transaksi hari ini, dihitung dari penutupan'),
    );
  });

  test('tanpa data sama sekali tidak menyebut sebab', () {
    final k = {for (final x in susunKpi(null, _siang)) x.label: x};
    expect(k['PER (TTM)']!.ket, 'harga ÷ EPS 12 bulan');
    expect(k['Dividend yield']!.ket, 'dividen 12 bulan');
  });

  test('FS5: alasan PER "-"', () {
    expect(
      _kpi(_siang, eps: null)['PER (TTM)']!.ket,
      'laba 12 bulan belum lengkap',
    );
    expect(_kpi(_siang, eps: 0)['PER (TTM)']!.ket, 'EPS tidak positif');
    expect(_kpi(_siang, eps: -1)['PER (TTM)']!.ket, 'laba 12 bulan negatif');
  });
}
