import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/konstanta_analisa_b.dart';

void main() {
  group('konstanta analisa B', () {
    test('nilai sesuai putusan 15 Des 2026 14.55 WIB', () {
      expect(ruleVersionAnalisaB, 'swing-claude-cli-v1');
      expect(batasHarianAnalisaB, 5);
      expect(batasWaktuAnalisaB, const Duration(minutes: 3));
      expect(modelAnalisaB, 'sonnet');
      expect(zonaWaktuAnalisaB, 'Asia/Jakarta');
      expect(selisihWibAnalisaB, const Duration(hours: 7));
    });

    test('argumen claude memuat semua flag G8 dan tidak memuat --bare', () {
      final a = argumenClaudeAnalisaB(skemaJson: '{}', berkasSistem: 's.txt');
      for (final flag in const [
        '-p',
        '--model',
        '--output-format',
        '--json-schema',
        '--system-prompt-file',
        '--tools',
        '--strict-mcp-config',
        '--disallowedTools',
        '--no-session-persistence',
        '--permission-prompts',
      ]) {
        expect(a, contains(flag), reason: flag);
      }
      expect(a, isNot(contains('--bare')));
      expect(a[a.indexOf('--model') + 1], 'sonnet');
      expect(a[a.indexOf('--output-format') + 1], 'json');
      expect(a[a.indexOf('--json-schema') + 1], '{}');
      expect(a[a.indexOf('--system-prompt-file') + 1], 's.txt');
      expect(a[a.indexOf('--tools') + 1], '');
      expect(a[a.indexOf('--disallowedTools') + 1], 'mcp__*');
      expect(a[a.indexOf('--permission-prompts') + 1], 'none');
    });

    test(
      'rule_version, batas harian, dan batas waktu tidak diduplikasi di lib/',
      () {
        final pola = RegExp("swing-claude-cli-v1");
        final pelanggaran = <String>[];
        for (final f
            in Directory('lib')
                .listSync(recursive: true)
                .whereType<File>()
                .where((f) => f.path.endsWith('.dart'))) {
          if (f.path
              .replaceAll('\\', '/')
              .endsWith('core/swing/analisa_b/konstanta_analisa_b.dart')) {
            continue;
          }
          if (pola.hasMatch(f.readAsStringSync())) pelanggaran.add(f.path);
        }
        expect(pelanggaran, isEmpty, reason: pelanggaran.join('\n'));
      },
    );
  });

  group('aset analisa B', () {
    test('prompt sistem terdaftar di pubspec dan terbaca', () async {
      final teks = await rootBundle.loadString(pathAsetSistemAnalisaB);
      expect(teks.trim(), isNotEmpty);
      expect(teks, contains('SATU rencana swing'));
    });

    test('skema JSON terbaca dan memuat kolom swing_analisa', () async {
      final teks = await rootBundle.loadString(pathAsetSkemaAnalisaB);
      final j = jsonDecode(teks) as Map<String, dynamic>;
      expect(j['type'], 'object');
      expect((j['required'] as List).cast<String>().toSet(), {
        'arah',
        'bias',
        'zona_bawah',
        'zona_atas',
        'sl',
        'tp1',
        'tp2',
        'keyakinan',
        'argumen',
        'syarat_batal',
        'level_batal',
      });
    });

    test('nama aset memuat nomor versi yang sama dengan konstanta', () {
      expect(pathAsetSistemAnalisaB, contains('.$versiAsetAnalisaB.'));
      expect(pathAsetSkemaAnalisaB, contains('.$versiAsetAnalisaB.'));
    });
  });
}
