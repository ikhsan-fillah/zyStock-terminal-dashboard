import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/penjalan_claude.dart';
import 'package:zystock/data/analisa_b/penjalan_claude_contoh.dart';

HasilMentahClaude _ok(String s) => HasilMentahClaude(
  akhir: AkhirJalanClaude.selesai,
  kodeKeluar: 0,
  stdout: s,
);

const _minta = PermintaanClaude(prompt: 'p', teksSistem: 's', teksSkema: '{}');

void main() {
  group('TokenBatalClaude', () {
    test('batal sekali, idempoten, dan memicu saatBatal', () async {
      final t = TokenBatalClaude();
      expect(t.dibatalkan, isFalse);
      var n = 0;
      unawaited(t.saatBatal.then((_) => n++));
      t
        ..batal()
        ..batal();
      await Future<void>.delayed(Duration.zero);
      expect(t.dibatalkan, isTrue);
      expect(n, 1);
    });
  });

  group('jalankanDenganUlang', () {
    test('tanpa predikat: satu percobaan', () async {
      var n = 0;
      final h = await jalankanDenganUlang(() async {
        n++;
        return _ok('x');
      }, null);
      expect(n, 1);
      expect(h.percobaan, 1);
    });

    test('predikat true: diulang tepat sekali', () async {
      var n = 0;
      final h = await jalankanDenganUlang(() async {
        n++;
        return _ok('x$n');
      }, (_) => true);
      expect(n, 2);
      expect(h.percobaan, 2);
      expect(h.stdout, 'x2');
    });

    test('tidak diulang bila waktu habis, batal, atau keluar != 0', () async {
      for (final akhir in [
        const HasilMentahClaude(akhir: AkhirJalanClaude.waktuHabis),
        const HasilMentahClaude(akhir: AkhirJalanClaude.dibatalkan),
        const HasilMentahClaude(akhir: AkhirJalanClaude.tidakAda),
        const HasilMentahClaude(akhir: AkhirJalanClaude.selesai, kodeKeluar: 1),
      ]) {
        var n = 0;
        await jalankanDenganUlang(() async {
          n++;
          return akhir;
        }, (_) => true);
        expect(n, 1, reason: '${akhir.akhir}');
      }
    });

    test('tidak diulang bila token sudah dibatalkan', () async {
      final t = TokenBatalClaude();
      var n = 0;
      await jalankanDenganUlang(
        () async {
          n++;
          t.batal();
          return _ok('x');
        },
        (_) => true,
        token: t,
      );
      expect(n, 1);
    });
  });

  group('PenjalanClaudeContoh', () {
    test('tanpa penangan: tidakAda, tidak mengarang hasil', () async {
      final p = PenjalanClaudeContoh();
      final h = await p.jalankan(_minta);
      expect(h.akhir, AkhirJalanClaude.tidakAda);
      expect(h.stdout, isEmpty);
      expect(p.permintaanDiterima, hasLength(1));
    });

    test('urut: mengulang sekali lewat predikat', () async {
      final p = PenjalanClaudeContoh.urut([_ok('null'), _ok('baik')]);
      final h = await p.jalankan(
        PermintaanClaude(
          prompt: 'p',
          teksSistem: 's',
          teksSkema: '{}',
          perluUlang: (s) => s == 'null',
        ),
      );
      expect(h.percobaan, 2);
      expect(h.stdout, 'baik');
      expect(p.jumlahPercobaan, 2);
    });

    test('token batal dihormati', () async {
      final t = TokenBatalClaude()..batal();
      final h = await PenjalanClaudeContoh.urut([_ok('x')]).jalankan(
        PermintaanClaude(
          prompt: 'p',
          teksSistem: 's',
          teksSkema: '{}',
          token: t,
        ),
      );
      expect(h.dibatalkan, isTrue);
    });
  });
}
