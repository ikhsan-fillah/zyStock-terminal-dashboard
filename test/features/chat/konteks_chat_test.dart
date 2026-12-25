import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/bersama/jam.dart';
import 'package:zystock/core/format/format_angka.dart';
import 'package:zystock/core/idx/kode_saham.dart';
import 'package:zystock/core/idx/tick_size.dart';
import 'package:zystock/core/indikator/sr_fibo.dart';
import 'package:zystock/core/status/freshness_status.dart';
import 'package:zystock/data/models/broker_models.dart';
import 'package:zystock/data/models/price_bar.dart';
import 'package:zystock/data/repositories/broker_repository.dart';
import 'package:zystock/data/repositories/harga_repository_contoh.dart';
import 'package:zystock/data/repositories/providers.dart';
import 'package:zystock/features/chat/konteks_chat.dart';
import 'package:zystock/features/utama/chart/level_tampil.dart';

/// Broker 7D yang berakhir di [tanggal].
class _Broker implements BrokerRepository {
  _Broker(this.tanggal, {this.gagal = false});

  final DateTime tanggal;
  final bool gagal;

  @override
  Future<BrokerRingkasan?> ringkasan(
    String ticker, {
    DateTime? tanggal,
    String rentang = 'Latest',
    String investor = 'all',
  }) async {
    if (gagal) throw StateError('broker gagal');
    BrokerRow baris(String kode, SisiBroker sisi, double lot) => BrokerRow(
      kodeBroker: kode,
      sisi: sisi,
      tanggal: this.tanggal,
      lot: lot,
    );
    return BrokerRingkasan(
      ticker: ticker,
      tanggal: this.tanggal,
      beli: [baris('AA', SisiBroker.beli, 1500)],
      jual: [baris('BB', SisiBroker.jual, 700)],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<List<PriceBar>> _bar(String kode) =>
    const HargaRepositoryContoh().bar(kode, jumlah: 500);

/// Jam tepat sesudah bar contoh terakhir, supaya data tidak basi.
Future<DateTime> _sesudahBarTerakhir(String kode) async {
  final t = (await _bar(kode)).last.tradeDate;
  return DateTime.utc(t.year, t.month, t.day, 14);
}

Future<ProviderContainer> _wadah({
  BrokerRepository? broker,
  DateTime? sekarang,
}) async {
  final jam = sekarang ?? await _sesudahBarTerakhir('BBCA');
  final wadah = ProviderContainer(
    overrides: [
      hargaRepositoryProvider.overrideWithValue(const HargaRepositoryContoh()),
      sumberJamProvider.overrideWithValue(() => jam),
      if (broker != null) brokerRepositoryProvider.overrideWithValue(broker),
    ],
  );
  addTearDown(wadah.dispose);
  return wadah;
}

Future<KonteksChat> _susun(ProviderContainer w, String kode) =>
    w.read(penyusunKonteksChatProvider)(kode);

SumberDataChat _sumber(KonteksChat k, String nama) =>
    k.sumber.singleWhere((s) => s.nama == nama);

void main() {
  test('saham: teks berisi data saham itu, level 90 bar bila chart belum '
      'pernah dibuka', () async {
    final akhir = (await _bar('BBCA')).last.tradeDate;
    final w = await _wadah(broker: _Broker(akhir));
    final k = await _susun(w, 'BBCA');
    final teks = k.data.teks;
    expect(k.kode, 'BBCA');
    expect(teks, contains('# Data saham BBCA (IDX), tanggal acuan '));
    expect(teks, contains('(jendela 90 bar)'));
    expect(teks, contains('Net beli teratas (lot): AA 1.500'));
    expect(teks, contains('Net jual teratas (lot): BB 700'));
    expect(_sumber(k, 'Harga').status, FreshnessStatus.segar);
    expect(_sumber(k, 'Broker').status, FreshnessStatus.segar);
    expect(_sumber(k, 'Berita').status, FreshnessStatus.dimatikan);
    expect(k.basi, isFalse);
  });

  test('level memakai jendela chart, angkanya sama dengan label', () async {
    final w = await _wadah();
    final akhir = (await _bar('BBCA')).last.tradeDate;
    const sr = HasilSr(
      support: [LevelSr(5962, 2)],
      resist: [LevelSr(12345, 1)],
    );
    w
        .read(levelTampilProvider.notifier)
        .lapor('BBCA', LevelTampil(jumlahBar: 30, tanggalAkhir: akhir, sr: sr));
    final k = await _susun(w, 'BBCA');
    final s1 = formatInt(bulatkanKeTick(5962));
    expect(k.data.teks, contains('(jendela 30 bar)'));
    expect(k.data.teks, contains('S1 $s1 (2 sentuhan)'));
    expect(k.data.angkaLevel['S1'], bulatkanKeTick(5962)!.toDouble());
  });

  test('chart tertutup dan data sudah maju: jumlah bar terakhir dipakai pada '
      'data terbaru', () async {
    final w = await _wadah();
    w
        .read(levelTampilProvider.notifier)
        .lapor(
          'BBCA',
          LevelTampil(
            jumlahBar: 30,
            tanggalAkhir: DateTime.utc(2000, 1, 3),
            sr: const HasilSr(support: [LevelSr(1, 9)], resist: []),
            disembunyikan: true,
          ),
        );
    final k = await _susun(w, 'BBCA');
    expect(k.data.teks, contains('(jendela 30 bar)'));
    expect(k.data.teks, isNot(contains('(9 sentuhan)')));
    expect(k.data.teks, contains('S/R sedang disembunyikan di chart'));
  });

  test('broker gagal dibaca: ditulis "-", statusnya tampil, chat tidak '
      'gagal', () async {
    final akhir = (await _bar('BBCA')).last.tradeDate;
    final w = await _wadah(broker: _Broker(akhir, gagal: true));
    final k = await _susun(w, 'BBCA');
    expect(k.data.teks, contains('# Data saham BBCA'));
    expect(k.data.teks, isNot(contains('teratas (lot)')));
    final s = _sumber(k, 'Broker');
    expect(s.status, FreshnessStatus.kosong);
    expect(s.keterangan, 'gagal dibaca');
  });

  test('data lama ditandai BASI, tetap disusun', () async {
    final w = await _wadah(sekarang: DateTime.utc(2027, 6, 1, 14));
    final k = await _susun(w, 'BBCA');
    expect(k.basi, isTrue);
    expect(k.data.teks, contains('data ini BASI'));
    expect(_sumber(k, 'Harga').status, FreshnessStatus.basi);
  });

  test('IHSG: tanpa level, ML, dan broker', () async {
    final w = await _wadah();
    final k = await _susun(w, kodeIhsgYahoo);
    expect(k.data.teks, contains('# Data IHSG, tanggal acuan '));
    expect(k.data.teks, contains('## Arah saham yang dipantau'));
    expect(k.data.teks, isNot(contains('## Level')));
    expect(k.data.level, isNull);
    expect([for (final s in k.sumber) s.nama], ['Harga', 'Arah', 'Berita']);
  });

  test('saham tanpa riwayat harga: "-", bukan galat', () async {
    final w = await _wadah();
    final k = await _susun(w, 'ZZZZ');
    expect(k.data.tanggalAcuan, '-');
    expect(_sumber(k, 'Harga').status, FreshnessStatus.kosong);
  });
}
