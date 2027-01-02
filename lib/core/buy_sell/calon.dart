/// Aturan tampilan tab BUY SELL (CM4, CM7, CM10, CM27, CM33). Murni Dart,
/// tanpa jam komputer. Angka server tidak dihitung ulang (CM2).
library;

import '../../data/models/catatan_maju.dart';
import '../../data/models/harga_siang.dart';
import '../status/freshness_status.dart';
import 'indikator_buy_sell.dart' show kunciHari;
import 'tabel_peluang.dart' show SisiTitik;

/// CM7 (U). Batas nilai transaksi per hari, rupiah.
const double nilaiMinimalCalon = 5e9;

/// CM24, CM25 (U). Catatan selesai paling sedikit sebelum persen ditulis.
const int selesaiMinimalRingkas = 30;

/// CM29 (U).
const int selesaiUntukModel = 300;

/// CM4. [hariBursa] = `ref_date` penutupan; null = belum diketahui.
FreshnessStatus statusCalon(MalamCatatan? malam, DateTime? hariBursa) {
  if (malam == null) return FreshnessStatus.kosong;
  if (hariBursa != null && kunciHari(malam.tanggal) < kunciHari(hariBursa)) {
    return FreshnessStatus.basi;
  }
  return malam.belumMasuk.isNotEmpty || malam.gagal.isNotEmpty
      ? FreshnessStatus.sebagian
      : FreshnessStatus.segar;
}

/// CM4. Pesan `sebagian`. [daftar] = kode di saringan aktif; null = semua.
List<String> pesanSebagian(MalamCatatan malam, Set<String>? daftar) {
  int banyak(List<String> kode) =>
      daftar == null ? kode.length : kode.where(daftar.contains).length;
  final belum = banyak(malam.belumMasuk);
  final gagal = banyak(malam.gagal);
  return [
    if (belum > 0)
      'Harga $belum saham belum masuk malam ini. Calon mereka belum dihitung, '
          'jadi tidak ada di daftar ini.',
    if (gagal > 0) '$gagal saham gagal dihitung malam ini.',
  ];
}

/// CM7. [pilihan] dan [broker] dari watchlist sekarang.
bool dalamLingkup(
  LingkupDaftar lingkup, {
  required bool pilihan,
  required bool broker,
  required double? nilai,
}) {
  final cukup = nilai != null && nilai >= nilaiMinimalCalon;
  return switch (lingkup) {
    LingkupDaftar.watchlist => pilihan,
    LingkupDaftar.broker => broker && cukup,
    LingkupDaftar.semua => cukup,
  };
}

/// CM33, SG4. Harga siang yang boleh dipakai untuk satu saham, atau null.
HargaSiang? hargaDipakai(
  HargaSiang? harga, {
  required DateTime? refDate,
  required DateTime hariIni,
  required FreshnessStatus status,
}) =>
    harga == null ||
        refDate == null ||
        harga.janggal ||
        status == FreshnessStatus.kosong ||
        status == FreshnessStatus.dimatikan ||
        kunciHari(harga.tanggal) != kunciHari(hariIni) ||
        kunciHari(refDate) >= kunciHari(hariIni)
    ? null
    : harga;

bool _tembus(SisiTitik sisi, double titik, double rendah, double tinggi) =>
    sisi == SisiTitik.buy ? rendah < titik : tinggi > titik;

String _jam(DateTime t) {
  final w = t.toUtc().add(const Duration(hours: 7));
  return '${w.hour.toString().padLeft(2, '0')}.'
      '${w.minute.toString().padLeft(2, '0')}';
}

/// HS11. Gugur bila titiknya sudah ditembus hari ini. [jam] dari potret
/// pertama yang menembus, null bila potretnya belum ada.
({bool gugur, String? jam}) keadaanTitik(
  SisiTitik sisi,
  double titik,
  HargaSiang harga,
  List<PotretSiang> potret,
) {
  if (!_tembus(sisi, titik, harga.rendah, harga.tinggi)) {
    return (gugur: false, jam: null);
  }
  for (final p in potret) {
    if (_tembus(sisi, titik, p.rendah, p.tinggi)) {
      return (gugur: true, jam: _jam(p.waktuHarga));
    }
  }
  return (gugur: true, jam: null);
}

/// Satu baris "Sementara hari ini" (CM34).
class BarisSementara {
  const BarisSementara({
    required this.titik,
    required this.harga,
    required this.gugur,
    this.jamGugur,
    this.jarak,
  });

  final TitikSiang titik;
  final HargaSiang harga;
  final bool gugur;
  final String? jamGugur;

  /// HS13h. Jarak dalam gerak wajar; null tanpa ATR.
  final double? jarak;
}

/// Jarak ke titik dalam persen (CM8).
double jarakPersen(double harga, double titik) => (harga / titik - 1) * 100;

/// CM32, CM33. Null = daftar tanda sementara belum tersedia (tabel belum ada
/// atau tanggalnya bukan penutupan terakhir). [potret] hanya perlu untuk saham
/// yang gugur.
List<BarisSementara>? barisSementara({
  required List<TitikSiang>? titik,
  required DateTime? refDate,
  required Map<String, HargaSiang> harga,
  required Map<String, List<PotretSiang>> potret,
  required DateTime hariIni,
  required FreshnessStatus status,
}) {
  if (titik == null || refDate == null) return null;
  final pakai = [
    for (final t in titik)
      if (kunciHari(t.tanggal) == kunciHari(refDate)) t,
  ];
  if (pakai.isEmpty) return null;
  final hasil = <BarisSementara>[];
  for (final t in pakai) {
    final h = hargaDipakai(
      harga[t.kode],
      refDate: refDate,
      hariIni: hariIni,
      status: status,
    );
    if (h == null) continue;
    final hari = potret[t.kode] ?? const <PotretSiang>[];
    // HS11 (U). Sudah ditembus sejak harga pertama: tidak pernah tampil.
    if (hari.isNotEmpty &&
        _tembus(t.sisi, t.hargaTitik, hari.first.rendah, hari.first.tinggi)) {
      continue;
    }
    final k = keadaanTitik(t.sisi, t.hargaTitik, h, hari);
    final atr = t.atr;
    hasil.add(
      BarisSementara(
        titik: t,
        harga: h,
        gugur: k.gugur,
        jamGugur: k.jam,
        jarak: atr == null || atr == 0
            ? null
            : (h.harga - t.hargaTitik) /
                  atr *
                  (t.sisi == SisiTitik.buy ? 1 : -1),
      ),
    );
  }
  // CM34. Yang masih ada dulu, jarak terbesar di atas; lalu yang gugur.
  hasil.sort((a, b) {
    if (a.gugur != b.gugur) return a.gugur ? 1 : -1;
    final x = b.jarak ?? double.negativeInfinity;
    final y = a.jarak ?? double.negativeInfinity;
    final c = x.compareTo(y);
    return c != 0 ? c : a.titik.kode.compareTo(b.titik.kode);
  });
  return hasil;
}

/// CM10.
enum UrutanCalon { potensi, baru, kode }

int bandingCalon(CalonHarian a, CalonHarian b, UrutanCalon urutan) {
  int nilai() => (b.nilai ?? -1).compareTo(a.nilai ?? -1);
  var c = switch (urutan) {
    // Persen null selalu paling bawah.
    UrutanCalon.potensi => (b.persen ?? -1).compareTo(a.persen ?? -1),
    UrutanCalon.baru => a.umur.compareTo(b.umur),
    UrutanCalon.kode => 0,
  };
  if (c == 0 && urutan != UrutanCalon.kode) c = nilai();
  if (c == 0) c = a.kode.compareTo(b.kode);
  return c == 0 ? a.sisi.index.compareTo(b.sisi.index) : c;
}

// CM27. Teks catatan.

String teksStatusTitik(StatusTitik? s, SisiTitik sisi, JenisCatatan jenis) {
  if (jenis == JenisCatatan.terkuat) return '-';
  return switch (s) {
    StatusTitik.pasti => sisi == SisiTitik.buy ? 'Jadi dasar' : 'Jadi puncak',
    StatusTitik.gugur => 'Gugur',
    StatusTitik.calon => 'Masih calon',
    StatusTitik.berhenti || null => '-',
  };
}

String teksHasil(HasilCatatan? h, SisiTitik sisi, JenisCatatan jenis) {
  final buy = sisi == SisiTitik.buy;
  return switch (h) {
    HasilCatatan.target => buy ? 'Naik 10% dulu' : 'Turun 10% dulu',
    HasilCatatan.batas when jenis == JenisCatatan.terkuat =>
      buy ? 'Jebol batas dulu' : 'Tembus batas dulu',
    HasilCatatan.batas => buy ? 'Jebol dasar dulu' : 'Tembus puncak dulu',
    HasilCatatan.tidak => 'Tidak keduanya',
    null => '-',
  };
}

String teksSebab(String? sebab) => switch (sebab) {
  'volume' => 'Volume bangun',
  'tembus' => 'Menembus',
  'lanjut' => 'Lanjut',
  _ => '-',
};
