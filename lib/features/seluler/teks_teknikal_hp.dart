/// Teks dan urutan khusus tampilan HP untuk Teknikal saham. Judul kondisi,
/// label angka, dan kalimat keadaan tetap dari lapisan teks bersama
/// (`teknikal_saham/teks`). Tanpa kata beli atau jual, tanpa "bagus" atau
/// "buruk".
library;

import '../../core/format/format_angka.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../teknikal_saham/domain/model_hasil.dart';
import '../teknikal_saham/teks/teks_teknikal.dart';

/// Baris kondisi aktif di kartu ringkas.
const int maksBarisRingkas = 3;

/// Catatan di bawah kartu ringkas (artboard 3).
const String catatanRingkasHp =
    'Ringkasan yang sama dengan Teknikal saham. Hanya tanda yang memang ada '
    'yang ditampilkan.';

/// Kalimat pembuka halaman.
const String kalimatPembukaTeknikalHp =
    'Kondisi dihitung dari harga harian dengan aturan tetap.';

/// Penjelasan di bawah ubin hitungan.
const String penjelasanHitunganHp =
    '$kalimatTanpaBobot Kategori tanpa tanda yang cocok dihitung "Tidak ada", '
    'bukan netral.';

/// Arah kategori sebagai penanda HP (ikon dan kata).
ArahHarga arahHp(ArahKondisi a) => switch (a) {
  ArahKondisi.naik => ArahHarga.naik,
  ArahKondisi.turun => ArahHarga.turun,
  ArahKondisi.netral => ArahHarga.netral,
};

/// Kategori yang cocok: naik dulu, lalu turun, lalu netral (urutan artboard 13);
/// di dalam arah yang sama mengikuti urutan kategori. USULAN.
List<Cocok> aktifUrutArah(HasilTeknikalSaham h) => [
  for (final a in const [
    ArahKondisi.naik,
    ArahKondisi.turun,
    ArahKondisi.netral,
  ])
    ...h.aktif.where((c) => c.arahKategori == a),
];

/// "Uptrend, keyakinan tinggi" atau "%K di atas %D, %K antara 20 dan 80".
String teksKondisiAktif(Cocok c) => [
  for (final k in c.kondisi)
    [
      judulKondisi(k.jenis),
      ?teksKeyakinan(k.keyakinan)?.toLowerCase(),
    ].join(', '),
].join('; ');

/// "Keyakinan tinggi · 4/4"; null untuk kondisi yang bukan pola.
String? lencanaKeyakinan(KondisiTerdeteksi k) {
  final teks = teksKeyakinan(k.keyakinan);
  if (teks == null) return null;
  if (k.syarat.isEmpty) return teks;
  final penuh = k.syarat.where((s) => s.terpenuhi).length;
  return '$teks · ${formatInt(penuh)}/${formatInt(k.syarat.length)}';
}

/// Ringkasan satu kartu untuk pembaca layar.
String semantikKartu(HasilKategori h) {
  final judul = judulKategori(h.kategori);
  return switch (h) {
    Cocok(:final arahKategori) =>
      '$judul, arah ${arahHp(arahKategori).kata}, ${teksKondisiAktif(h)}',
    _ => '$judul, ${kalimatTanpaKondisi(h)}',
  };
}
