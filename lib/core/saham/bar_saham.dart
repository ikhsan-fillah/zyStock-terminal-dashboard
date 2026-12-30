/// Logika murni bar saham (desain desktop, DD30 sampai DD42). Tanpa Flutter.
///
/// Tidak ada rumus baru (DD32): semua angka datang dari `BarisPemindai` dan
/// analisa swing; di sini hanya dipilih saham dan disusun teks selnya.
library;

import '../../data/models/kondisi_jenuh_harian.dart';
import '../berita/hari_bursa.dart';
import '../broker/kategori_broker.dart';
import '../broker/perhatian.dart';
import '../idx/kode_saham.dart';
import '../pemindai/jenuh_bawah.dart';
import '../pemindai/sinyal.dart';
import '../status/sumber_status.dart' show tanggalSingkat;

/// DD41. Saham yang dipakai halaman saham: [terpilih]; bila itu indeks, saham
/// [terakhir] yang dibuka, lalu saham [pertama] di daftar (USULAN). Null bila
/// tidak ada satu pun; IHSG tidak pernah dikembalikan.
String? sahamHalaman({
  required String terpilih,
  String? terakhir,
  String? pertama,
}) {
  for (final k in [terpilih, terakhir, pertama]) {
    if (k != null && !isIndeks(k)) return k;
  }
  return null;
}

/// Nada tag sebuah sel. Tampilan memetakannya ke warna; arti selalu ada di teks.
enum NadaSel { naik, turun, peringatan, netral }

/// Isi satu sel bar saham.
class IsiSel {
  /// Membuat isi sel.
  const IsiSel({
    this.tag,
    this.nada = NadaSel.netral,
    this.keterangan,
    this.tagRingkas = const [],
    this.kondisi,
  });

  /// Teks tag; null = tidak ada data, ditulis "-" (aturan d).
  final String? tag;

  /// Nada warna tag.
  final NadaSel nada;

  /// Keterangan kecil di kanan tag (DD34).
  final String? keterangan;

  /// DD36. Tag yang lebih pendek, dari yang paling lengkap.
  final List<String> tagRingkas;

  /// Kondisi jenuh bawah (hanya sel Jenuh bawah): simbol dan warnanya dari
  /// satu sumber JB10.
  final KondisiJenuh? kondisi;
}

/// DD33. Sel Sinyal: `↗ NAIK +5/8`.
IsiSel selSinyal(SinyalSaham? s) {
  if (s == null || !s.terhitung) return const IsiSel();
  return IsiSel(
    tag: s.teks,
    nada: switch (s.label!) {
      LabelSinyal.naik => NadaSel.naik,
      LabelSinyal.turun => NadaSel.turun,
      LabelSinyal.netral => NadaSel.netral,
    },
  );
}

/// DD33, DD34. Sel Big player atau Ritel. [adaB] null = tanda B tidak
/// diketahui. [k] null = saham B yang datanya belum ada atau belum cukup
/// (`kategoriTampil`).
IsiSel selKelompok(KategoriKelompok? k, {required bool? adaB}) {
  if (adaB == null) return const IsiSel();
  if (!adaB) return const IsiSel(keterangan: 'bukan saham B');
  if (k == null || !k.adaIsi) return const IsiSel();
  final penuh = k.teks;
  // DD36: 3M dikurangi dulu, lalu 1M. Penyusun teksnya tetap milik app:
  // rentang kosong memang tidak ditulis.
  final ringkas = <String>[];
  for (final pendek in [
    KategoriKelompok(d7: k.d7, m1: k.m1, m3: ArahKategori.kosong),
    KategoriKelompok(
      d7: k.d7,
      m1: ArahKategori.kosong,
      m3: ArahKategori.kosong,
    ),
  ]) {
    final t = pendek.teks;
    if (pendek.adaIsi && t != penuh && !ringkas.contains(t)) ringkas.add(t);
  }
  return IsiSel(
    tag: penuh,
    nada: switch (k.konsisten) {
      ArahKategori.akumulasi => NadaSel.naik,
      ArahKategori.distribusi => NadaSel.turun,
      _ => NadaSel.netral,
    },
    keterangan: k.d7 != k.m1 ? 'belum konsisten' : null,
    tagRingkas: ringkas,
  );
}

/// DD33, DD34. Sel Jenuh bawah. [j] null = belum dihitung. [acuan] = tanggal
/// bursa terbaru; data yang tertinggal menulis tanggalnya, bukan "hari ini"
/// (USULAN, sama dengan tabel jenuh).
IsiSel selJenuh(KondisiJenuhHarian? j, {DateTime? acuan}) {
  if (j == null) return const IsiSel();
  final k = j.kondisi;
  if (k == null) return const IsiSel(keterangan: 'tidak dalam kondisi ini');
  final tanggal = j.tanggal;
  final basi =
      tanggal != null && acuan != null && selisihHariBursa(tanggal, acuan) > 0;
  return IsiSel(
    tag: k.kata,
    kondisi: k,
    keterangan: switch (j.umurBar) {
      null => null,
      0 when basi => tanggalSingkat(tanggal),
      0 => 'hari ini',
      final n => '$n hari lalu',
    },
  );
}

/// DD33, DD34. Sel Perhatian: alasan pertama dan "+n alasan". [alasan] null =
/// saham tidak ada di angka harian.
IsiSel selPerhatian(List<AlasanPerhatian>? alasan) {
  if (alasan == null) return const IsiSel();
  if (alasan.isEmpty) return const IsiSel(keterangan: 'tidak ada alasan');
  return IsiSel(
    tag: teksAlasanKalimat(alasan.first),
    nada: NadaSel.peringatan,
    keterangan: alasan.length > 1 ? '+${alasan.length - 1} alasan' : null,
  );
}

/// Alasan Perhatian ditulis seperti di kanvas bar saham dan Arti label:
/// `Big ▲`, `Stoch RSI >95` (USULAN; Pemindai tetap memakai huruf kapital).
/// Token yang tidak dikenal tampil apa adanya.
String teksAlasanKalimat(AlasanPerhatian a) => switch (a.jenis) {
  JenisAlasan.big => a.teks.replaceFirst('BIG', 'Big'),
  JenisAlasan.ritel => a.teks.replaceFirst('RITEL', 'Ritel'),
  JenisAlasan.stochRsi => a.teks.replaceFirst('STOCH', 'Stoch'),
  JenisAlasan.ubahHarian => a.teks.replaceFirst('UBAH', 'Ubah'),
  JenisAlasan.lain => a.teks,
};

/// DD31, DD36. Lebar tiap sel: [total] dibagi menurut [bobot]; sel yang
/// bagiannya di bawah [minimum] (tag terpendeknya tidak muat) mendapat
/// minimumnya dan sisanya dibagi lagi menurut bobot. Bila jumlah minimum pun
/// melebihi [total], dibagi menurut minimum.
List<double> bagiLebarSel(
  double total,
  List<double> bobot,
  List<double> minimum,
) {
  final jumlahMinimum = minimum.fold<double>(0, (a, b) => a + b);
  if (jumlahMinimum >= total) {
    return [for (final m in minimum) total * m / jumlahMinimum];
  }
  final tetap = <int>{};
  while (true) {
    var sisa = total;
    var jumlahBobot = 0.0;
    for (var i = 0; i < bobot.length; i++) {
      if (tetap.contains(i)) {
        sisa -= minimum[i];
      } else {
        jumlahBobot += bobot[i];
      }
    }
    final hasil = [
      for (var i = 0; i < bobot.length; i++)
        tetap.contains(i) ? minimum[i] : sisa * bobot[i] / jumlahBobot,
    ];
    final kurang = [
      for (var i = 0; i < bobot.length; i++)
        if (!tetap.contains(i) && hasil[i] < minimum[i]) i,
    ];
    if (kurang.isEmpty) return hasil;
    tetap.addAll(kurang);
  }
}

/// Lebar isi satu sel bar saham untuk [susunSel]. Semua sudah diukur.
class UkuranSel {
  /// Membuat ukuran sel.
  const UkuranSel({
    required this.nama,
    required this.tag,
    this.ringkas = const [],
    this.catatan = 0,
    this.wajib = false,
  });

  /// Lebar nama sel.
  final double nama;

  /// Lebar tag penuh (atau pengganti "-").
  final double tag;

  /// Lebar tag dengan rentang dipendekkan, dari panjang ke pendek.
  final List<double> ringkas;

  /// Lebar tambahan keterangan kecil beserta jaraknya; 0 bila tidak ada.
  final double catatan;

  /// Keterangan yang bagian dari isi sel (tanggal analisa, "+n alasan", DD33).
  final bool wajib;
}

/// Isi yang dipakai satu sel: [tag] 0 = penuh, 1 dan seterusnya = rentang
/// ringkas; [catatan] = keterangan kecil ditampilkan.
typedef PilihanSel = ({int tag, bool catatan});

/// DD36. Lebar dan isi tiap sel untuk lebar [total]. Urutan pengurangan berlaku
/// untuk seluruh bar: keterangan kecil dulu (kiri didahulukan bertahan, USULAN), lalu
/// rentang 3M, lalu 1M. Keterangan wajib dilepas paling akhir; tag tidak pernah.
({List<double> lebar, List<PilihanSel> pilihan}) susunSel(
  double total,
  List<double> bobot,
  List<UkuranSel> sel, {
  required double tepi,
}) {
  double minimum(UkuranSel s, int tag, bool catatan) {
    final k = tag == 0 || s.ringkas.isEmpty
        ? s.tag
        : s.ringkas[(tag - 1).clamp(0, s.ringkas.length - 1)];
    final isi = k + (catatan ? s.catatan : 0);
    return tepi + (isi > s.nama ? isi : s.nama);
  }

  double jumlah(List<double> a) => a.fold(0, (x, y) => x + y);

  final dalamnya = sel.fold<int>(
    0,
    (n, s) => s.ringkas.length > n ? s.ringkas.length : n,
  );
  // Tingkat 0 sampai [dalamnya]: rentang makin pendek; keterangan wajib ada.
  var tingkat = 0;
  var keterangan = true;
  List<double> dasar(int t, bool wajib) => [
    for (final s in sel) minimum(s, t, wajib && s.wajib),
  ];
  var minima = dasar(0, true);
  while (jumlah(minima) > total && tingkat < dalamnya) {
    minima = dasar(++tingkat, true);
  }
  if (jumlah(minima) > total) {
    keterangan = false;
    minima = dasar(tingkat, false);
  }
  final tampil = [for (final s in sel) keterangan && s.wajib];
  // Keterangan pilihan hanya bila tidak ada rentang yang dipendekkan.
  if (tingkat == 0 && keterangan) {
    for (var i = 0; i < sel.length; i++) {
      if (sel[i].wajib || sel[i].catatan == 0) continue;
      final coba = [...minima]..[i] = minimum(sel[i], 0, true);
      if (jumlah(coba) <= total) {
        minima = coba;
        tampil[i] = true;
      }
    }
  }
  final lebar = bagiLebarSel(total, bobot, minima);
  return (
    lebar: lebar,
    pilihan: [
      for (var i = 0; i < sel.length; i++)
        () {
          final s = sel[i];
          var k = 0;
          while (k < s.ringkas.length &&
              minimum(s, k, tampil[i]) > lebar[i] + 0.001) {
            k++;
          }
          return (tag: k, catatan: tampil[i]);
        }(),
    ],
  );
}
