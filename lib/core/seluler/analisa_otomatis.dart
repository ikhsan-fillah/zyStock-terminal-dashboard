/// Aturan dan teks analisa otomatis (artboard 24 sampai 28). Murni Dart.
library;

import '../../data/models/permintaan_analisa.dart';
import '../../data/models/permintaan_laptop.dart';
import '../../data/models/swing_analisa.dart';
import '../berita/hari_bursa.dart';
import '../format/format_angka.dart';
import '../swing/analisa_b/konstanta_analisa_b.dart';
import 'detail_saham.dart';
import 'teks_ringkasan.dart';

/// Perkiraan lama proses, dari uji nyata 13 Des 2026.
const String perkiraanAnalisa = '30 detik sampai 2 menit';

/// Bentuk pendek untuk tombol "Di server" (AL1).
const String perkiraanAnalisaPendek = '30 dtk–2 mnt';

/// Lama proses, mis. "28 detik" atau "2 mnt 15 dtk"; "-" bila tidak ada.
String teksLama(int? milidetik) {
  if (milidetik == null) return teksKosong;
  final detik = (milidetik / 1000).round();
  if (detik < 60) return '${formatInt(detik)} detik';
  return '${formatInt(detik ~/ 60)} mnt ${formatInt(detik % 60)} dtk';
}

/// Label status singkat.
String labelStatusPermintaan(PermintaanAnalisa p) => switch (p.status) {
  StatusPermintaan.antre => 'Antre',
  StatusPermintaan.berjalan => switch (p.tahap) {
    TahapPermintaan.analisa => 'Menganalisa',
    TahapPermintaan.periksa => 'Memeriksa',
    TahapPermintaan.simpan => 'Menyimpan',
    TahapPermintaan.ambilData || null => 'Mengambil data',
  },
  StatusPermintaan.selesai => 'Selesai',
  StatusPermintaan.gagal => 'Gagal',
  StatusPermintaan.ditolak => 'Ditolak',
  StatusPermintaan.batal => 'Dibatalkan',
};

/// Langkah yang sedang dikerjakan, 0 (antre) sampai 3 (memeriksa dan menyimpan);
/// 4 = selesai.
int langkahPermintaan(PermintaanAnalisa p) => switch (p.status) {
  StatusPermintaan.antre => 0,
  StatusPermintaan.selesai => 4,
  _ => switch (p.tahap) {
    TahapPermintaan.analisa => 2,
    TahapPermintaan.periksa || TahapPermintaan.simpan => 3,
    TahapPermintaan.ambilData || null => 1,
  },
};

/// AL5: langkah permintaan analisa di laptop, dengan hitungan yang sama.
int langkahLaptop(PermintaanLaptop p) => switch (p.status) {
  StatusLaptop.antre => 0,
  StatusLaptop.selesai => 4,
  _ => switch (p.tahap) {
    TahapLaptop.analisa => 2,
    TahapLaptop.periksa || TahapLaptop.simpan => 3,
    TahapLaptop.ambilData || null => 1,
  },
};

/// AL6: langkah permintaan naik tinggi. `menunggu_pilihan` dipakai juga
/// selama Claude menganalisa, jadi tahapnya yang membedakan.
int langkahNaik(PermintaanLaptop p) => switch (p.status) {
  StatusLaptop.antre => 0,
  StatusLaptop.berjalan => 1,
  StatusLaptop.menungguPilihan => switch (p.tahap) {
    TahapLaptop.analisa => 3,
    TahapLaptop.periksa || TahapLaptop.simpan => 4,
    TahapLaptop.ambilData || null => 2,
  },
  _ => 4,
};

/// AL5: apakah analisa terakhir [kode] (versi aturannya [versi]) ditandai
/// "Baru" karena permintaan ke laptop selesai kurang dari sehari lalu.
/// Antrean laptop tidak mencatat id analisa, jadi yang dipakai versi
/// aturannya (USULAN). [daftar] terbaru dulu.
bool baruDariLaptop(
  List<PermintaanLaptop> daftar,
  String kode,
  String? versi,
  DateTime sekarang,
) {
  if (!ruleVersionCliAnalisaB.contains(versi)) return false;
  for (final p in daftar) {
    if (p.jenis == JenisLaptop.b && p.ticker == kode) {
      return p.status == StatusLaptop.selesai &&
          sekarang.difference(p.dibuat) < const Duration(days: 1);
    }
  }
  return false;
}

/// Penjelasan permintaan yang gagal atau ditolak.
typedef KeteranganGagal = ({
  String tag,
  String judul,
  String isi,
  String ringkas,
  bool bisaUlang,
});

String _kalimat(String? s) {
  final t = s?.trim() ?? '';
  if (t.isEmpty) return teksKosong;
  final k = '${t[0].toUpperCase()}${t.substring(1)}';
  return k.endsWith('.') ? k : '$k.';
}

/// Menerjemahkan alasan dari server menjadi judul dan penjelasan.
KeteranganGagal keteranganGagal(PermintaanAnalisa p) {
  final alasan = p.alasan ?? '';
  if (p.status == StatusPermintaan.ditolak) {
    final hargaBelumAda =
        alasan.startsWith('tidak ada bar pada hari bursa terakhir') ||
        alasan == 'harga saham ini belum ada' ||
        alasan == 'bar terakhir tidak lengkap';
    final sudahAda = alasan.startsWith('sudah ada analisa');
    return (
      tag: 'Ditolak',
      judul: hargaBelumAda
          ? 'Data harga belum ada untuk penutupan terakhir'
          : sudahAda
          ? 'Sudah ada analisa untuk penutupan ini'
          : 'Permintaan ditolak',
      isi: '${_kalimat(p.alasan)} Kuota hari ini tidak berkurang.',
      ringkas: hargaBelumAda
          ? 'harga basi'
          : sudahAda
          ? 'sudah ada'
          : 'ditolak server',
      bisaUlang: false,
    );
  }
  final kuota = p.tanpaKuota
      ? 'Kuota hari ini tidak berkurang.'
      : 'Satu kuota hari ini terpakai.';
  if (alasan.startsWith('tidak lolos pemeriksaan')) {
    return (
      tag: 'Tidak lolos',
      judul: 'Hasil tidak lolos pemeriksaan',
      isi:
          '${_kalimat(p.alasan)} Hasil dibuang, tidak masuk Analisa swing. '
          'Biaya API tetap terpakai. $kuota',
      ringkas: 'tidak lolos',
      bisaUlang: true,
    );
  }
  if (alasan == 'terputus di batas waktu' ||
      alasan.startsWith('jawaban terpotong')) {
    return (
      tag: 'Terputus',
      judul: 'Proses terhenti sebelum selesai',
      isi: '${_kalimat(p.alasan)} Tidak ada yang disimpan. $kuota',
      ringkas: 'terputus',
      bisaUlang: true,
    );
  }
  final takTerpanggil = alasan.startsWith('tidak terpanggil');
  return (
    tag: 'Gagal',
    judul: takTerpanggil
        ? 'Server analisa tidak terpanggil'
        : 'Analisa tidak selesai',
    isi: '${_kalimat(p.alasan)} Tidak ada yang disimpan. $kuota',
    ringkas: takTerpanggil ? 'tidak terpanggil' : 'gagal',
    bisaUlang: true,
  );
}

/// Tarif penyedia, Rupiah per 1 juta token.
typedef TarifAnalisa = ({int masuk, int keluar});

/// Biaya satu permintaan; null bila tarif atau jumlah token tidak ada.
double? biayaRp(PermintaanAnalisa p, TarifAnalisa? tarif) {
  final masuk = p.tokenInput, keluar = p.tokenOutput;
  if (tarif == null || masuk == null || keluar == null) return null;
  return (masuk * tarif.masuk + keluar * tarif.keluar) / 1e6;
}

/// Rata-rata biaya analisa yang selesai; null bila belum bisa dihitung.
double? perkiraanBiayaRp(List<PermintaanAnalisa> daftar, TarifAnalisa? tarif) {
  final biaya = [
    for (final p in daftar)
      if (p.status == StatusPermintaan.selesai) ?biayaRp(p, tarif),
  ];
  if (biaya.isEmpty) return null;
  return biaya.reduce((a, b) => a + b) / biaya.length;
}

bool _bulanIni(PermintaanAnalisa p, DateTime sekarang) {
  final a = tanggalWib(p.dibuat), b = tanggalWib(sekarang);
  return a.year == b.year && a.month == b.month;
}

/// Banyak analisa yang selesai pada bulan berjalan (WIB).
int analisaBulanIni(List<PermintaanAnalisa> daftar, DateTime sekarang) => daftar
    .where(
      (p) => p.status == StatusPermintaan.selesai && _bulanIni(p, sekarang),
    )
    .length;

/// Biaya bulan berjalan, termasuk yang gagal sesudah memanggil model. Null
/// bila tarif belum diisi.
double? biayaBulanRp(
  List<PermintaanAnalisa> daftar,
  DateTime sekarang,
  TarifAnalisa? tarif,
) {
  if (tarif == null) return null;
  return [
    for (final p in daftar)
      if (_bulanIni(p, sekarang)) biayaRp(p, tarif) ?? 0,
  ].fold<double>(0, (a, b) => a + b);
}

/// "± Rp4.500" (dibulatkan ke ratusan), atau "-".
String teksBiaya(double? rupiah) {
  if (rupiah == null) return teksKosong;
  if (rupiah == 0) return 'Rp0';
  final bulat = rupiah < 100 ? 100 : (rupiah / 100).round() * 100;
  return '± Rp${formatInt(bulat)}';
}

/// Letak zona entry terhadap harga terakhir; null bila tidak bisa dibandingkan.
String? posisiZona(double? bawah, double? atas, double? tutup) {
  if (bawah == null || atas == null || tutup == null) return null;
  if (atas < tutup) return 'di bawah harga terakhir';
  if (bawah > tutup) return 'di atas harga terakhir';
  return 'harga terakhir di dalam zona';
}

/// Judul dan isi notifikasi permintaan yang sudah berakhir.
({String judul, String isi}) teksNotifikasiAnalisa(
  PermintaanAnalisa p, {
  SwingAnalisa? analisa,
  double? tutup,
}) {
  if (p.status != StatusPermintaan.selesai) {
    final k = keteranganGagal(p);
    return (
      judul: 'Analisa ${p.ticker}: ${k.tag.toLowerCase()}',
      isi: '${k.judul}. Ketuk untuk buka.',
    );
  }
  final judul = 'Analisa ${p.ticker} siap';
  if (analisa == null) {
    return (judul: judul, isi: 'Hasil tersimpan. Ketuk untuk buka.');
  }
  final posisi = posisiZona(analisa.zonaBawah, analisa.zonaAtas, tutup);
  final zona =
      'Zona entry ${teksHarga(analisa.zonaBawah)}–'
      '${teksHarga(analisa.zonaAtas)}${posisi == null ? '' : ', $posisi'}';
  final keyakinan = analisa.keyakinan == null
      ? teksKosong
      : '${analisa.keyakinan}/5';
  return (
    judul: judul,
    isi:
        '${namaArahHp(analisa.arah)}, keyakinan $keyakinan. $zona. '
        'Ketuk untuk buka.',
  );
}
