import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zystock/core/pemindai/sinyal.dart';
import 'package:zystock/data/repositories/harian_saham_repository_live.dart';

void main() {
  group('HarianSahamRepositoryLive.susun (kolom persis draf 004)', () {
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
      'label': 'NAIK',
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
          'label': null,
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
          {...penuh, 'c20': 5, 'label': 'BELI'},
        ]).single;
        expect(b.sinyal!.c20, isNull);
        expect(b.sinyal!.label, isNull);
        expect(b.sinyal!.terhitung, isFalse);
      },
    );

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
            {...penuh, 'label': l.kata},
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
