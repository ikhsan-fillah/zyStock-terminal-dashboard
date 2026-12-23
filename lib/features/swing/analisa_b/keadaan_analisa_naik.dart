/// Keadaan (sealed) alur "analisa saham naik tinggi" (17 Des 2026).
///
/// Kandidat disaring app (Big akum. atau sinyal NAIK, 5 teratas) dan DITAMPILKAN
/// dulu. Pengguna memilih mana yang dianalisa Claude (revisi Ikhsan 18 Des
/// 2026: tidak semuanya langsung dianalisa). Yang dipilih dianalisa tanpa
/// disimpan, lalu pengguna memilih 0 sampai 5 hasil untuk disimpan. PUTUSAN
/// Ikhsan 17 Des 2026 untuk alur ini; urutan peringkat adalah USULAN (lihat
/// `kandidat_naik.dart`). Langkah memilih sebelum analisa tidak menambah izin
/// tulis: tulis ke database tetap hanya untuk hasil yang dipilih sesudahnya.
///
/// Alur yang sama dipakai "Keputusan Claude" (PUTUSAN Ikhsan 23 Des 2026):
/// daftarnya saham "perlu keputusan", bukan hasil saringan. Lihat [ModePutaran].
library;

import '../../../core/pemindai/kandidat_naik.dart';
import '../../../core/pemindai/pemindai.dart';
import 'hasil_tahan_b.dart';
import 'keadaan_analisa_b.dart';

/// Asal daftar saham satu putaran.
enum ModePutaran {
  /// Saringan Big akum. atau sinyal NAIK, 5 teratas.
  naik('Analisa naik tinggi'),

  /// Saham "perlu keputusan": Claude membuat analisa baru, dan yang disimpan
  /// menggantikan rencana lamanya (`menggantikan_id`).
  keputusan('Keputusan Claude');

  const ModePutaran(this.judul);

  /// Judul dialog dan tombol.
  final String judul;
}

/// Status satu saham dalam putaran.
enum StatusItemNaik {
  /// Antre, belum dianalisa.
  menunggu,

  /// Sedang dianalisa.
  berjalan,

  /// Lolos validasi, hasil ditahan dan bisa dipilih.
  lolos,

  /// Gagal (jaringan, Claude, atau hasil tidak lolos pemeriksaan).
  gagal,

  /// Ditolak tanpa analisa: sudah ada, atau kuota penuh.
  ditolak,

  /// Dibatalkan sebelum selesai.
  batal,
}

/// Satu saham dalam putaran beserta hasilnya.
final class ItemNaik {
  /// Membuat item.
  const ItemNaik({
    required this.baris,
    this.sebab,
    this.status = StatusItemNaik.menunggu,
    this.hasil,
    this.alasan,
    this.simpan,
  });

  /// Baris Pemindai asal (kode, sinyal, harga).
  final BarisPemindai baris;

  /// Kenapa saham ini perlu keputusan, mis. "Analisa 16 Des · SL tersentuh ·
  /// Menunggu konfirmasi". Null pada [ModePutaran.naik].
  final String? sebab;

  /// Status analisa.
  final StatusItemNaik status;

  /// Hasil yang ditahan; ada bila [status] lolos.
  final TahanLolos? hasil;

  /// Keadaan asli bila gagal atau ditolak ([AnalisaBGagal], [AnalisaBDitolak]).
  final KeadaanAnalisaB? alasan;

  /// Hasil penyimpanan bila item ini dipilih dan sudah diproses.
  final KeadaanAnalisaB? simpan;

  /// Kode saham.
  String get kode => baris.kode;

  /// Salinan dengan sebagian nilai diganti.
  ItemNaik salin({
    StatusItemNaik? status,
    TahanLolos? hasil,
    KeadaanAnalisaB? alasan,
    KeadaanAnalisaB? simpan,
  }) => ItemNaik(
    baris: baris,
    sebab: sebab,
    status: status ?? this.status,
    hasil: hasil ?? this.hasil,
    alasan: alasan ?? this.alasan,
    simpan: simpan ?? this.simpan,
  );
}

/// Keadaan alur.
sealed class KeadaanAnalisaNaik {
  const KeadaanAnalisaNaik({this.mode = ModePutaran.naik});

  /// Asal daftar sahamnya.
  final ModePutaran mode;
}

/// Belum ada putaran.
final class NaikSiap extends KeadaanAnalisaNaik {
  /// Membuat keadaan siap.
  const NaikSiap();
}

/// Membaca kandidat dan jumlah yang sudah terpakai hari ini.
final class NaikMemuat extends KeadaanAnalisaNaik {
  /// Membuat keadaan memuat.
  const NaikMemuat({super.mode});
}

/// Alasan putaran tidak bisa dimulai.
enum AlasanNaikTidakJalan {
  /// Tidak ada saham yang memenuhi kedua syarat (atau semuanya sudah dianalisa).
  tidakAdaKandidat,

  /// Batas harian penuh: tidak ada yang bisa disimpan.
  kuotaPenuh,

  /// Data kandidat atau jumlah terpakai tidak terbaca.
  dataGagal,

  /// Ada analisa lain yang sedang berjalan (G4).
  adaAnalisaLain,
}

/// Putaran tidak dijalankan.
final class NaikTidakJalan extends KeadaanAnalisaNaik {
  /// Membuat keadaan tidak jalan.
  const NaikTidakJalan(this.alasan, {this.pilihan, this.terpakai, super.mode});

  /// Sebabnya.
  final AlasanNaikTidakJalan alasan;

  /// Rincian pemilihan (jumlah yang lolos, yang dilewati), bila sudah dihitung.
  final PilihanKandidatNaik? pilihan;

  /// Jumlah analisa tersimpan hari ini bila sudah terbaca.
  final int? terpakai;
}

/// Kandidat sudah ditampilkan; pengguna memilih mana yang dianalisa Claude.
/// Belum ada yang dianalisa dan belum ada yang disimpan. Kunci batch tetap
/// terpasang supaya analisa tunggal tidak menyelip (G4).
final class NaikPilih extends KeadaanAnalisaNaik {
  /// Membuat keadaan memilih kandidat.
  const NaikPilih({
    required this.item,
    required this.dipilih,
    required this.sisaKuota,
    required this.lolosSemua,
    super.mode,
  });

  /// Kandidat (urut peringkat), semuanya berstatus menunggu.
  final List<ItemNaik> item;

  /// Kode yang dicentang untuk dianalisa. Awalnya kosong: tidak ada yang
  /// dianalisa sebelum pengguna memilih (disetujui Ikhsan 18 Des 2026: bawaan tanpa centang).
  final Set<String> dipilih;

  /// Sisa kuota simpan hari ini.
  final int sisaKuota;

  /// Banyak saham yang memenuhi syarat (mode naik: sebelum dipotong 5).
  final int lolosSemua;

  /// Banyak centang maksimum: jumlah kandidat, tidak lebih dari sisa kuota
  /// simpan (menganalisa lebih banyak dari yang bisa disimpan sia-sia).
  /// Disetujui Ikhsan 18 Des 2026.
  int get batasPilih => sisaKuota < item.length ? sisaKuota : item.length;

  /// Salinan dengan centang diganti.
  NaikPilih salin({Set<String>? dipilih}) => NaikPilih(
    item: item,
    dipilih: dipilih ?? this.dipilih,
    sisaKuota: sisaKuota,
    lolosSemua: lolosSemua,
    mode: mode,
  );
}

/// Kandidat yang dipilih sedang dianalisa satu per satu.
final class NaikBerjalan extends KeadaanAnalisaNaik {
  /// Membuat keadaan berjalan.
  const NaikBerjalan({
    required this.item,
    required this.sisaKuota,
    required this.lolosSemua,
    this.membatalkan = false,
    super.mode,
  });

  /// Kandidat yang dipilih untuk dianalisa (urut peringkat) dengan status
  /// masing-masing.
  final List<ItemNaik> item;

  /// Sisa kuota simpan hari ini saat putaran dimulai.
  final int sisaKuota;

  /// Banyak saham yang memenuhi syarat (mode naik: sebelum dipotong 5).
  final int lolosSemua;

  /// Benar setelah pengguna menekan batal dan alur sedang berhenti.
  final bool membatalkan;

  /// Banyak yang sudah selesai (apa pun hasilnya).
  int get selesai => item
      .where(
        (i) =>
            i.status != StatusItemNaik.menunggu &&
            i.status != StatusItemNaik.berjalan,
      )
      .length;

  /// Salinan dengan sebagian nilai diganti.
  NaikBerjalan salin({List<ItemNaik>? item, bool? membatalkan}) => NaikBerjalan(
    item: item ?? this.item,
    sisaKuota: sisaKuota,
    lolosSemua: lolosSemua,
    mode: mode,
    membatalkan: membatalkan ?? this.membatalkan,
  );
}

/// Fase layar hasil.
enum FaseNaik {
  /// Pengguna memilih yang disimpan (boleh 0).
  memilih,

  /// Sedang menyimpan yang dipilih.
  menyimpan,

  /// Selesai; hasil simpan tampil per saham.
  selesai,
}

/// Semua kandidat sudah diproses; pengguna memilih yang disimpan.
final class NaikHasil extends KeadaanAnalisaNaik {
  /// Membuat keadaan hasil.
  const NaikHasil({
    required this.item,
    required this.dipilih,
    required this.sisaKuota,
    required this.lolosSemua,
    this.fase = FaseNaik.memilih,
    super.mode,
  });

  /// Semua kandidat dengan hasilnya.
  final List<ItemNaik> item;

  /// Kode yang dicentang untuk disimpan.
  final Set<String> dipilih;

  /// Sisa kuota simpan hari ini; batas jumlah centang.
  final int sisaKuota;

  /// Banyak saham yang memenuhi syarat (mode naik: sebelum dipotong 5).
  final int lolosSemua;

  /// Fase layar.
  final FaseNaik fase;

  /// Banyak centang maksimum: sisa kuota, tidak lebih dari jumlah yang lolos.
  int get batasPilih {
    final lolos = item.where((i) => i.status == StatusItemNaik.lolos).length;
    return sisaKuota < lolos ? sisaKuota : lolos;
  }

  /// Salinan dengan sebagian nilai diganti.
  NaikHasil salin({
    List<ItemNaik>? item,
    Set<String>? dipilih,
    FaseNaik? fase,
  }) => NaikHasil(
    item: item ?? this.item,
    dipilih: dipilih ?? this.dipilih,
    sisaKuota: sisaKuota,
    lolosSemua: lolosSemua,
    mode: mode,
    fase: fase ?? this.fase,
  );
}
