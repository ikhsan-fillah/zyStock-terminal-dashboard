import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/data/repositories/harian_saham_repository_live.dart';

void main() {
  group('HarianSahamRepositoryLive.susun (kolom nyata v_orbit_harian, 23 Nov 2026)', () {
    final penuh = <String, dynamic>{
      'kode': 'BBCA',
      'tanggal': '2026-11-20',
      'tutup': '9250.00',
      'ubah_pct': 1.25,
      'vs_ma20_pct': 2,
      'vs_ma50_pct': -1.5,
      'stoch_k': 63.4,
      'vol_rasio': 1.1,
      'c20': 1,
      'm2050': 1,
      'kd': -1,
      'ms': 1,
      'm0': 0,
      'vc': 1,
      'skor': 3,
      'maks': 6,
      'sinyal': 'naik',
      'ada_broker': false,
    };

    test('memetakan angka, tanggal, dan sinyal', () {
      final b = HarianSahamRepositoryLive.susun([penuh]).single;
      expect(b.kode, 'BBCA');
      expect(b.tanggal, DateTime.utc(2026, 11, 20));
      expect(b.tutup, 9250);
      expect(b.ubahPct, 1.25);
      expect(b.vsMa50Pct, -1.5);
      expect(b.volumeRasio, 1.1);
      expect(b.sinyal!.teks, '↗ NAIK +3/6');
      expect(b.sinyal!.adaBroker, isFalse);
      expect(b.sinyal!.kd, -1);
      expect(b.kategori, isNull); // S3: belum ada rentang broker
    });

    test('NULL tetap null: komponen, skor, dan angka tidak menjadi 0', () {
      final b = HarianSahamRepositoryLive.susun([
        {
          'kode': 'AAAA',
          'tanggal': '2026-11-20',
          'tutup': null,
          'ubah_pct': null,
          'stoch_k': null,
          'c20': null,
          'skor': null,
          'maks': null,
          'sinyal': null,
        },
      ]).single;
      expect(b.tutup, isNull);
      expect(b.ubahPct, isNull);
      expect(b.stochK, isNull);
      expect(b.sinyal!.terhitung, isFalse);
      expect(b.sinyal!.c20, isNull);
      expect(b.sinyal!.teks, '-');
    });

    test(
      'komponen di luar −1, 0, 1 dan label asing dianggap tak terhitung',
      () {
        final b = HarianSahamRepositoryLive.susun([
          {...penuh, 'c20': 5, 'sinyal': 'beli'},
        ]).single;
        expect(b.sinyal!.c20, isNull);
        expect(b.sinyal!.label, isNull);
        expect(b.sinyal!.terhitung, isFalse);
      },
    );

    test('label huruf besar (draf lama) tidak dikenali', () {
      final b = HarianSahamRepositoryLive.susun([
        {...penuh, 'sinyal': 'NAIK'},
      ]).single;
      expect(b.sinyal!.label, isNull);
    });

    test('kode IHSG dibuang dari daftar saham', () {
      final hasil = HarianSahamRepositoryLive.susun([
        {...penuh, 'kode': 'IHSG'},
        penuh,
      ]);
      expect(hasil.map((b) => b.kode), ['BBCA']);
    });

    test('komponen broker cb dan cr dibaca; NULL tetap null', () {
      final tanpa = HarianSahamRepositoryLive.susun([penuh]).single.sinyal!;
      expect(tanpa.cb, isNull);
      expect(tanpa.cr, isNull);
      expect(tanpa.komponen.map((k) => k.kode), isNot(contains('CB')));
      final dengan = HarianSahamRepositoryLive.susun([
        {...penuh, 'cb': 1, 'cr': -1, 'maks': 8, 'ada_broker': true},
      ]).single.sinyal!;
      expect((dengan.cb, dengan.cr), (1, -1));
      expect(dengan.komponen.map((k) => k.kode), containsAll(['CB', 'CR']));
      expect(dengan.tooltip, contains('CB +1'));
      expect(dengan.tooltip, contains('CR −1'));
    });

    test('BBCA 20 Nov 2026: baris nyata dari server', () {
      final b = HarianSahamRepositoryLive.susun([
        {
          'kode': 'BBCA',
          'tanggal': '2026-11-20',
          'tutup': 5550,
          'ubah_pct': -1.76991150442478,
          'vs_ma20_pct': 5.6,
          'vs_ma50_pct': -2.2,
          'stoch_k': 86.8951491575301,
          'vol_rasio': 0.613978750070828,
          'c20': 1,
          'm2050': -1,
          'kd': -1,
          'ms': 1,
          'm0': 1,
          'vc': 0,
          'cb': null,
          'cr': null,
          'skor': 1,
          'maks': 6,
          'sinyal': 'netral',
          'ada_broker': false,
        },
      ]).single;
      expect(b.sinyal!.teks, '→ NETRAL +1/6');
      expect(b.sinyal!.vc, 0); // 0 sungguhan, bukan "tidak ada"
      expect(b.sinyal!.cb, isNull);
    });

    test('perhatian_alasan dari server diurai; NULL dan kosong tanpa alasan', () {
      List<String> teks(Object? alasan, [Object? ubah = 1.0]) =>
          HarianSahamRepositoryLive.susun([
            {...penuh, 'perhatian_alasan': alasan, 'ubah_pct': ubah},
          ]).single.alasan.map((a) => a.teks).toList();
      expect(teks('stoch>95; big_akum'), ['STOCH RSI >95', 'BIG ▲']);
      expect(teks('ubah>=4%', -4.5), ['UBAH ▼ ≥4%']);
      expect(teks(''), isEmpty);
      expect(teks(null), isEmpty);
      // Server mengatakan tak ada alasan: hitungan app tidak ikut campur.
      final b = HarianSahamRepositoryLive.susun([
        {...penuh, 'perhatian_alasan': '', 'stoch_k': 99.0},
      ]).single;
      expect(b.perhatian, isFalse);
    });

    test('baris tanpa kode diabaikan', () {
      expect(
        HarianSahamRepositoryLive.susun([
          {...penuh, 'kode': null},
          {...penuh, 'kode': ''},
          penuh,
        ]),
        hasLength(1),
      );
    });

    test('label dan komponen dari server cocok dengan kosakata app', () {
      for (final l in LabelSinyal.values) {
        expect(
          HarianSahamRepositoryLive.susun([
            {...penuh, 'sinyal': l.name},
          ]).single.sinyal!.label,
          l,
        );
      }
    });
  });

  group('HarianSahamRepositoryLive.tabelBelumAda', () {
    test('view belum diterapkan dibaca sebagai kosong', () {
      expect(
        HarianSahamRepositoryLive.tabelBelumAda(
          const PostgrestException(message: 'x', code: 'PGRST205'),
        ),
        isTrue,
      );
      expect(
        HarianSahamRepositoryLive.tabelBelumAda(
          const PostgrestException(message: 'x', code: '42P01'),
        ),
        isTrue,
      );
      expect(
        HarianSahamRepositoryLive.tabelBelumAda(
          const PostgrestException(
            message: "Could not find the table 'public.v_orbit_harian' in the schema cache",
          ),
        ),
        isTrue,
      );
    });

    test('galat lain tetap galat (bukan kosong)', () {
      expect(
        HarianSahamRepositoryLive.tabelBelumAda(
          const PostgrestException(message: 'permission denied', code: '42501'),
        ),
        isFalse,
      );
      expect(HarianSahamRepositoryLive.tabelBelumAda(StateError('x')), isFalse);
    });
  });
}
