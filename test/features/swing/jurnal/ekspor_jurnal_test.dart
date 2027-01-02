import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/swing/jurnal/ekspor_jurnal.dart';

import '../../../core/swing/jurnal/fixture_jurnal.dart';
import 'pasang_jurnal.dart';

void _clipboard(WidgetTester tester, void Function(String?) terima) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      if (call.method == 'Clipboard.setData') {
        terima((call.arguments as Map)['text'] as String?);
      }
      return null;
    },
  );
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
}

Future<void> _klikEkspor(WidgetTester tester) async {
  final tombol = find.text('Ekspor CSV');
  await tester.ensureVisible(tombol);
  await tester.pumpAndSettle();
  await tester.tap(tombol);
  await tester.pumpAndSettle();
}

void main() {
  test('penulis tidak menimpa berkas yang sudah ada', () async {
    final folder = await Directory.systemTemp.createTemp('zy_csv_');
    addTearDown(() => folder.delete(recursive: true));
    final a = await tulisCsvKeFolder(folder, 'j.csv', 'satu');
    final b = await tulisCsvKeFolder(folder, 'j.csv', 'dua');
    expect(a.endsWith('j.csv'), isTrue);
    expect(b.endsWith('j-2.csv'), isTrue);
    expect(await File(a).readAsString(), 'satu');
    expect(await File(b).readAsString(), 'dua');
  });

  test('folder tidak ada: galat, bukan diam-diam berhasil', () async {
    expect(
      tulisCsvKeFolder(Directory('folder_tidak_ada_zy'), 'j.csv', 'x'),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('berkas ditulis ke folder Unduhan menurut sistem', () async {
    // Unduhan bisa dipindah pengguna, mis. ke drive D.
    final folder = await Directory.systemTemp.createTemp('zy_unduhan_');
    addTearDown(() => folder.delete(recursive: true));
    final jalur = await tulisCsvKeUnduhan(
      'j.csv',
      'satu',
      cari: () async => folder,
    );
    expect(jalur, startsWith(folder.path));
    expect(await File(jalur).readAsString(), 'satu');
  });

  testWidgets('ekspor mengikuti saringan; data contoh diberi nama contoh', (
    tester,
  ) async {
    String? nama;
    String? isi;
    await pasangJurnal(
      tester,
      tambahan: [
        penulisCsvProvider.overrideWithValue((n, i) async {
          nama = n;
          isi = i;
          return 'C:/Unduhan/$n';
        }),
      ],
    );
    final kode = find.byType(TextField);
    await tester.ensureVisible(kode);
    await tester.enterText(kode, 'MMIX');
    await tester.pumpAndSettle();
    await _klikEkspor(tester);
    expect(nama, 'jurnal-swing-contoh-2026-12-04.csv');
    final baris = isi!.split('\r\n')..removeLast();
    expect(baris.length, 11);
    expect(baris.skip(1).every((b) => b.contains(',MMIX,')), isTrue);
    expect(
      find.textContaining(
        'Tersimpan: C:/Unduhan/jurnal-swing-contoh-2026-12-04.csv · 10 baris',
      ),
      findsOneWidget,
    );
  });

  testWidgets('gagal menulis: disalin ke clipboard dan diberi tahu', (
    tester,
  ) async {
    String? disalin;
    _clipboard(tester, (t) => disalin = t);
    await pasangJurnal(
      tester,
      tambahan: [
        penulisCsvProvider.overrideWithValue(
          (n, i) async =>
              throw const FileSystemException('Folder tidak ditemukan'),
        ),
      ],
    );
    await _klikEkspor(tester);
    expect(disalin, startsWith('tanggal_analisa,kode,'));
    expect(find.text('GAGAL DITULIS'), findsOneWidget);
    expect(
      find.textContaining('Folder tidak ditemukan'),
      findsOneWidget,
    );
    expect(find.textContaining('disalin ke clipboard'), findsOneWidget);
  });

  test('nama berkas data nyata', () async {
    String? nama;
    final hasil = await eksporJurnal(
      baris: fixtureJurnal(),
      hari: DateTime.utc(2026, 12, 4),
      contoh: false,
      tulis: (n, i) async {
        nama = n;
        return n;
      },
    );
    expect(nama, 'jurnal-swing-2026-12-04.csv');
    expect(hasil.galat, isFalse);
    expect(hasil.pesan, contains('32 baris'));
  });
}
