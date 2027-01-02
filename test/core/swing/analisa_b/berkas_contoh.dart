// Pembantu tes: membaca contoh prompt dan hasil uji dari
// docs/2026-12-15/analisa-b/contoh/ (dipakai tes B2). Bukan tes.
import 'dart:convert';
import 'dart:io';

import 'package:zystock/core/swing/analisa_b/indikator_analisa_b.dart';

const String folderContoh = 'docs/2026-12-15/analisa-b/contoh';

/// Angka format Indonesia ke double: "5.800" -> 5800, "−21,45" -> -21.45.
double angkaId(String teks) => double.parse(
  teks.trim().replaceAll('.', '').replaceAll(',', '.').replaceAll('−', '-'),
);

String teksPrompt(String kode) =>
    File('$folderContoh/prompt_$kode.txt')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');

/// Bar dari tabel "Harga harian 120 bar terakhir"; volume dikembalikan ke
/// LEMBAR (lot * 100) seperti `price_history.volume`.
List<BarHargaB> barDariPrompt(String kode) {
  final baris = teksPrompt(kode).split('\n');
  final mulai = baris.indexOf('## Harga harian 120 bar terakhir');
  final hasil = <BarHargaB>[];
  for (final l in baris.skip(mulai + 2)) {
    if (l.trim().isEmpty) break;
    final p = l.split('|').map((e) => e.trim()).toList();
    final t = p[0].split('-').map(int.parse).toList();
    hasil.add(
      BarHargaB(
        tanggal: DateTime.utc(t[0], t[1], t[2]),
        buka: angkaId(p[1]),
        tinggi: angkaId(p[2]),
        rendah: angkaId(p[3]),
        tutup: angkaId(p[4]),
        volumeLembar: angkaId(p[5]) * 100,
      ),
    );
  }
  return hasil;
}

/// Angka dari baris "- Tutup 5.800. MA20 5.880,00 (5 bar sebelumnya 5.757,50). ..."
({double tutup, double ma20, double ma20Lalu}) acuanDariPrompt(String kode) {
  final m = RegExp(
    r'- Tutup ([\d.]+)\. MA20 ([\d.,]+) \(5 bar sebelumnya ([\d.,]+)\)',
  ).firstMatch(teksPrompt(kode))!;
  return (
    tutup: angkaId(m.group(1)!),
    ma20: angkaId(m.group(2)!),
    ma20Lalu: angkaId(m.group(3)!),
  );
}

/// Berkas hasil uji (kunci structured_output).
Map<String, dynamic> hasilUji(String nama) =>
    jsonDecode(File('$folderContoh/hasil-uji/$nama.json').readAsStringSync())
        as Map<String, dynamic>;

/// Nama keenam berkas hasil uji.
const List<({String kode, String berkas})> daftarHasilUji = [
  (kode: 'BBCA', berkas: 'BBCA_opus_uji4'),
  (kode: 'BBCA', berkas: 'BBCA_sonnet_uji4'),
  (kode: 'CBRE', berkas: 'CBRE_opus_uji4'),
  (kode: 'CBRE', berkas: 'CBRE_sonnet_uji4'),
  (kode: 'COCO', berkas: 'COCO_opus_uji4'),
  (kode: 'COCO', berkas: 'COCO_sonnet_uji4'),
];
