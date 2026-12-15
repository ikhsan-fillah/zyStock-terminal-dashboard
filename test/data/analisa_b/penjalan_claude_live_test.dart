@Timeout(Duration(minutes: 5))
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/konstanta_analisa_b.dart';
import 'package:zystock/core/swing/analisa_b/penjalan_claude.dart';
import 'package:zystock/data/analisa_b/penjalan_claude_live.dart';

import 'claude_palsu_kompilasi.dart';

/// Tes penjalan live dengan "claude" palsu yang dikompilasi menjadi .exe
/// (test/data/analisa_b/claude_palsu.dart). Tidak ada claude sungguhan.
const _skema =
    '{"type":"object",\n "properties":{"arah":{"type":"string"}},\n'
    ' "required":["arah"]}';
const _sistem = 'Kamu analis swing. Harga −5 · ok.';

late Directory _tmp;
late String _exe;

PermintaanClaude _minta(
  String mode, {
  String? prompt,
  Duration? batas,
  TokenBatalClaude? token,
  bool Function(String)? ulang,
}) => PermintaanClaude(
  prompt: prompt ?? 'MODE:$mode\nisi',
  teksSistem: _sistem,
  teksSkema: _skema,
  batasWaktu: batas ?? const Duration(seconds: 30),
  token: token,
  perluUlang: ulang,
);

PenjalanClaudeLive _buat({
  Map<String, String>? induk,
  Future<String?> Function()? cari,
}) => PenjalanClaudeLive(
  cariClaude: cari ?? () async => _exe,
  akarData: Directory('${_tmp.path}${Platform.pathSeparator}akar'),
  lingkunganInduk:
      induk ?? {...Platform.environment, 'ANTHROPIC_FOO': 'jangan-bocor'},
);

Map<String, dynamic> _laporan(HasilMentahClaude h) =>
    (jsonDecode(h.stdout) as Map<String, dynamic>)['laporan']
        as Map<String, dynamic>;

bool _prosesHidup(int pid) {
  final r = Process.runSync('tasklist', ['/FI', 'PID eq $pid', '/NH']);
  return (r.stdout as String).contains('$pid');
}

bool _nullKeluaran(String s) {
  try {
    final j = jsonDecode(s);
    return j is! Map || j['structured_output'] == null;
  } on FormatException {
    return true;
  }
}

String _norm(String s) => s.replaceAll('\\', '/').toLowerCase();

void main() {
  setUpAll(() async {
    _tmp = await Directory.systemTemp.createTemp('zy_b3_');
    _exe = await kompilasiClaudePalsu(
      Directory('${_tmp.path}${Platform.pathSeparator}palsu'),
    );
  });

  tearDownAll(() async {
    try {
      await _tmp.delete(recursive: true);
    } on FileSystemException {
      // Berkas exe bisa masih terkunci sesaat di Windows.
    }
  });

  group('PenjalanClaudeLive dengan claude palsu', () {
    test(
      'sukses: stdin UTF-8 utuh, argumen G8, folder kerja, env disaring',
      () async {
        const prompt = 'MODE:sukses\nHarga turun −5 · ± é 日本 selisih −0,25';
        final penjalan = _buat();
        final h = await penjalan.jalankan(_minta('sukses', prompt: prompt));

        expect(h.berhasilKeluar, isTrue);
        expect(h.akhir, AkhirJalanClaude.selesai);
        expect(h.kodeKeluar, 0);
        expect(h.percobaan, 1);
        expect(h.durasi, greaterThan(Duration.zero));
        final l = _laporan(h);

        // G10: prompt non-ASCII sampai utuh.
        expect(l['stdin'], prompt);

        // G8: argumen dari argumenClaudeAnalisaB; skema dipadatkan.
        final a = (l['args'] as List).cast<String>();
        final skemaPadat = jsonEncode(jsonDecode(_skema));
        expect(a.first, '-p');
        expect(a[a.indexOf('--json-schema') + 1], skemaPadat);
        expect(a[a.indexOf('--tools') + 1], '');
        expect(a[a.indexOf('--disallowedTools') + 1], 'mcp__*');
        expect(a, contains('--strict-mcp-config'));
        expect(a, contains('--no-session-persistence'));
        expect(a, isNot(contains('--bare')));
        expect(a[a.indexOf('--model') + 1], modelAnalisaB);

        // G9: berjalan di folder kerja khusus berisi salinan aset.
        expect(_norm(l['cwd'] as String), _norm(penjalan.folderKerja.path));
        expect(_norm(penjalan.folderKerja.path), endsWith('zystock/analisa-b'));
        final berkas = (l['berkas'] as Map).cast<String, String>();
        expect(berkas[namaBerkasSistemAnalisaB], _sistem);
        expect(berkas[namaBerkasSkemaAnalisaB], _skema);
        final fileSistem = a[a.indexOf('--system-prompt-file') + 1];
        expect(_norm(fileSistem), endsWith(namaBerkasSistemAnalisaB));

        // G7: tidak ada variabel berawalan ANTHROPIC_ di proses anak, tetapi
        // variabel lain (PATH) ikut.
        final env = (l['env'] as List).cast<String>();
        expect(
          env.where((k) => k.toUpperCase().startsWith('ANTHROPIC_')),
          isEmpty,
        );
        expect(env.map((k) => k.toUpperCase()), contains('PATH'));
        expect(penjalan.adaVariabelTerlarangDiInduk, isTrue);
      },
    );

    test('folder kerja dikosongkan tiap jalan', () async {
      final penjalan = _buat();
      await penjalan.folderKerja.create(recursive: true);
      await File(
        '${penjalan.folderKerja.path}${Platform.pathSeparator}sisa.txt',
      ).writeAsString('sisa jalan lama');
      final h = await penjalan.jalankan(_minta('sukses'));
      final berkas = (_laporan(h)['berkas'] as Map).keys.cast<String>().toSet();
      expect(berkas, {namaBerkasSistemAnalisaB, namaBerkasSkemaAnalisaB});
    });

    test(
      'log per jalan memuat argumen ringkas dan stdout mentah (G17)',
      () async {
        final penjalan = _buat();
        final h = await penjalan.jalankan(
          _minta('sukses', prompt: 'MODE:sukses\nRAHASIA-PROMPT'),
        );
        final logs = penjalan.folderLog
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.log'))
            .toList();
        expect(logs, isNotEmpty);
        final isi = logs.last.readAsStringSync();
        final n = jsonEncode(jsonDecode(_skema)).length;
        expect(isi, contains('<skema $n karakter>'));
        expect(isi, contains('kode_keluar: 0'));
        expect(isi, contains('--- stdout mentah ---'));
        expect(isi, contains('"structured_output"'));
        // Prompt dan env tidak ditulis ke bagian kepala log (palsu memantulkan
        // stdin ke stdout, jadi yang diperiksa hanya bagian sebelum stdout).
        final kepala = isi.split('--- stdout mentah ---').first;
        expect(kepala, isNot(contains('RAHASIA-PROMPT')));
        expect(kepala, isNot(contains('jangan-bocor')));
        expect(h.stdout, isNotEmpty);
      },
    );

    test('keluar != 0 dilaporkan apa adanya dengan stderr', () async {
      final h = await _buat().jalankan(_minta('keluar3'));
      expect(h.akhir, AkhirJalanClaude.selesai);
      expect(h.kodeKeluar, 3);
      expect(h.berhasilKeluar, isFalse);
      expect(h.stderr, contains('galat palsu'));
      expect(h.stdout, isEmpty);
    });

    test(
      'JSON rusak dikembalikan mentah; penguraian urusan pemanggil',
      () async {
        final h = await _buat().jalankan(_minta('rusak'));
        expect(h.berhasilKeluar, isTrue);
        expect(h.stdout, '{bukan json');
      },
    );

    test('stdout kosong dua kali: diulang sekali lalu menyerah', () async {
      var dipanggil = 0;
      final h = await _buat().jalankan(
        _minta(
          'kosong',
          ulang: (s) {
            dipanggil++;
            return s.trim().isEmpty;
          },
        ),
      );
      expect(h.percobaan, 2);
      expect(h.stdout, isEmpty);
      expect(dipanggil, 1);
    });

    test('structured_output null dua kali: ulang sekali, tetap null', () async {
      final h = await _buat().jalankan(
        _minta('null_dua', ulang: _nullKeluaran),
      );
      expect(h.percobaan, 2);
      expect(_nullKeluaran(h.stdout), isTrue);
    });

    test('structured_output null sekali: percobaan kedua berhasil', () async {
      final h = await _buat().jalankan(
        _minta('null_sekali:u1', ulang: _nullKeluaran),
      );
      expect(h.percobaan, 2);
      expect(_nullKeluaran(h.stdout), isFalse);
      // Argumen pengulangan sama dengan G8 (USULAN, jawaban bawaan 11).
      final a = (_laporan(h)['args'] as List).cast<String>();
      expect(a[a.indexOf('--tools') + 1], '');
      expect(a, contains('--strict-mcp-config'));
    });

    test('keluar != 0 tidak diulang', () async {
      var dipanggil = 0;
      final h = await _buat().jalankan(
        _minta(
          'keluar3',
          ulang: (_) {
            dipanggil++;
            return true;
          },
        ),
      );
      expect(h.percobaan, 1);
      expect(dipanggil, 0);
    });

    test('menggantung sampai batas waktu: dibunuh, akhir waktuHabis', () async {
      final jam = Stopwatch()..start();
      final h = await _buat().jalankan(
        _minta('gantung', batas: const Duration(seconds: 1)),
      );
      jam.stop();
      expect(h.akhir, AkhirJalanClaude.waktuHabis);
      expect(h.waktuHabis, isTrue);
      expect(h.kodeKeluar, isNull);
      expect(h.stdout, 'mulai'); // keluaran sebagian tetap terbawa
      expect(jam.elapsed, lessThan(const Duration(seconds: 20)));
    });

    test('batal di tengah jalan', () async {
      final token = TokenBatalClaude();
      Timer(const Duration(milliseconds: 1500), token.batal);
      final h = await _buat().jalankan(_minta('gantung', token: token));
      expect(h.akhir, AkhirJalanClaude.dibatalkan);
      expect(h.dibatalkan, isTrue);
      expect(h.kodeKeluar, isNull);
    });

    test('token yang sudah batal tidak memulai proses', () async {
      final token = TokenBatalClaude()..batal();
      final h = await _buat().jalankan(_minta('sukses', token: token));
      expect(h.akhir, AkhirJalanClaude.dibatalkan);
      expect(h.stdout, isEmpty);
    });

    test('hentikanSemua membunuh proses yang berjalan (tutup app)', () async {
      final penjalan = _buat();
      final jalan = penjalan.jalankan(_minta('gantung'));
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      await penjalan.hentikanSemua();
      final h = await jalan;
      expect(h.akhir, AkhirJalanClaude.dibatalkan);
    });

    test('hentikanSemua sebelum proses dimulai (saat mencari claude) '
        'membatalkan jalan dan tidak memulai proses (G12)', () async {
      var mulaiDicari = false;
      final penjalan = _buat(
        cari: () async {
          mulaiDicari = true;
          await Future<void>.delayed(const Duration(seconds: 1));
          return _exe;
        },
      );
      final jam = Stopwatch()..start();
      final jalan = penjalan.jalankan(
        _minta('gantung', batas: const Duration(seconds: 25)),
      );
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(mulaiDicari, isTrue);
      await penjalan.hentikanSemua();
      final h = await jalan;
      jam.stop();
      expect(h.akhir, AkhirJalanClaude.dibatalkan);
      expect(h.stdout, isEmpty); // proses tidak pernah dimulai
      expect(jam.elapsed, lessThan(const Duration(seconds: 10)));
    });

    test('hentikanSemua di antara percobaan 1 dan ulang: tidak ada percobaan '
        'kedua (G12)', () async {
      final penjalan = _buat();
      final jalan = penjalan.jalankan(
        _minta(
          'sukses',
          ulang: (_) {
            // Dipanggil sesudah percobaan 1; batalkan sebelum percobaan 2.
            unawaited(penjalan.hentikanSemua());
            return true;
          },
        ),
      );
      final h = await jalan;
      expect(h.akhir, AkhirJalanClaude.dibatalkan);
      expect(h.percobaan, 2);
      expect(h.stdout, isEmpty);
    });

    test('hanya satu proses sekaligus (G4)', () async {
      final penjalan = _buat();
      final pertama = penjalan.jalankan(_minta('gantung'));
      await Future<void>.delayed(const Duration(milliseconds: 800));
      final kedua = await penjalan.jalankan(_minta('sukses'));
      expect(kedua.akhir, AkhirJalanClaude.gagalMulai);
      await penjalan.hentikanSemua();
      await pertama;
    });

    test('claude tidak ditemukan: akhir tidakAda', () async {
      final h = await _buat(cari: () async => null).jalankan(_minta('sukses'));
      expect(h.akhir, AkhirJalanClaude.tidakAda);
      expect(h.galat, isNotNull);
    });

    test('path claude yang rusak: gagalMulai tanpa melempar', () async {
      final h = await _buat(
        cari: () async => '${_tmp.path}${Platform.pathSeparator}tidak-ada.exe',
      ).jalankan(_minta('sukses'));
      expect(h.akhir, AkhirJalanClaude.gagalMulai);
    });

    test('waktu habis membunuh seluruh pohon proses (taskkill /T)', () async {
      final h = await _buat().jalankan(
        _minta('gantung_anak:t1', batas: const Duration(seconds: 3)),
      );
      expect(h.akhir, AkhirJalanClaude.waktuHabis);
      final berkasPid = File(
        '${File(_exe).parent.path}${Platform.pathSeparator}anak_t1.pid',
      );
      expect(berkasPid.existsSync(), isTrue);
      final pid = int.parse(berkasPid.readAsStringSync());
      await Future<void>.delayed(const Duration(milliseconds: 500));
      expect(_prosesHidup(pid), isFalse, reason: 'proses cucu masih hidup');
    }, skip: Platform.isWindows ? false : 'taskkill hanya di Windows');
  });
}
