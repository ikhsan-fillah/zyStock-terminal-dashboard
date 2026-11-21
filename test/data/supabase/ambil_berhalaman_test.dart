import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/data/supabase/ambil_berhalaman.dart';

/// Supabase tiruan: [total] baris bernomor 0..total-1, dengan batas baris per
/// permintaan [batasServer] seperti `max_rows` di API (range yang lebih besar
/// dipotong diam-diam). Mencatat rentang yang diminta.
class _ServerTiruan {
  _ServerTiruan(this.total, {this.batasServer = 1000});

  final int total;
  final int batasServer;
  final permintaan = <(int, int)>[];

  Future<List<int>> ambil(int dari, int sampai) async {
    permintaan.add((dari, sampai));
    final akhir = [sampai + 1, dari + batasServer, total].reduce(
        (a, b) => a < b ? a : b);
    if (dari >= total) return [];
    return [for (var i = dari; i < akhir; i++) i];
  }
}

void main() {
  test('2.425 baris (seperti ^JKSE) dengan batas server 1.000: lengkap dan urut',
      () async {
    final server = _ServerTiruan(2425);
    final hasil = await ambilBerhalaman(server.ambil);
    expect(hasil.length, 2425);
    expect(hasil, List<int>.generate(2425, (i) => i));
    // Tiga halaman berisi + satu halaman kosong penutup.
    expect(server.permintaan,
        [(0, 999), (1000, 1999), (2000, 2999), (2425, 3424)]);
  });

  test('tabel kosong: daftar kosong, satu permintaan', () async {
    final server = _ServerTiruan(0);
    expect(await ambilBerhalaman(server.ambil), isEmpty);
    expect(server.permintaan.length, 1);
  });

  test('kurang dari satu halaman', () async {
    final server = _ServerTiruan(37);
    expect((await ambilBerhalaman(server.ambil)).length, 37);
  });

  test('tepat kelipatan ukuran halaman tidak kehilangan atau menggandakan baris',
      () async {
    final server = _ServerTiruan(2000);
    final hasil = await ambilBerhalaman(server.ambil);
    expect(hasil, List<int>.generate(2000, (i) => i));
  });

  test('batas server (500) lebih kecil dari ukuran halaman (1.000): tidak ada '
      'data hilang', () async {
    final server = _ServerTiruan(1700, batasServer: 500);
    final hasil = await ambilBerhalaman(server.ambil);
    expect(hasil, List<int>.generate(1700, (i) => i));
  });

  test('ukuran halaman kustom', () async {
    final server = _ServerTiruan(25);
    final hasil = await ambilBerhalaman(server.ambil, ukuranHalaman: 10);
    expect(hasil.length, 25);
    expect(server.permintaan.first, (0, 9));
  });

  test('galat dari sumber diteruskan, bukan ditelan', () async {
    await expectLater(
      ambilBerhalaman<int>((dari, sampai) async => throw StateError('putus')),
      throwsStateError,
    );
  });

  test('server yang mengabaikan range (selalu baris sama) berhenti di batas',
      () async {
    await expectLater(
      ambilBerhalaman<int>((dari, sampai) async => [1, 2, 3], batasHalaman: 5),
      throwsStateError,
    );
  });

  test('ukuran halaman tidak valid', () async {
    await expectLater(
      ambilBerhalaman<int>((d, s) async => [], ukuranHalaman: 0),
      throwsArgumentError,
    );
  });

  group('maksBaris', () {
    test('membatasi hasil dan tidak meminta halaman tambahan', () async {
      final server = _ServerTiruan(2425);
      final hasil = await ambilBerhalaman(server.ambil, maksBaris: 1300);
      expect(hasil, List<int>.generate(1300, (i) => i));
      expect(server.permintaan, [(0, 999), (1000, 1299)]);
    });

    test('maksBaris kelipatan halaman: berhenti tanpa permintaan kosong',
        () async {
      final server = _ServerTiruan(5000);
      final hasil = await ambilBerhalaman(server.ambil, maksBaris: 2000);
      expect(hasil.length, 2000);
      expect(server.permintaan, [(0, 999), (1000, 1999)]);
    });

    test('maksBaris lebih besar dari isi tabel: semua baris, berhenti di '
        'halaman kosong', () async {
      final server = _ServerTiruan(1210);
      final hasil = await ambilBerhalaman(server.ambil, maksBaris: 1300);
      expect(hasil.length, 1210);
    });

    test('batas server (500) dengan maksBaris: hasil tetap tepat', () async {
      final server = _ServerTiruan(2000, batasServer: 500);
      final hasil = await ambilBerhalaman(server.ambil, maksBaris: 1300);
      expect(hasil, List<int>.generate(1300, (i) => i));
    });

    test('maksBaris kurang dari 1 ditolak', () async {
      await expectLater(
        ambilBerhalaman<int>((d, s) async => [], maksBaris: 0),
        throwsArgumentError,
      );
    });
  });
}
