import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/baca_keluaran.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';

import 'berkas_contoh.dart';

/// FIXTURE SINTETIS. Kunci `mentah` di contoh/hasil-uji/*.json KOSONG (null)
/// di keenam berkas, jadi stdout asli tidak ada. Di sini kunci
/// `structured_output` dan `usage` dibungkus ke bentuk stdout yang
/// TERDOKUMENTASI (type, subtype, is_error, result, structured_output, usage,
/// total_cost_usd). PERLU DICEK: bentuk stdout asli `claude --output-format
/// json` terhadap keluaran sungguhan.
String _stdoutSintetis(Map<String, dynamic> berkas) => jsonEncode({
  'type': 'result',
  'subtype': 'success',
  'is_error': false,
  'result': '',
  'structured_output': berkas['structured_output'],
  'usage': berkas['usage'],
  'total_cost_usd': berkas['total_cost_usd_perkiraan'] ?? 0,
});

String _galat(String result, {String subtype = 'error_during_execution'}) =>
    jsonEncode({
      'type': 'result',
      'subtype': subtype,
      'is_error': true,
      'result': result,
    });

KeluaranGagal _gagal(HasilKeluaranClaude h) {
  expect(h, isA<KeluaranGagal>());
  return h as KeluaranGagal;
}

void main() {
  group('enam hasil uji (fixture SINTETIS) dibaca sama', () {
    for (final h in daftarHasilUji) {
      test(h.berkas, () {
        final berkas = hasilUji(h.berkas);
        final hasil = bacaKeluaranClaude(
          kodeKeluar: 0,
          stdout: _stdoutSintetis(berkas),
        );
        expect(hasil, isA<KeluaranSukses>());
        final s = hasil as KeluaranSukses;
        expect(s.structuredOutput, equals(berkas['structured_output']));
        final usage = berkas['usage'] as Map<String, dynamic>;
        expect(s.usage!.outputTokens, usage['output_tokens']);
        expect(
          s.usage!.cacheCreationInputTokens,
          usage['cache_creation_input_tokens'],
        );
        expect(s.biayaUsd, berkas['total_cost_usd_perkiraan']);
      });
    }

    test('total token masuk dijumlah dari tiga kunci', () {
      final hasil = bacaKeluaranClaude(
        kodeKeluar: 0,
        stdout: _stdoutSintetis(hasilUji('BBCA_sonnet_uji4')),
      ) as KeluaranSukses;
      expect(hasil.usage!.totalMasuk, 2 + 10456 + 0);
    });

    test('BOM dan baris baru di ujung diabaikan', () {
      final hasil = bacaKeluaranClaude(
        kodeKeluar: 0,
        stdout: '\uFEFF${_stdoutSintetis(hasilUji('COCO_sonnet_uji4'))}\r\n',
      );
      expect(hasil, isA<KeluaranSukses>());
    });

    test('usage dan biaya tidak ada: null, bukan 0 (aturan d)', () {
      final hasil = bacaKeluaranClaude(
        kodeKeluar: 0,
        stdout: jsonEncode({
          'is_error': false,
          'structured_output': {'arah': 'naik'},
        }),
      ) as KeluaranSukses;
      expect(hasil.usage, isNull);
      expect(hasil.biayaUsd, isNull);
    });
  });

  group('gagal', () {
    test('kode keluar bukan 0', () {
      final g = _gagal(
        bacaKeluaranClaude(
          kodeKeluar: 1,
          stdout: _stdoutSintetis(hasilUji('BBCA_sonnet_uji4')),
        ),
      );
      expect(g.penyebab, PenyebabGagal.periksa);
      expect(g.bolehUlang, isFalse);
    });

    test('JSON rusak', () {
      final g = _gagal(
        bacaKeluaranClaude(kodeKeluar: 0, stdout: '{"type":"res'),
      );
      expect(g.penyebab, PenyebabGagal.periksa);
      expect(g.bolehUlang, isFalse);
    });

    test('stdout kosong dan bukan objek', () {
      expect(
        _gagal(bacaKeluaranClaude(kodeKeluar: 0, stdout: '')).penyebab,
        PenyebabGagal.periksa,
      );
      expect(
        _gagal(bacaKeluaranClaude(kodeKeluar: 0, stdout: '[1,2]')).penyebab,
        PenyebabGagal.periksa,
      );
    });

    test('structured_output null: gagal periksa dan boleh diulang sekali', () {
      final g = _gagal(
        bacaKeluaranClaude(
          kodeKeluar: 0,
          stdout: jsonEncode({
            'type': 'result',
            'subtype': 'success',
            'is_error': false,
            'result': 'selesai',
            'structured_output': null,
          }),
        ),
      );
      expect(g.penyebab, PenyebabGagal.periksa);
      expect(g.bolehUlang, isTrue);
    });

    test('structured_output tidak ada kuncinya, atau bukan objek', () {
      final tanpaKunci = _gagal(
        bacaKeluaranClaude(
          kodeKeluar: 0,
          stdout: jsonEncode({'is_error': false, 'result': 'x'}),
        ),
      );
      expect(tanpaKunci.bolehUlang, isTrue);
      final daftar = _gagal(
        bacaKeluaranClaude(
          kodeKeluar: 0,
          stdout: jsonEncode({
            'is_error': false,
            'structured_output': [1],
          }),
        ),
      );
      expect(daftar.penyebab, PenyebabGagal.periksa);
      expect(daftar.bolehUlang, isFalse);
    });

    test('is_error true', () {
      final g = _gagal(
        bacaKeluaranClaude(kodeKeluar: 0, stdout: _galat('terjadi galat')),
      );
      expect(g.penyebab, PenyebabGagal.periksa);
      expect(g.bolehUlang, isFalse);
    });

    test('is_error true meski structured_output ada: tetap gagal', () {
      final g = _gagal(
        bacaKeluaranClaude(
          kodeKeluar: 0,
          stdout: jsonEncode({
            'is_error': true,
            'structured_output': {'arah': 'naik'},
          }),
        ),
      );
      expect(g.rincian, contains('is_error'));
    });
  });

  group(
    'pesan batas kuota dan rate limit -> langganan (PERLU DICEK polanya)',
    () {
      const pesan = [
        'Claude AI usage limit reached|1765800000',
        "5-hour limit reached ∙ resets 3pm",
        'You have hit your weekly limit',
        'API Error: 429 {"type":"error","error":{"type":"rate_limit_error"}}',
        'Rate limit exceeded. Please try again later.',
        'Quota exceeded for this account',
        'Too many requests',
      ];
      for (final p in pesan) {
        test('is_error: "$p"', () {
          final g = _gagal(
            bacaKeluaranClaude(kodeKeluar: 0, stdout: _galat(p)),
          );
          expect(g.penyebab, PenyebabGagal.langganan);
          expect(g.bolehUlang, isFalse);
        });
      }

      test('kode keluar 1, pesan di stderr, stdout kosong', () {
        final g = _gagal(
          bacaKeluaranClaude(
            kodeKeluar: 1,
            stdout: '',
            stderr: 'Error: Claude usage limit reached. Your limit will reset at 3pm.',
          ),
        );
        expect(g.penyebab, PenyebabGagal.langganan);
      });

      test(
        'structured_output null tetapi result menyebut limit: langganan',
        () {
          final g = _gagal(
            bacaKeluaranClaude(
              kodeKeluar: 0,
              stdout: jsonEncode({
                'is_error': false,
                'result': 'You have reached your usage limit',
                'structured_output': null,
              }),
            ),
          );
          expect(g.penyebab, PenyebabGagal.langganan);
          expect(g.bolehUlang, isFalse);
        },
      );

      test('kata mirip tidak dianggap batas langganan', () {
        for (final t in const [
          'generate separate accurate output',
          'terjadi galat umum',
          'unlimited',
        ]) {
          expect(cocokBatasLangganan(t), isFalse, reason: t);
        }
      });

      test('hasil SUKSES yang kebetulan memuat kata "limit" tetap sukses', () {
        final hasil = bacaKeluaranClaude(
          kodeKeluar: 0,
          stdout: jsonEncode({
            'is_error': false,
            'result': 'limit order di zona entry; rate of change',
            'structured_output': {'arah': 'sideways'},
          }),
        );
        expect(hasil, isA<KeluaranSukses>());
      });
    },
  );

  group('belum login -> login (PERLU DICEK polanya)', () {
    test('Not logged in', () {
      final g = _gagal(
        bacaKeluaranClaude(
          kodeKeluar: 1,
          stdout: _galat('Not logged in · Please run /login'),
        ),
      );
      expect(g.penyebab, PenyebabGagal.login);
    });

    test('batas langganan didahulukan daripada login bila keduanya cocok', () {
      final g = _gagal(
        bacaKeluaranClaude(
          kodeKeluar: 1,
          stdout: '',
          stderr: 'rate limit; please run /login',
        ),
      );
      expect(g.penyebab, PenyebabGagal.langganan);
    });
  });
}
