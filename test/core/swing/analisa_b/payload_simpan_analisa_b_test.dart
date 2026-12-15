import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/swing/analisa_b/konstanta_analisa_b.dart';
import 'package:zystock/core/swing/analisa_b/payload_simpan_analisa_b.dart';
import 'package:zystock/core/swing/istilah_swing.dart';

final _analisa = AnalisaBUntukSimpan(
  ticker: 'BBCA',
  tanggalAcuan: DateTime.utc(2026, 12, 4),
  bias: BiasSwing.menungguKonfirmasi,
  arah: ArahSwing.sideways,
  zonaBawah: 8700,
  zonaAtas: 8800,
  sl: 8400,
  tp1: 9200,
  tp2: 9600,
  keyakinan: 3,
  argumen: const [
    ArgumenSwing(SumberArgumen.teknikal, 'Harga di atas MA20.'),
    ArgumenSwing(SumberArgumen.ml, 'Skor di atas base rate.'),
  ],
  syaratBatal: 'Batal bila tutup di bawah 8500.',
  levelBatal: 8500,
);

void main() {
  group('payload insert analisa B (G15)', () {
    test('hanya 15 kolom berhak, urutan bebas', () {
      final p = payloadInsertAnalisaB(_analisa, menggantikanId: 'abc');
      expect(p.keys.toSet(), kolomInsertAnalisaB.toSet());
      expect(p.length, 15);
      expect(kolomInsertAnalisaB.length, 15);
      expect(kolomInsertAnalisaB.toSet().length, 15);
    });

    test('tidak memuat user_id, id, created_at, hasil', () {
      final p = payloadInsertAnalisaB(_analisa);
      for (final k in kolomTerlarangInsertAnalisaB) {
        expect(p.containsKey(k), isFalse, reason: k);
      }
      expect(
        kolomInsertAnalisaB.toSet().intersection(
          kolomTerlarangInsertAnalisaB.toSet(),
        ),
        isEmpty,
      );
    });

    test('daftar kolom sama dengan grant insert di dokumen skema', () {
      // Salinan dari grant insert (...) di
      // permintaan-skema-insert-swing-analisa-2026-12-15.md.
      const grant = {
        'ticker',
        'tanggal',
        'rule_version',
        'bias',
        'arah',
        'zona_bawah',
        'zona_atas',
        'sl',
        'tp1',
        'tp2',
        'keyakinan',
        'argumen',
        'syarat_batal',
        'level_batal',
        'menggantikan_id',
      };
      expect(kolomInsertAnalisaB.toSet(), grant);
    });

    test('rule_version dari konstanta; tanggal = tanggal acuan data', () {
      final p = payloadInsertAnalisaB(_analisa);
      expect(p['rule_version'], ruleVersionAnalisaB);
      expect(p['tanggal'], '2026-12-04');
    });

    test('tanggal tidak bergeser oleh jam atau zona', () {
      final a = AnalisaBUntukSimpan(
        ticker: 'BBCA',
        tanggalAcuan: DateTime.utc(2026, 1, 5, 23, 59),
        bias: BiasSwing.naik,
        arah: ArahSwing.naik,
        zonaBawah: 1,
        zonaAtas: 2,
        sl: 0.5,
        tp1: 3,
        tp2: 4,
        keyakinan: 1,
        argumen: const [],
        syaratBatal: '-',
      );
      expect(payloadInsertAnalisaB(a)['tanggal'], '2026-01-05');
    });

    test('menggantikan_id dan level_batal null dikirim sebagai null', () {
      final a = AnalisaBUntukSimpan(
        ticker: 'BBCA',
        tanggalAcuan: _analisa.tanggalAcuan,
        bias: BiasSwing.naik,
        arah: ArahSwing.naik,
        zonaBawah: 1,
        zonaAtas: 2,
        sl: 0.5,
        tp1: 3,
        tp2: 4,
        keyakinan: 5,
        argumen: const [],
        syaratBatal: 'x',
      );
      final p = payloadInsertAnalisaB(a);
      expect(p['menggantikan_id'], isNull);
      expect(p['level_batal'], isNull);
      expect(p.length, 15);
    });

    test('nilai enum dan argumen sesuai CHECK database', () {
      final p = payloadInsertAnalisaB(_analisa);
      expect(p['bias'], 'menunggu_konfirmasi');
      expect(p['arah'], 'sideways');
      expect(teksBiasDatabase(BiasSwing.naik), 'naik');
      expect(p['argumen'], [
        {'sumber': 'teknikal', 'teks': 'Harga di atas MA20.'},
        {'sumber': 'ml', 'teks': 'Skor di atas base rate.'},
      ]);
      expect(p['keyakinan'], 3);
      expect(p['zona_bawah'], 8700);
      expect(p['menggantikan_id'], isNull);
    });
  });
}
