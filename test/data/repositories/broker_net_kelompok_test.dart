import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/repositories/broker_lanjutan_repository_live.dart';

NetHarianBroker _hari(int d) =>
    NetHarianBroker(tanggal: DateTime.utc(2026, 11, d), netSemuaLot: 10);

void main() {
  test('baris nyata BBCA 20 Nov: huruf dan persen BIG dan RITEL', () {
    final seri = BrokerLanjutanRepositoryLive.gabungKelompok(
      [_hari(20)],
      [
        {
          'tanggal': '2026-11-20',
          'net_big_pct': '-20.14',
          'net_ritel_pct': '9.19',
          'huruf_big_hari': 'D',
          'huruf_ritel_hari': 'A',
        },
      ],
    );
    final h = seri.single;
    expect(h.netBigPct, -20.14);
    expect(h.netRitelPct, 9.19);
    expect(h.hurufBig, 'D');
    expect(h.hurufRitel, 'A');
    expect(h.netSemuaLot, 10); // net semua tidak berubah
  });

  test('hari tanpa baris kelompok tetap null, bukan 0', () {
    final seri = BrokerLanjutanRepositoryLive.gabungKelompok(
      [_hari(19), _hari(20)],
      [
        {
          'tanggal': '2026-11-20',
          'net_big_pct': 1.5,
          'net_ritel_pct': null,
          'huruf_big_hari': 'A',
          'huruf_ritel_hari': null,
        },
      ],
    );
    expect(seri.first.netBigPct, isNull);
    expect(seri.first.hurufBig, isNull);
    expect(seri.last.netBigPct, 1.5);
    expect(seri.last.netRitelPct, isNull);
    expect(seri.last.hurufRitel, isNull);
  });

  test('huruf di luar A dan D diabaikan; baris ganda memakai yang pertama', () {
    final seri = BrokerLanjutanRepositoryLive.gabungKelompok(
      [_hari(20)],
      [
        {
          'tanggal': '2026-11-20',
          'net_big_pct': 2,
          'huruf_big_hari': ' ',
          'huruf_ritel_hari': 'X',
        },
        {'tanggal': '2026-11-20', 'net_big_pct': 99},
      ],
    );
    expect(seri.single.netBigPct, 2);
    expect(seri.single.hurufBig, isNull);
    expect(seri.single.hurufRitel, isNull);
  });

  test('tanpa baris kelompok: seri apa adanya', () {
    final asal = [_hari(20)];
    expect(
      BrokerLanjutanRepositoryLive.gabungKelompok(
        asal,
        const [],
      ).single.netBigPct,
      isNull,
    );
  });
}
