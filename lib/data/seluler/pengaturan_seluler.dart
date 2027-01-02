/// Pengaturan kecil app HP di `shared_preferences`. Hanya pengaturan: tidak ada
/// rahasia dan tidak ada data pasar. Tab terakhir sengaja tidak disimpan.
library;

import '../../core/seluler/ambang_mendekati.dart';
import '../../core/seluler/jadwal_ringkasan.dart';
import '../../core/pemindai/saham_bergerak.dart';
import '../../core/seluler/ketepatan_notifikasi.dart';
import '../../core/seluler/notifikasi_bursa.dart';

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/format/format_tanggal.dart';
import '../../core/seluler/riwayat_cari.dart';
import '../../core/seluler/ringkasan_malam.dart';
import '../../core/seluler/susunan_ihsg.dart';
import '../../core/swing/istilah_swing.dart';
import '../../core/swing/jurnal/saring_jurnal.dart';
import '../models/catatan_maju.dart' show LingkupDaftar;

/// Daftar kunci yang diizinkan (PUTUSAN 7 Des 2026). Kunci lain ditolak paket dengan
/// [ArgumentError].
abstract final class KunciPengaturan {
  /// Kode saham terakhir di Detail.
  static const String sahamTerakhir = 'seluler.saham_terakhir';

  /// Saringan dan urutan riwayat jurnal (A10).
  static const String saringanJurnal = 'seluler.saringan_jurnal';

  /// Lima saham terakhir dibuka lewat Cari, dengan waktunya (UX1c, 11 Des 2026).
  static const String riwayatCari = 'seluler.riwayat_cari';

  /// Urutan dan pilihan tampil kartu tab IHSG (UX5, 11 Des 2026).
  static const String susunanIhsg = 'seluler.susunan_ihsg';

  /// Saklar per jenis notifikasi (A3).
  static const String notifRingkasanMalam = 'seluler.notif.ringkasan_malam';

  /// Saklar status level swing (A3).
  static const String notifStatusSwing = 'seluler.notif.status_swing';

  /// Saklar mendekati level (A3).
  static const String notifMendekatiLevel = 'seluler.notif.mendekati_level';

  /// Saklar BIG dan RITEL berubah (A3).
  static const String notifBigRitel = 'seluler.notif.big_ritel';

  /// Saklar perhatian baru (A3).
  static const String notifPerhatian = 'seluler.notif.perhatian_baru';

  /// Saklar kesegaran data (A3).
  static const String notifKesegaran = 'seluler.notif.kesegaran';

  /// Saklar ML, bawaan mati (A3).
  static const String notifMl = 'seluler.notif.ml';

  /// Saklar berita, bawaan mati (A3).
  static const String notifBerita = 'seluler.notif.berita';

  /// Saklar fundamental, bawaan mati (A3).
  static const String notifFundamental = 'seluler.notif.fundamental';

  /// Daftar kode saham yang dibisukan (A3).
  static const String notifDibisukan = 'seluler.notif.dibisukan';

  /// Jam ringkasan malam (A3).
  static const String notifJamRingkasan = 'seluler.notif.jam_ringkasan';

  /// Ambang "mendekati level" dalam persen (JR7).
  static const String notifAmbangMendekati = 'seluler.notif.ambang_mendekati';

  /// Penanda dedup notifikasi (A3).
  static const String notifTerakhirDiberitahu =
      'seluler.notif.terakhir_diberitahu';

  /// Apakah izin notifikasi sudah pernah ditanyakan (A3).
  static const String izinNotifDitanya = 'seluler.izin_notif_ditanya';

  /// Saklar analisa baru tersimpan, bawaan mati (A3).
  static const String notifAnalisaBaru = 'seluler.notif.analisa_baru';

  /// Notifikasi "Masuk ulang" sudah dikirim untuk sesi ini (A3, R14).
  static const String notifSesiBerakhir = 'seluler.notif.sesi_berakhir';

  /// Waktu pemeriksaan latar terakhir (A3, R15).
  static const String notifPemeriksaanTerakhir =
      'seluler.notif.pemeriksaan_terakhir';

  /// Tanggal ringkasan yang terakhir dibuka (titik di ikon lonceng).
  static const String ringkasanDibaca = 'seluler.notif.ringkasan_dibaca';

  /// Id permintaan analisa yang hasilnya harus diberitahukan.
  static const String analisaDitunggu = 'seluler.analisa.ditunggu';

  /// Saklar "Beri tahu saat selesai", bawaan menyala.
  static const String analisaBeriTahu = 'seluler.analisa.beri_tahu';

  /// Sakelar "Gerak penuh", bawaan menyala (GD8).
  static const String gerakPenuh = 'seluler.gerak_penuh';

  /// Sakelar "Getar", bawaan menyala (GD8).
  static const String getar = 'seluler.getar';

  /// Id jawaban chat terakhir yang sudah dibuka (CP22).
  static const String chatDibaca = 'seluler.chatDibaca';

  /// Daftar saham yang dipilih: Broker, Watchlist, atau Semua (MD1).
  static const String daftarSaham = 'seluler.daftar_saham';

  /// LS9. Batas Saham bergerak.
  static const String batasGerak = 'seluler.batas_gerak';

  /// IN1. Pilihan tanda BUY SELL.
  static const String tandaBuySell = 'seluler.tanda_bs';

  /// ST9. Label Saham terkuat yang dinyalakan.
  static const String labelBuySell = 'seluler.label_bs';

  /// MC2. Indikator chart yang menyala.
  static const String indikatorChart = 'seluler.indikator_chart';

  /// MX2. Saklar utama notifikasi jam bursa, bawaan mati.
  static const String notifJamBursa = 'seluler.notif.jam_bursa';

  /// MX3. Batas gerak notifikasi.
  static const String notifBursaBatas = 'seluler.notif.bursa_batas';

  /// MX4. Yang dikabarkan.
  static const String notifBursaGerak = 'seluler.notif.bursa_gerak';
  static const String notifBursaTanda = 'seluler.notif.bursa_tanda';
  static const String notifBursaGugur = 'seluler.notif.bursa_gugur';

  /// MN12. Daftar yang sudah dikabarkan hari itu.
  static const String notifBursaDaftar = 'seluler.notif.bursa_daftar';

  /// MX5. Catatan ketepatan waktu.
  static const String notifBursaTepat = 'seluler.notif.bursa_tepat';

  /// Seluruh kunci yang diizinkan.
  static const Set<String> semua = {
    notifJamBursa,
    notifBursaBatas,
    notifBursaGerak,
    notifBursaTanda,
    notifBursaGugur,
    notifBursaDaftar,
    notifBursaTepat,
    sahamTerakhir,
    saringanJurnal,
    riwayatCari,
    susunanIhsg,
    notifRingkasanMalam,
    notifStatusSwing,
    notifMendekatiLevel,
    notifBigRitel,
    notifPerhatian,
    notifKesegaran,
    notifMl,
    notifBerita,
    notifFundamental,
    notifDibisukan,
    notifJamRingkasan,
    notifAmbangMendekati,
    notifTerakhirDiberitahu,
    izinNotifDitanya,
    notifAnalisaBaru,
    notifSesiBerakhir,
    notifPemeriksaanTerakhir,
    ringkasanDibaca,
    analisaDitunggu,
    analisaBeriTahu,
    gerakPenuh,
    getar,
    chatDibaca,
    daftarSaham,
    batasGerak,
    tandaBuySell,
    labelBuySell,
    indikatorChart,
  };
}

/// Saklar isi ringkasan yang bisa diubah pengguna, dengan nilai bawaannya.
/// "Akan kedaluwarsa" ikut saklar status level.
enum SaklarRingkasan {
  /// Status level swing.
  statusLevel(KunciPengaturan.notifStatusSwing, true),

  /// Mendekati level.
  mendekati(KunciPengaturan.notifMendekatiLevel, true),

  /// BIG dan RITEL berubah.
  bigRitel(KunciPengaturan.notifBigRitel, true),

  /// Perhatian baru.
  perhatian(KunciPengaturan.notifPerhatian, true),

  /// Kesegaran data.
  kesegaran(KunciPengaturan.notifKesegaran, true),

  /// Analisa baru tersimpan.
  analisaBaru(KunciPengaturan.notifAnalisaBaru, false);

  const SaklarRingkasan(this.kunci, this.bawaan);

  /// Kunci preferences.
  final String kunci;

  /// Nilai sebelum diubah.
  final bool bawaan;

  /// Bagian ringkasan yang diatur saklar ini.
  Set<BagianRingkasan> get bagian => switch (this) {
    statusLevel => {BagianRingkasan.status, BagianRingkasan.kedaluwarsaBesok},
    mendekati => {BagianRingkasan.mendekati},
    bigRitel => {BagianRingkasan.bigRitel},
    perhatian => {BagianRingkasan.perhatian},
    kesegaran => {BagianRingkasan.kesegaran},
    analisaBaru => {BagianRingkasan.analisaBaru},
  };
}

final RegExp _kodeSaham = RegExp(r'^[A-Z]{4}$');

/// Saringan dan urutan riwayat jurnal yang diingat. Kotak kode tidak ada di
/// HP, jadi tidak disimpan.
typedef SaringanJurnalSimpan = ({SaringJurnal saring, UrutJurnal urut});

/// Saringan jurnal bawaan: semua, tanggal terbaru dulu.
const SaringanJurnalSimpan saringanJurnalBawaan = (
  saring: SaringJurnal(),
  urut: UrutJurnal(),
);

/// Nilai enum bernama [nama], atau null bila tidak dikenal.
T? _enumBernama<T extends Enum>(List<T> daftar, Object? nama) {
  for (final e in daftar) {
    if (e.name == nama) return e;
  }
  return null;
}

/// Akses bertipe ke pengaturan.
class PengaturanSeluler {
  /// Membungkus [simpan] yang sudah dibatasi ke [KunciPengaturan.semua].
  const PengaturanSeluler(this.simpan);

  /// Membuka penyimpanan dengan daftar kunci yang diizinkan.
  static Future<PengaturanSeluler> buka() async => PengaturanSeluler(
    await SharedPreferencesWithCache.create(
      cacheOptions: const SharedPreferencesWithCacheOptions(
        allowList: KunciPengaturan.semua,
      ),
    ),
  );

  /// Penyimpanan di baliknya.
  final SharedPreferencesWithCache simpan;

  /// MD1. Nilai yang tidak dikenal kembali ke Broker.
  LingkupDaftar get pilihanDaftar =>
      _enumBernama(
        LingkupDaftar.values,
        simpan.get(KunciPengaturan.daftarSaham),
      ) ??
      LingkupDaftar.broker;

  /// Menyimpan daftar yang dipilih.
  Future<void> simpanPilihanDaftar(LingkupDaftar d) =>
      simpan.setString(KunciPengaturan.daftarSaham, d.name);

  /// LS9. Batas gerak tersimpan; bukan angka memakai bawaan.
  int? get batasGerak {
    final n = simpan.get(KunciPengaturan.batasGerak);
    return n is int ? n : null;
  }

  /// Menyimpan batas gerak.
  Future<void> simpanBatasGerak(int b) =>
      simpan.setInt(KunciPengaturan.batasGerak, b);

  /// Nama pilihan tanda tersimpan, atau null.
  String? get tandaBuySell {
    final t = simpan.get(KunciPengaturan.tandaBuySell);
    return t is String ? t : null;
  }

  /// Menyimpan pilihan tanda.
  Future<void> simpanTandaBuySell(String nama) =>
      simpan.setString(KunciPengaturan.tandaBuySell, nama);

  /// Nama label yang dinyalakan; simpanan rusak = kosong.
  List<String> get labelBuySell {
    final t = simpan.get(KunciPengaturan.labelBuySell);
    return t is List ? [for (final x in t) if (x is String) x] : const [];
  }

  /// Menyimpan label yang dinyalakan.
  Future<void> simpanLabelBuySell(List<String> nama) =>
      simpan.setStringList(KunciPengaturan.labelBuySell, nama);

  /// MC2. Nama indikator yang menyala; null bila belum pernah disimpan.
  List<String>? get indikatorChart {
    final t = simpan.get(KunciPengaturan.indikatorChart);
    return t is List ? [for (final x in t) if (x is String) x] : null;
  }

  /// Menyimpan indikator yang menyala.
  Future<void> simpanIndikatorChart(List<String> nama) =>
      simpan.setStringList(KunciPengaturan.indikatorChart, nama);

  /// CP22: id jawaban chat terakhir yang sudah dibuka, atau null.
  String? get chatDibaca {
    final nilai = simpan.get(KunciPengaturan.chatDibaca);
    return nilai is String && nilai.isNotEmpty ? nilai : null;
  }

  /// Menyimpan id jawaban chat yang sudah dibuka.
  Future<void> aturChatDibaca(String id) =>
      simpan.setString(KunciPengaturan.chatDibaca, id);

  /// Kode saham terakhir di Detail, atau null. Isi yang bukan kode saham
  /// diabaikan.
  String? get sahamTerakhir {
    final nilai = simpan.get(KunciPengaturan.sahamTerakhir);
    return nilai is String && _kodeSaham.hasMatch(nilai) ? nilai : null;
  }

  /// Mengingat [kode]. Indeks dan teks yang bukan kode saham tidak disimpan.
  Future<void> simpanSahamTerakhir(String kode) async {
    if (!_kodeSaham.hasMatch(kode)) return;
    await simpan.setString(KunciPengaturan.sahamTerakhir, kode);
  }

  /// Saringan riwayat jurnal. Isi rusak atau nilai yang tidak dikenal kembali
  /// ke bawaan.
  SaringanJurnalSimpan get saringanJurnal {
    final teks = simpan.get(KunciPengaturan.saringanJurnal);
    if (teks is! String) return saringanJurnalBawaan;
    final Object? isi;
    try {
      isi = jsonDecode(teks);
    } on FormatException {
      return saringanJurnalBawaan;
    }
    if (isi is! Map) return saringanJurnalBawaan;
    final umur = isi['umur'];
    final naik = isi['naik'];
    return (
      saring: SaringJurnal(
        arah: _enumBernama(ArahSwing.values, isi['arah']),
        status:
            _enumBernama(SaringStatus.values, isi['status']) ??
            SaringStatus.semua,
        umurMaks: umur is int && pilihanUmurJurnal.contains(umur) ? umur : null,
      ),
      urut: UrutJurnal(
        kolom:
            _enumBernama(KolomUrutJurnal.values, isi['kolom']) ??
            KolomUrutJurnal.tanggal,
        naik: naik is bool && naik,
      ),
    );
  }

  /// Mengingat saringan riwayat jurnal.
  Future<void> simpanSaringanJurnal(SaringanJurnalSimpan s) => simpan.setString(
    KunciPengaturan.saringanJurnal,
    jsonEncode({
      'arah': s.saring.arah?.name,
      'status': s.saring.status.name,
      'umur': s.saring.umurMaks,
      'kolom': s.urut.kolom.name,
      'naik': s.urut.naik,
    }),
  );

  /// Riwayat Cari. Isi rusak dibaca sebagai kosong.
  RiwayatCari get riwayatCari {
    final teks = simpan.get(KunciPengaturan.riwayatCari);
    return RiwayatCari.dariJson(teks is String ? teks : null);
  }

  /// Susunan kartu tab IHSG; bawaan bila belum disimpan atau isinya rusak.
  SusunanIhsg get susunanIhsg {
    final teks = simpan.get(KunciPengaturan.susunanIhsg);
    return SusunanIhsg.dariJson(teks is String ? teks : null);
  }

  /// Menyimpan susunan kartu tab IHSG; susunan bawaan menghapus kuncinya.
  Future<void> simpanSusunanIhsg(SusunanIhsg susunan) => susunan.sudahBawaan
      ? simpan.remove(KunciPengaturan.susunanIhsg)
      : simpan.setString(KunciPengaturan.susunanIhsg, susunan.keJson());

  /// Menyimpan riwayat Cari; riwayat kosong menghapus kuncinya.
  Future<void> simpanRiwayatCari(RiwayatCari riwayat) => riwayat.kosong
      ? simpan.remove(KunciPengaturan.riwayatCari)
      : simpan.setString(KunciPengaturan.riwayatCari, riwayat.keJson());

  /// Membaca ulang dari penyimpanan: isolate latar menulis di belakang.
  Future<void> muatUlang() => simpan.reloadCache();

  bool _bool(String kunci, {bool bawaan = false}) {
    final v = simpan.get(kunci);
    return v is bool ? v : bawaan;
  }

  /// Saklar induk ringkasan malam (bawaan mati sampai izin ditanyakan).
  bool get ringkasanMalam => _bool(KunciPengaturan.notifRingkasanMalam);

  /// Menyimpan saklar induk.
  Future<void> aturRingkasanMalam(bool nilai) =>
      simpan.setBool(KunciPengaturan.notifRingkasanMalam, nilai);

  /// Jam ringkasan pilihan, menit sejak tengah malam WIB (JR1).
  int get jamRingkasan =>
      menitDariTeks(simpan.get(KunciPengaturan.notifJamRingkasan));

  /// Menyimpan jam ringkasan.
  Future<void> aturJamRingkasan(int menit) =>
      simpan.setString(KunciPengaturan.notifJamRingkasan, teksJam(menit));

  /// Ambang "mendekati level" (JR7).
  double get ambangMendekati =>
      ambangDari(simpan.get(KunciPengaturan.notifAmbangMendekati));

  /// Menyimpan ambang.
  Future<void> aturAmbangMendekati(double persen) =>
      simpan.setDouble(KunciPengaturan.notifAmbangMendekati, persen);

  /// Nilai saklar isi.
  bool saklar(SaklarRingkasan s) => _bool(s.kunci, bawaan: s.bawaan);

  /// Menyimpan saklar isi.
  Future<void> aturSaklar(SaklarRingkasan s, bool nilai) =>
      simpan.setBool(s.kunci, nilai);

  /// Bagian ringkasan yang menyala.
  Set<BagianRingkasan> get bagianAktif => {
    for (final s in SaklarRingkasan.values)
      if (saklar(s)) ...s.bagian,
  };

  /// Kode saham yang dibisukan, urut abjad.
  List<String> get dibisukan {
    final v = simpan.get(KunciPengaturan.notifDibisukan);
    if (v is! List) return const [];
    return [
      for (final k in v)
        if (k is String && _kodeSaham.hasMatch(k)) k,
    ]..sort();
  }

  /// Membisukan atau membunyikan [kode].
  Future<void> aturBisu(String kode, {required bool bisu}) async {
    if (!_kodeSaham.hasMatch(kode)) return;
    final baru = {...dibisukan};
    bisu ? baru.add(kode) : baru.remove(kode);
    await simpan.setStringList(
      KunciPengaturan.notifDibisukan,
      baru.toList()..sort(),
    );
  }

  /// Tanggal bursa ringkasan terakhir (dedup).
  DateTime? get ringkasanTerakhir {
    final v = simpan.get(KunciPengaturan.notifTerakhirDiberitahu);
    return v is String ? tanggalDariIso(v) : null;
  }

  /// Mencatat tanggal ringkasan terakhir.
  Future<void> catatRingkasan(DateTime tanggal) => simpan.setString(
    KunciPengaturan.notifTerakhirDiberitahu,
    tanggal.toIso8601String().substring(0, 10),
  );

  /// Waktu pemeriksaan latar terakhir (UTC).
  DateTime? get pemeriksaanTerakhir {
    final v = simpan.get(KunciPengaturan.notifPemeriksaanTerakhir);
    return v is String ? DateTime.tryParse(v)?.toUtc() : null;
  }

  /// Mencatat waktu pemeriksaan latar.
  Future<void> catatPemeriksaan(DateTime waktu) => simpan.setString(
    KunciPengaturan.notifPemeriksaanTerakhir,
    waktu.toUtc().toIso8601String(),
  );

  /// Notifikasi "Masuk ulang" sudah dikirim.
  bool get sesiBerakhirDiberitahu => _bool(KunciPengaturan.notifSesiBerakhir);

  /// Menandai atau menghapus tanda sesi berakhir.
  Future<void> aturSesiBerakhirDiberitahu(bool nilai) =>
      simpan.setBool(KunciPengaturan.notifSesiBerakhir, nilai);

  /// Tanggal ringkasan terakhir yang sudah dibuka.
  DateTime? get ringkasanDibaca {
    final v = simpan.get(KunciPengaturan.ringkasanDibaca);
    return v is String ? tanggalDariIso(v) : null;
  }

  /// Menandai ringkasan [tanggal] sudah dibuka.
  Future<void> catatDibaca(DateTime tanggal) => simpan.setString(
    KunciPengaturan.ringkasanDibaca,
    tanggal.toIso8601String().substring(0, 10),
  );

  /// Keluar akun: dedup, tanda baca, dan tanda sesi dilupakan. Saklar tetap.
  Future<void> lupakanRingkasan() async {
    await simpan.remove(KunciPengaturan.notifTerakhirDiberitahu);
    await simpan.remove(KunciPengaturan.ringkasanDibaca);
    await simpan.remove(KunciPengaturan.notifSesiBerakhir);
    await simpan.remove(KunciPengaturan.analisaDitunggu);
    await simpan.remove(KunciPengaturan.notifBursaDaftar);
    await simpan.remove(KunciPengaturan.notifBursaTepat);
  }

  /// MX2. Saklar utama jam bursa.
  bool get jamBursa => _bool(KunciPengaturan.notifJamBursa);

  Future<void> aturJamBursa(bool nilai) =>
      simpan.setBool(KunciPengaturan.notifJamBursa, nilai);

  /// MX3. Terpisah dari pilihan halaman Saham bergerak.
  int get batasBursa {
    final v = simpan.get(KunciPengaturan.notifBursaBatas);
    return v is int && pilihanBatasGerak.contains(v) ? v : batasGerakBawaan;
  }

  Future<void> aturBatasBursa(int batas) =>
      simpan.setInt(KunciPengaturan.notifBursaBatas, batas);

  bool get bursaGerak =>
      _bool(KunciPengaturan.notifBursaGerak, bawaan: true);

  Future<void> aturBursaGerak(bool nilai) =>
      simpan.setBool(KunciPengaturan.notifBursaGerak, nilai);

  bool get bursaTanda =>
      _bool(KunciPengaturan.notifBursaTanda, bawaan: true);

  Future<void> aturBursaTanda(bool nilai) =>
      simpan.setBool(KunciPengaturan.notifBursaTanda, nilai);

  bool get bursaGugur => _bool(KunciPengaturan.notifBursaGugur);

  Future<void> aturBursaGugur(bool nilai) =>
      simpan.setBool(KunciPengaturan.notifBursaGugur, nilai);

  /// MN12. Isi rusak dibaca kosong.
  DaftarBursa get daftarBursa {
    final v = simpan.get(KunciPengaturan.notifBursaDaftar);
    if (v is! String) return const DaftarBursa();
    try {
      return DaftarBursa.dariJson(jsonDecode(v));
    } on FormatException {
      return const DaftarBursa();
    }
  }

  Future<void> simpanDaftarBursa(DaftarBursa d) => simpan.setString(
    KunciPengaturan.notifBursaDaftar,
    jsonEncode(d.toJson()),
  );

  /// MX5.
  List<CatatanTepat> get tepatBursa {
    final v = simpan.get(KunciPengaturan.notifBursaTepat);
    if (v is! List) return const [];
    return [
      for (final t in v)
        if (t is String) ?catatanTepatDari(t),
    ];
  }

  Future<void> catatTepatBursa(CatatanTepat c) => simpan.setStringList(
    KunciPengaturan.notifBursaTepat,
    [
      for (final x in catatanTepatBaru([...tepatBursa, c], c.tampil))
        teksCatatanTepat(x),
    ],
  );

  /// Saklar "Beri tahu saat selesai".
  bool get analisaBeriTahu =>
      simpan.get(KunciPengaturan.analisaBeriTahu) != false;

  /// Mengingat saklar "Beri tahu saat selesai".
  Future<void> aturAnalisaBeriTahu(bool nilai) =>
      simpan.setBool(KunciPengaturan.analisaBeriTahu, nilai);

  /// Permintaan yang hasilnya masih ditunggu.
  Set<String> get analisaDitunggu {
    final v = simpan.get(KunciPengaturan.analisaDitunggu);
    return v is List ? v.whereType<String>().toSet() : <String>{};
  }

  /// Menambah permintaan yang ditunggu.
  Future<void> tungguAnalisa(String id) => simpan.setStringList(
    KunciPengaturan.analisaDitunggu,
    [...analisaDitunggu, id],
  );

  /// Membuang yang sudah diberitahukan. Dibaca ulang supaya id yang ditambah
  /// sementara itu tidak ikut hilang.
  Future<void> selesaiMenunggu(Set<String> id) => simpan.setStringList(
    KunciPengaturan.analisaDitunggu,
    [...analisaDitunggu.difference(id)],
  );

  /// Sakelar "Gerak penuh".
  bool get gerakPenuh => _bool(KunciPengaturan.gerakPenuh, bawaan: true);

  /// Menyimpan sakelar "Gerak penuh".
  Future<void> aturGerakPenuh(bool nilai) =>
      simpan.setBool(KunciPengaturan.gerakPenuh, nilai);

  /// Sakelar "Getar".
  bool get getar => _bool(KunciPengaturan.getar, bawaan: true);

  /// Menyimpan sakelar "Getar".
  Future<void> aturGetar(bool nilai) =>
      simpan.setBool(KunciPengaturan.getar, nilai);

  /// Izin notifikasi sudah pernah ditanyakan.
  bool get izinDitanya => _bool(KunciPengaturan.izinNotifDitanya);

  /// Menandai izin sudah ditanyakan.
  Future<void> catatIzinDitanya() =>
      simpan.setBool(KunciPengaturan.izinNotifDitanya, true);
}
