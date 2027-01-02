import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/models/swing_analisa.dart';
import 'package:zystock/data/repositories/auth_repository_contoh.dart';
import 'package:zystock/data/repositories/swing_repository_live.dart';
import 'package:zystock/data/seluler/codec_cache.dart';
import 'package:zystock/features/swing/data_swing.dart';

/// B5 butir 5 (USULAN laporan-b0 pertanyaan 4): `rule_version` ikut model,
/// select, kunci dedupe, dan cache HP (yang lama tanpa field itu).
void main() {
  final tanggal = DateTime.utc(2026, 12, 14);

  test('select eksplisit memuat rule_version dan tidak memakai *', () {
    final kolom = SwingRepositoryLive.kolomSwingAnalisa.split(', ');
    expect(kolom, contains('rule_version'));
    expect(kolom, isNot(contains('*')));
  });

  test('dariSwingAnalisa membaca rule_version; hilang atau null jadi null', () {
    final b = SwingRepositoryLive.dariSwingAnalisa({
      'ticker': 'BBCA',
      'tanggal': '2026-12-14',
      'rule_version': 'swing-claude-cli-v1',
    });
    expect(b.ruleVersion, 'swing-claude-cli-v1');
    final tanpa = SwingRepositoryLive.dariSwingAnalisa({
      'ticker': 'BBCA',
      'tanggal': '2026-12-14',
    });
    expect(tanpa.ruleVersion, isNull);
    final nol = SwingRepositoryLive.dariSwingAnalisa({
      'ticker': 'BBCA',
      'tanggal': '2026-12-14',
      'rule_version': null,
    });
    expect(nol.ruleVersion, isNull);
  });

  test('kunci memuat rule_version (null = teks kosong)', () {
    final a = SwingAnalisa(ticker: 'BBCA', tanggal: tanggal);
    final b = SwingAnalisa(
      ticker: 'BBCA',
      tanggal: tanggal,
      ruleVersion: 'swing-claude-cli-v1',
    );
    expect(a.kunci, 'BBCA|2026-12-14|');
    expect(b.kunci, 'BBCA|2026-12-14|swing-claude-cli-v1');
    expect(a.kunci, isNot(b.kunci));
  });

  test('urutkanSwing menampilkan baris B berdampingan dengan baris lain', () {
    final lain = SwingAnalisa(
      ticker: 'BBCA',
      tanggal: tanggal,
      id: 'lain',
      ruleVersion: 'swing-claude-v1',
    );
    final b = SwingAnalisa(
      ticker: 'BBCA',
      tanggal: tanggal,
      id: 'b',
      ruleVersion: 'swing-claude-cli-v1',
    );
    final tanpaVersi = SwingAnalisa(ticker: 'BBCA', tanggal: tanggal, id: 'x');
    expect(urutkanSwing([b, lain, tanpaVersi]).map((e) => e.id), [
      'b',
      'lain',
      'x',
    ]);
    // Baris yang sama persis (kunci sama) tetap satu.
    expect(urutkanSwing([b, b]).length, 1);
  });

  test(
    'urutkanSwing: pengganti di depan yang digantikan, apa pun urutannya',
    () {
      SwingAnalisa baris(String id, String versi, [String? ganti]) =>
          SwingAnalisa(
            ticker: 'BBCA',
            tanggal: tanggal,
            id: id,
            ruleVersion: versi,
            menggantikanId: ganti,
          );
      final v1 = baris('v1', 'swing-claude-cli-v1');
      final v2 = baris('v2', 'swing-claude-cli-v2', 'v1');
      expect(urutkanSwing([v1, v2]).map((e) => e.id), ['v2', 'v1']);
      expect(urutkanSwing([v2, v1]).map((e) => e.id), ['v2', 'v1']);

      // Penggantian tidak mengalahkan tanggal yang lebih baru.
      final besok = SwingAnalisa(
        ticker: 'BBCA',
        tanggal: tanggal.add(const Duration(days: 1)),
        id: 'besok',
      );
      final ganti = baris('v3', 'swing-claude-cli-v2', 'besok');
      expect(urutkanSwing([ganti, besok]).first.id, 'besok');
    },
  );

  group('cache HP', () {
    test('bolak-balik mempertahankan rule_version', () {
      final a = SwingAnalisa(
        ticker: 'BBCA',
        tanggal: tanggal,
        id: 's1',
        ruleVersion: 'swing-claude-cli-v1',
      );
      final json = swingKeJson(a);
      expect(json['rule_version'], 'swing-claude-cli-v1');
      expect(swingDariJson(json).ruleVersion, 'swing-claude-cli-v1');
    });

    test('cache lama tanpa kunci rule_version tetap terbaca', () {
      final json = Map<String, dynamic>.of(
        swingKeJson(SwingAnalisa(ticker: 'BBCA', tanggal: tanggal, id: 's1')),
      )..remove('rule_version');
      final a = swingDariJson(json);
      expect(a.ruleVersion, isNull);
      expect(a.ticker, 'BBCA');
    });
  });

  test('AuthRepositoryContoh.segarkanSesi mengembalikan sesi contoh', () async {
    final sesi = await const AuthRepositoryContoh().segarkanSesi();
    expect(sesi?.userId, 'pengguna-contoh');
  });
}
