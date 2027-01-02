/// Filter dan urutan tabel riwayat jurnal. Murni Dart.
library;

import '../istilah_swing.dart';
import '../status_sentuh.dart';
import 'baris_jurnal.dart';

/// Kelompok filter "Status". Analisa tanpa status (belum dievaluasi atau
/// tidak dikenal) hanya muncul di [semua].
enum SaringStatus {
  /// Tanpa saringan.
  semua('Semua'),

  /// Menunggu atau entry (TP1 ada di [tp], sama dengan artboard).
  berjalan('Berjalan'),

  /// TP1 atau TP2.
  tp('TP1 / TP2'),

  /// Kena SL.
  sl('SL'),

  /// Terlewat.
  terlewat('Terlewat'),

  /// Batal, kedaluwarsa, atau ambigu.
  lain('Batal / kedaluwarsa / ambigu');

  const SaringStatus(this.label);

  /// Teks tombol.
  final String label;

  /// Apakah [s] lolos.
  bool cocok(StatusSentuh? s) => switch (this) {
    SaringStatus.semua => true,
    SaringStatus.berjalan =>
      s == StatusSentuh.menungguEntry || s == StatusSentuh.entryTersentuh,
    SaringStatus.tp =>
      s == StatusSentuh.tp1Tersentuh || s == StatusSentuh.tp2Tersentuh,
    SaringStatus.sl => s == StatusSentuh.slTersentuh,
    SaringStatus.terlewat => s == StatusSentuh.terlewat,
    SaringStatus.lain =>
      s == StatusSentuh.batalSebelumEntry ||
          s == StatusSentuh.kedaluwarsa ||
          s == StatusSentuh.ambigu,
  };
}

/// Pilihan filter "Umur" dalam hari bursa; null = semua (USULAN artboard).
const List<int?> pilihanUmurJurnal = [null, 5, 20, 60];

/// Saringan aktif.
class SaringJurnal {
  /// Membuat saringan; bawaan meloloskan semua.
  const SaringJurnal({
    this.arah,
    this.status = SaringStatus.semua,
    this.umurMaks,
    this.kode = '',
  });

  /// Arah; null = semua.
  final ArahSwing? arah;

  /// Kelompok status.
  final SaringStatus status;

  /// Umur maksimum (hari bursa); null = semua.
  final int? umurMaks;

  /// Awalan kode saham; kosong = semua. Tidak peka huruf besar.
  final String kode;

  /// Salinan dengan arah [a] (boleh null).
  SaringJurnal denganArah(ArahSwing? a) =>
      SaringJurnal(arah: a, status: status, umurMaks: umurMaks, kode: kode);

  /// Salinan dengan status [s].
  SaringJurnal denganStatus(SaringStatus s) =>
      SaringJurnal(arah: arah, status: s, umurMaks: umurMaks, kode: kode);

  /// Salinan dengan umur [u] (boleh null).
  SaringJurnal denganUmur(int? u) =>
      SaringJurnal(arah: arah, status: status, umurMaks: u, kode: kode);

  /// Salinan dengan kode [k].
  SaringJurnal denganKode(String k) =>
      SaringJurnal(arah: arah, status: status, umurMaks: umurMaks, kode: k);

  /// Apakah [b] lolos semua saringan.
  bool cocok(BarisJurnal b) {
    if (arah != null && b.arah != arah) return false;
    if (!status.cocok(b.status)) return false;
    if (umurMaks != null && b.umur > umurMaks!) return false;
    final k = kode.trim().toUpperCase();
    return k.isEmpty || b.ticker.toUpperCase().startsWith(k);
  }
}

/// Kolom yang bisa diurutkan.
enum KolomUrutJurnal {
  /// Tanggal analisa.
  tanggal,

  /// Kode saham.
  kode,

  /// Keyakinan.
  keyakinan,

  /// Hari.
  hari,

  /// R.
  r,
}

/// Urutan aktif. Bawaan: tanggal terbaru dulu.
class UrutJurnal {
  /// Membuat urutan.
  const UrutJurnal({this.kolom = KolomUrutJurnal.tanggal, this.naik = false});

  /// Kolom.
  final KolomUrutJurnal kolom;

  /// Menaik.
  final bool naik;

  /// Urutan setelah judul kolom [k] diklik: kolom yang sama berbalik arah;
  /// kolom lain mulai menurun untuk tanggal dan R, menaik untuk sisanya.
  UrutJurnal klik(KolomUrutJurnal k) => k == kolom
      ? UrutJurnal(kolom: k, naik: !naik)
      : UrutJurnal(
          kolom: k,
          naik: k != KolomUrutJurnal.tanggal && k != KolomUrutJurnal.r,
        );
}

/// Menyaring lalu mengurutkan. Nilai kosong selalu di bawah, apa pun arahnya.
/// Seri dipecah dengan tanggal terbaru dulu, lalu kode.
List<BarisJurnal> saringDanUrut(
  Iterable<BarisJurnal> baris,
  SaringJurnal saring,
  UrutJurnal urut,
) {
  Comparable<Object>? nilai(BarisJurnal b) => switch (urut.kolom) {
    KolomUrutJurnal.tanggal => b.tanggal as Comparable<Object>,
    KolomUrutJurnal.kode => b.ticker as Comparable<Object>,
    KolomUrutJurnal.keyakinan => b.keyakinan as Comparable<Object>?,
    KolomUrutJurnal.hari => b.hari as Comparable<Object>?,
    KolomUrutJurnal.r => b.r as Comparable<Object>?,
  };
  return baris.where(saring.cocok).toList()..sort((a, b) {
    final x = nilai(a);
    final y = nilai(b);
    if (x == null && y != null) return 1;
    if (x != null && y == null) return -1;
    if (x != null && y != null) {
      final c = Comparable.compare(x, y);
      if (c != 0) return urut.naik ? c : -c;
    }
    final t = b.tanggal.compareTo(a.tanggal);
    return t != 0 ? t : a.ticker.compareTo(b.ticker);
  });
}

/// Daftar "Sedang berjalan": menunggu, entry, dan TP1, tertua dulu lalu kode.
List<BarisJurnal> sedangBerjalan(Iterable<BarisJurnal> baris) =>
    baris.where((b) => b.status?.sedangBerjalan ?? false).toList()
      ..sort((a, b) {
        final u = b.umur.compareTo(a.umur);
        return u != 0 ? u : a.ticker.compareTo(b.ticker);
      });
