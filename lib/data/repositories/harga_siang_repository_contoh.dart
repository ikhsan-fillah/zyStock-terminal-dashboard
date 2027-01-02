import 'dart:convert';

import '../models/harga_siang.dart';
import 'harga_siang_repository.dart';

/// Contoh dari `assets/contoh/harga_siang*.json` (harga 29 Des 2026). Tanpa
/// [muat] tidak ada data; `main` memasangnya di mode sample, sehingga tes mode
/// sample tidak bergantung pada tanggal jalannya.
class HargaSiangRepositoryContoh implements HargaSiangRepository {
  const HargaSiangRepositoryContoh([this.muat]);

  final Future<String> Function(String aset)? muat;

  Future<List<Map<String, dynamic>>> _baris(String nama) async {
    final m = muat;
    if (m == null) return const [];
    final isi = await m('assets/contoh/$nama.json');
    return [for (final b in jsonDecode(isi) as List) b as Map<String, dynamic>];
  }

  @override
  Future<List<PutaranSiang>?> putaranSejak(DateTime awal) async => [
    for (final b in await _baris('harga_siang_putaran'))
      if (!PutaranSiang.fromJson(b).dikirim.isBefore(awal))
        PutaranSiang.fromJson(b),
  ];

  @override
  Future<PutaranSiang?> putaranTerakhir() async {
    final baris = await _baris('harga_siang_putaran');
    return baris.isEmpty ? null : PutaranSiang.fromJson(baris.last);
  }

  @override
  Future<List<HargaSiang>> harga() async => [
    for (final b in await _baris('harga_siang')) HargaSiang.fromJson(b),
  ];

  @override
  Future<List<PotretSiang>> potret(
    String kode, {
    required DateTime sesudah,
  }) async => [
    for (final b in await _baris('harga_siang_potret'))
      if (b['kode'] == kode &&
          PotretSiang.fromJson(b).waktuHarga.isAfter(sesudah))
        PotretSiang.fromJson(b),
  ];

  /// Tanpa peringkat contoh: Saham terkuat tampil "menunggu peringkat".
  @override
  Future<Map<DateTime, double>> peringkat(String kode) async => const {};
}
