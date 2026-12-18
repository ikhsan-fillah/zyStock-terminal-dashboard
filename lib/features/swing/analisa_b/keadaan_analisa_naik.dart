/// Keadaan (sealed) alur "analisa saham naik tinggi" (17 Des 2026).
///
/// Kandidat disaring app (Big akum. atau sinyal NAIK, 5 teratas) dan DITAMPILKAN
/// dulu. Pengguna memilih mana yang dianalisa Claude (revisi Ikhsan 18 Des
/// 2026: tidak semuanya langsung dianalisa). Yang dipilih dianalisa tanpa
/// disimpan, lalu pengguna memilih 0 sampai 5 hasil untuk disimpan. PUTUSAN
/// Ikhsan 17 Des 2026 untuk alur ini; urutan peringkat adalah USULAN (lihat
/// `kandidat_naik.dart`). Langkah memilih sebelum analisa tidak menambah izin
/// tulis: tulis ke database tetap hanya untuk hasil yang dipilih sesudahnya.
library;

import '../../../core/pemindai/kandidat_naik.dart';
import '../../../core/pemindai/pemindai.dart';
import 'hasil_tahan_b.dart';
import 'keadaan_analisa_b.dart';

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
    this.status = StatusItemNaik.menunggu,
    this.hasil,
    this.alasan,
    this.simpan,
  });

  /// Baris Pemindai asal (kode, sinyal, harga).
  final BarisPemindai baris;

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
    status: status ?? this.status,
    hasil: hasil ?? this.hasil,
    alasan: alasan ?? this.alasan,
    simpan: simpan ?? this.simpan,
  );
}

/// Keadaan alur.
sealed class KeadaanAnalisaNaik {
  const KeadaanAnalisaNaik();
}

/// Belum ada putaran.
final class NaikSiap extends KeadaanAnalisaNaik {
  /// Membuat keadaan siap.
  const NaikSiap();
}

/// Membaca kandidat dan jumlah yang sudah terpakai hari ini.
final class NaikMemuat extends KeadaanAnalisaNaik {
  /// Membuat keadaan memuat.
  const NaikMemuat();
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
  const NaikTidakJalan(this.alasan, {this.pilihan, this.terpakai});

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
  });

  /// Kandidat (urut peringkat), semuanya berstatus menunggu.
  final List<ItemNaik> item;

  /// Kode yang dicentang untuk dianalisa. Awalnya kosong: tidak ada yang
  /// dianalisa sebelum pengguna memilih (disetujui Ikhsan 18 Des 2026: bawaan tanpa centang).
  final Set<String> dipilih;

  /// Sisa kuota simpan hari ini.
  final int sisaKuota;

  /// Banyak saham yang memenuhi syarat sebelum dipotong 5.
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
  });

  /// Kandidat yang dipilih untuk dianalisa (urut peringkat) dengan status
  /// masing-masing.
  final List<ItemNaik> item;

  /// Sisa kuota simpan hari ini saat putaran dimulai.
  final int sisaKuota;

  /// Banyak saham yang memenuhi syarat sebelum dipotong 5.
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
  });

  /// Semua kandidat dengan hasilnya.
  final List<ItemNaik> item;

  /// Kode yang dicentang untuk disimpan.
  final Set<String> dipilih;

  /// Sisa kuota simpan hari ini; batas jumlah centang.
  final int sisaKuota;

  /// Banyak saham yang memenuhi syarat sebelum dipotong 5.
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
    fase: fase ?? this.fase,
  );
}
