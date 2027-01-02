import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/watchlist/riwayat.dart';
import 'package:zystock/core/watchlist/universe.dart';

({String kode, int? nBars}) _u(String k, int? n) => (kode: k, nBars: n);
({String kode, bool? brokerCollect, bool? pilihan}) _w(
  String k,
  bool? b, [
  bool? p,
]) => (kode: k, brokerCollect: b, pilihan: p);

void main() {
  group('susunUniverse', () {
    test('WL10. abjad, ber-B tidak lagi di atas', () {
      final d = susunUniverse(
        universe: [_u('BBCA', 1240), _u('AALI', 1240), _u('TLKM', 1240)],
        watchlist: [_w('TLKM', true), _w('BBCA', false)],
      );
      expect(d.map((e) => e.kode), ['AALI', 'BBCA', 'TLKM']);
    });

    test(
      'saham universe tanpa baris watchlist: tanpa B, tidak di watchlist',
      () {
        final d = susunUniverse(
          universe: [_u('AALI', 1240)],
          watchlist: const [],
        );
        expect(d.single.diWatchlist, isFalse);
        expect(d.single.adaB, isFalse);
        expect(d.single.brokerCollect, isNull);
      },
    );

    test('di bawah ambang universe tidak masuk, kecuali ada di watchlist', () {
      final d = susunUniverse(
        universe: [_u('AALI', minimumBarUniverse - 1), _u('BARU', 12)],
        watchlist: [_w('BARU', false)],
      );
      expect(d.map((e) => e.kode), ['BARU']);
      expect(d.single.backfill, isTrue);
      expect(d.single.nBars, 12);
    });

    test('kode yang disembunyikan tidak tampil dari universe', () {
      final d = susunUniverse(
        universe: [_u('PTPP', 1240), _u('AALI', 1240)],
        watchlist: const [],
      );
      expect(d.map((e) => e.kode), ['AALI']);
      expect(kodeDisembunyikanDetail, contains('PTPP'));
    });

    test('kode disembunyikan tetap tampil bila ada di watchlist', () {
      // Supaya pengguna masih bisa menonaktifkannya.
      final d = susunUniverse(
        universe: [_u('PTPP', 1240)],
        watchlist: [_w('PTPP', false)],
      );
      expect(d.single.kode, 'PTPP');
    });

    test('tepat di ambang masuk universe', () {
      expect(dalamUniverse(minimumBarUniverse), isTrue);
      expect(dalamUniverse(minimumBarUniverse - 1), isFalse);
      expect(dalamUniverse(null), isFalse);
    });
  });

  group('hapus hanya untuk backfill', () {
    test('backfill di watchlist boleh dihapus', () {
      const b = BarisUniverse(kode: 'BARU', nBars: 12, diWatchlist: true);
      expect(b.bolehDihapus, isTrue);
    });
    test('sudah punya data: tidak boleh dihapus', () {
      const b = BarisUniverse(kode: 'BBCA', nBars: 1240, diWatchlist: true);
      expect(b.bolehDihapus, isFalse);
    });
    test('backfill tanpa baris watchlist: tidak ada yang dinonaktifkan', () {
      const b = BarisUniverse(kode: 'BARU', nBars: 12);
      expect(b.bolehDihapus, isFalse);
    });
    test('jumlah bar tidak diketahui bukan backfill', () {
      const b = BarisUniverse(kode: 'X', diWatchlist: true);
      expect(b.bolehDihapus, isFalse);
    });
  });

  group('chip dan batas B 10', () {
    final daftar = [
      for (var i = 0; i < 10; i++)
        BarisUniverse(
          kode: 'K$i',
          nBars: 1240,
          diWatchlist: true,
          brokerCollect: i < 10,
        ),
    ];
    test('label chip', () {
      expect(labelChip(FilterUniverse.semua, daftar), 'Semua 10');
      expect(labelChip(FilterUniverse.b, daftar), 'Broker 10/10');
    });
    test('filter B', () {
      expect(saringUniverse(daftar, FilterUniverse.b), hasLength(10));
      expect(saringUniverse(daftar, FilterUniverse.semua), hasLength(10));
    });
    test('B penuh (10) ditolak, B ke-10 masih boleh', () {
      expect(bolehTambahB(daftar), isFalse);
      expect(bolehTambahB(daftar.sublist(1, 10)), isTrue);
      expect(maksBrokerWatchlist, 10);
    });
    test('brokerCollect null tidak dihitung B (kolom tak terbaca)', () {
      const b = BarisUniverse(kode: 'X', nBars: 1240, diWatchlist: true);
      expect(b.adaB, isFalse);
      expect(jumlahB([b]), 0);
    });
  });

  group('tiga daftar (WL1)', () {
    // Empat keadaan: Watchlist saja, Broker saja, keduanya, tidak keduanya.
    final daftar = susunUniverse(
      universe: [_u('TDKA', 1240), _u('LUAR', 1240)],
      watchlist: [
        _w('WLSJ', false, true),
        _w('BRSJ', true, false),
        _w('DUAA', true, true),
        _w('TDKA', false, false),
      ],
    );
    List<String> kode(FilterUniverse f) => [
      for (final e in saringUniverse(daftar, f)) e.kode,
    ];

    test('isi tiap daftar, urut abjad', () {
      expect(kode(FilterUniverse.semua), [
        'BRSJ',
        'DUAA',
        'LUAR',
        'TDKA',
        'WLSJ',
      ]);
      expect(kode(FilterUniverse.watchlist), ['DUAA', 'WLSJ']);
      expect(kode(FilterUniverse.b), ['BRSJ', 'DUAA']);
    });

    test('label chip', () {
      expect(labelChip(FilterUniverse.semua, daftar), 'Semua 5');
      expect(labelChip(FilterUniverse.watchlist, daftar), 'Watchlist 2');
      expect(labelChip(FilterUniverse.b, daftar), 'Broker 2/10');
    });

    test('urutan chip: Semua, Watchlist, Broker', () {
      expect(FilterUniverse.values, [
        FilterUniverse.semua,
        FilterUniverse.watchlist,
        FilterUniverse.b,
      ]);
    });
  });

  group('WL2. kolom pilihan belum ada', () {
    test('semua baris watchlist berpilihan null: Watchlist ditulis "-"', () {
      final daftar = susunUniverse(
        universe: [_u('AALI', 1240)],
        watchlist: [_w('BBCA', true), _w('TLKM', false)],
      );
      expect(kolomPilihanAda(daftar), isFalse);
      expect(labelChip(FilterUniverse.watchlist, daftar), 'Watchlist -');
    });

    test('kolom ada tetapi belum ada yang dipilih: 0 sungguhan', () {
      final daftar = susunUniverse(
        universe: const [],
        watchlist: [_w('BBCA', false, false)],
      );
      expect(kolomPilihanAda(daftar), isTrue);
      expect(labelChip(FilterUniverse.watchlist, daftar), 'Watchlist 0');
    });

    test('belum punya baris watchlist sama sekali: 0, bukan "-"', () {
      final daftar = susunUniverse(
        universe: [_u('AALI', 1240)],
        watchlist: const [],
      );
      expect(labelChip(FilterUniverse.watchlist, daftar), 'Watchlist 0');
    });
  });
}
