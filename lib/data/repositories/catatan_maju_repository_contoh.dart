import 'dart:convert';

import '../../core/buy_sell/tabel_peluang.dart' show SisiTitik;
import '../models/catatan_maju.dart';
import 'catatan_maju_repository.dart';

/// Contoh dari `assets/contoh/` (hitungan mundur paket, BUKAN hasil sungguhan;
/// app menandainya DATA CONTOH). Tanpa [muat] semua kosong.
class CatatanMajuRepositoryContoh implements CatatanMajuRepository {
  const CatatanMajuRepositoryContoh([this.muat]);

  final Future<String> Function(String aset)? muat;

  Future<List<Map<String, dynamic>>> _baris(String nama) async {
    final m = muat;
    if (m == null) return const [];
    final isi = await m('assets/contoh/$nama.json');
    return [for (final b in jsonDecode(isi) as List) b as Map<String, dynamic>];
  }

  @override
  Future<List<CalonHarian>> calon() async => [
    for (final b in await _baris(CalonHarian.tabel)) CalonHarian.fromJson(b),
  ];

  @override
  Future<List<TitikSiang>?> titik() async => [
    for (final b in await _baris(TitikSiang.tabel)) TitikSiang.fromJson(b),
  ];

  @override
  Future<MalamCatatan?> malam() async {
    final semua = [
      for (final b in await _baris(MalamCatatan.tabel))
        MalamCatatan.fromJson(b),
    ]..sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return semua.isEmpty ? null : semua.first;
  }

  /// Baris mentah menurut saringan, terbaru dulu (meniru kueri server).
  Future<List<Map<String, dynamic>>> _saring(SaringanCatatan s) async {
    bool cocok(Map<String, dynamic> b) =>
        (s.lingkup != LingkupDaftar.watchlist || b['di_watchlist'] == true) &&
        (s.lingkup != LingkupDaftar.broker || b['di_broker'] == true) &&
        (s.jenis == null ||
            (b['jenis'] == 'terkuat') == (s.jenis == JenisCatatan.terkuat)) &&
        (s.sisi == null || (b['sisi'] == 'BUY') == (s.sisi == SisiTitik.buy)) &&
        switch (s.status) {
          StatusSaring.semua => true,
          StatusSaring.selesai => b['status'] == 'selesai',
          StatusSaring.berjalan =>
            b['status'] == 'menunggu' || b['status'] == 'berjalan',
        };
    return [
      for (final b in await _baris(CatatanMaju.tabel))
        if (cocok(b)) b,
    ]..sort((a, b) {
      final t = '${b['tanggal_lahir']}'.compareTo('${a['tanggal_lahir']}');
      return t != 0 ? t : (b['id'] as int).compareTo(a['id'] as int);
    });
  }

  @override
  Future<List<CatatanMaju>> catatan(SaringanCatatan s, {int dari = 0}) async =>
      [
        for (final b
            in (await _saring(s)).skip(dari).take(barisPerHalamanCatatan))
          CatatanMaju.fromJson(b),
      ];

  @override
  Future<HitungCatatan> hitung(SaringanCatatan s) async {
    final baris = await _saring(s);
    return (
      total: baris.length,
      selesai: baris.where((b) => b['status'] == 'selesai').length,
      dihentikan: baris.where((b) => b['status'] == 'dihentikan').length,
    );
  }

  @override
  Future<List<CatatanMaju>> terkuat() async => [
    for (final b in (await _saring((
      lingkup: LingkupDaftar.semua,
      jenis: JenisCatatan.terkuat,
      sisi: null,
      status: StatusSaring.semua,
    ))).take(20))
      CatatanMaju.fromJson(b),
  ];

  @override
  Future<List<RingkasCatatan>> ringkas() async => [
    for (final b in await _baris(RingkasCatatan.tabel))
      RingkasCatatan.fromJson(b),
  ];

  @override
  Future<List<KetepatanCatatan>> ketepatan() async => [
    for (final b in await _baris(KetepatanCatatan.tabel))
      KetepatanCatatan.fromJson(b),
  ];
}
