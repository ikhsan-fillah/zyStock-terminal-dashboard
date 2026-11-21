import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/format/format_tanggal.dart';

void main() {
  final selasa = DateTime.utc(2026, 11, 17);

  test('formatTanggal', () {
    expect(formatTanggal(selasa), '17 Nov 2026');
    expect(formatTanggal(DateTime.utc(2026, 1, 5)), '5 Jan 2026');
  });

  test('singkatan 12 bulan', () {
    const diharapkan = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', //
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    for (var b = 1; b <= 12; b++) {
      expect(namaBulanSingkat(b), diharapkan[b - 1]);
      expect(formatTanggal(DateTime.utc(2026, b, 10)),
          '10 ${diharapkan[b - 1]} 2026');
    }
  });

  test('singkatan 7 hari, Senin sampai Minggu (16 sampai 22 Nov 2026)', () {
    const diharapkan = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    for (var i = 0; i < 7; i++) {
      expect(namaHariSingkat(DateTime.utc(2026, 11, 16 + i)), diharapkan[i]);
    }
  });

  test('formatTanggalHari dan formatPenutupan', () {
    expect(formatTanggalHari(selasa), 'Sel 17 Nov 2026');
    expect(formatPenutupan(selasa), 'Penutupan Sel 17 Nov 2026');
  });

  test('null menjadi "-" di semua pemformat tanggal', () {
    expect(formatTanggal(null), '-');
    expect(formatTanggalHari(null), '-');
    expect(formatPenutupan(null), '-');
    expect(formatWib(null), '-');
  });

  group('formatWib', () {
    test('mengonversi instan ke UTC+7', () {
      expect(formatWib(DateTime.parse('2026-11-17T13:00:00Z')), '20:00 WIB');
    });

    test('instan sama dengan offset berbeda memberi hasil sama', () {
      expect(formatWib(DateTime.parse('2026-11-17T20:00:00+07:00')),
          '20:00 WIB');
    });

    test('melewati tengah malam dan menambah nol di depan', () {
      expect(formatWib(DateTime.utc(2026, 11, 17, 17, 5)), '00:05 WIB');
    });
  });

  group('tanggalDariIso', () {
    test('tanggal ISO dan awalan timestamp', () {
      expect(tanggalDariIso('2026-11-17'), DateTime.utc(2026, 11, 17));
      expect(tanggalDariIso('2026-11-17T13:00:00Z'), DateTime.utc(2026, 11, 17));
    });

    test('kosong atau tidak valid menjadi null', () {
      expect(tanggalDariIso(null), isNull);
      expect(tanggalDariIso(''), isNull);
      expect(tanggalDariIso('abc'), isNull);
      expect(tanggalDariIso('2026-02-31'), isNull);
      expect(tanggalDariIso('2026-13-01'), isNull);
    });

    test('hari dalam pekan benar (tidak bergeser oleh zona)', () {
      expect(namaHariSingkat(tanggalDariIso('2026-11-17')!), 'Sel');
    });
  });
}
