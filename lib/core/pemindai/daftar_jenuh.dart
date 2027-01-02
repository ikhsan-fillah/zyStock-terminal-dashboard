/// Logika murni daftar "Jenuh bawah" di Pemindai (JB18 sampai JB20): jumlah,
/// jarak, catatan, urutan, dan status. Tanpa Flutter.
///
/// Angkanya dari server (K3); app hanya menyaring dan mengurutkan.
library;

import '../berita/hari_bursa.dart';
import '../status/freshness_status.dart';
import 'jenuh_bawah.dart';
import 'pemindai.dart';

/// Jumlah saham per kondisi, yang sudah dihitung, dan yang belum.
typedef RingkasJenuh = ({
  int berbalik,
  int pantau,
  int batal,
  int dihitung,
  int belum,
});

/// Turunan [RingkasJenuh].
extension TurunanRingkasJenuh on RingkasJenuh {
  /// Saham dalam kondisi (Pantau + Berbalik + Batal).
  int get jumlah => berbalik + pantau + batal;

  /// Ada data: minimal satu saham sudah dihitung. Tanpa ini jumlah ditulis
  /// "-", bukan 0 (aturan d).
  bool get ada => dihitung > 0;
}

/// JB18, JB19. Menghitung [RingkasJenuh] dari daftar Pemindai.
RingkasJenuh ringkasJenuh(Iterable<BarisPemindai> semua) {
  var berbalik = 0, pantau = 0, batal = 0, dihitung = 0, belum = 0;
  for (final b in semua) {
    final j = b.jenuh;
    if (j == null) {
      belum++;
      continue;
    }
    dihitung++;
    switch (j.kondisi) {
      case KondisiJenuh.berbalik:
        berbalik++;
      case KondisiJenuh.pantau:
        pantau++;
      case KondisiJenuh.batal:
        batal++;
      case null:
        break;
    }
  }
  return (
    berbalik: berbalik,
    pantau: pantau,
    batal: batal,
    dihitung: dihitung,
    belum: belum,
  );
}

/// JB18. `(tutup / support - 1) x 100`; null bila salah satunya tidak ada.
double? jarakSupport(BarisPemindai b) {
  final tutup = b.tutup, support = b.jenuh?.support;
  if (tutup == null || support == null || support <= 0) return null;
  return (tutup / support - 1) * 100;
}

/// JB8. Catatan baris dari tutup angka harian dan `nilai_rata20` server (USULAN).
String? catatanBarisJenuh(BarisPemindai b) {
  final tutup = b.tutup, j = b.jenuh;
  if (tutup == null || j == null) return null;
  return catatanJenuh(tutup, j.nilaiRata20);
}

/// JB18. Syarat berbalik yang ditampilkan; Batal tidak punya ("-").
SyaratBerbalik? syaratTampilJenuh(BarisPemindai b) =>
    b.jenuh?.kondisi == KondisiJenuh.batal ? null : b.jenuh?.syaratBerbalik;

/// Kolom tabel jenuh bawah, menurut urutan tampil (JB18).
enum KolomJenuh {
  /// Kode.
  kode('Kode'),

  /// Ber-B.
  b('B'),

  /// Kondisi.
  kondisi('Kondisi'),

  /// Sejak (hari bursa).
  sejak('Sejak'),

  /// Tutup.
  tutup('Tutup'),

  /// Ubah harian.
  ubah('Ubah'),

  /// Stoch RSI %K.
  stoch('Stoch RSI %K'),

  /// Support terkunci.
  support('Support'),

  /// Jarak tutup ke support.
  jarak('Jarak'),

  /// Syarat berbalik.
  syarat('Syarat berbalik'),

  /// Catatan.
  catatan('Catatan');

  const KolomJenuh(this.label);

  /// Judul kolom.
  final String label;

  /// JB18: semua kecuali B.
  bool get bisaDiurut => this != KolomJenuh.b;
}

/// Pilihan urutan tabel jenuh.
class UrutanJenuh {
  /// Membuat urutan.
  const UrutanJenuh(this.kolom, {required this.naik});

  /// JB18 bawaan: Berbalik, Pantau, Batal; di dalamnya terbaru dulu, lalu
  /// kode.
  static const UrutanJenuh bawaan = UrutanJenuh(KolomJenuh.kondisi, naik: true);

  /// Kolom.
  final KolomJenuh kolom;

  /// Menaik bila true.
  final bool naik;

  /// Urutan setelah judul [k] diklik: kolom sama membalik arah, kolom lain
  /// mulai menaik (mengikuti kanvas, USULAN).
  UrutanJenuh klik(KolomJenuh k) =>
      !k.bisaDiurut ? this : UrutanJenuh(k, naik: k != kolom || !naik);
}

int _peringkat(KondisiJenuh k) => switch (k) {
  KondisiJenuh.berbalik => 0,
  KondisiJenuh.pantau => 1,
  KondisiJenuh.batal => 2,
};

Comparable<Object>? _nilai(BarisPemindai b, KolomJenuh k) => switch (k) {
  KolomJenuh.kode || KolomJenuh.b => b.kode,
  KolomJenuh.kondisi => _peringkat(b.jenuh!.kondisi!),
  KolomJenuh.sejak => b.jenuh!.umurBar,
  KolomJenuh.tutup => b.tutup,
  KolomJenuh.ubah => b.ubahPct,
  KolomJenuh.stoch => b.stochK,
  KolomJenuh.support => b.jenuh!.support,
  KolomJenuh.jarak => jarakSupport(b),
  KolomJenuh.syarat => syaratTampilJenuh(b)?.terpenuhi,
  KolomJenuh.catatan => catatanBarisJenuh(b),
};

/// JB18. Saham dalam kondisi, disaring [cari] (potongan kode) lalu diurutkan.
/// Nilai kosong selalu di bawah, apa pun arahnya.
List<BarisPemindai> urutJenuh(
  Iterable<BarisPemindai> semua, {
  String cari = '',
  UrutanJenuh urutan = UrutanJenuh.bawaan,
}) {
  final q = cari.trim().toUpperCase();
  final hasil = [
    for (final b in semua)
      if (b.jenuh?.kondisi != null && (q.isEmpty || b.kode.contains(q))) b,
  ];
  int seri(BarisPemindai a, BarisPemindai b) {
    if (urutan.kolom == KolomJenuh.kondisi) {
      final c = (a.jenuh!.umurBar ?? 1 << 30).compareTo(
        b.jenuh!.umurBar ?? 1 << 30,
      );
      if (c != 0) return c;
    }
    return a.kode.compareTo(b.kode);
  }

  hasil.sort((a, b) {
    final x = _nilai(a, urutan.kolom);
    final y = _nilai(b, urutan.kolom);
    if (x == null && y == null) return seri(a, b);
    if (x == null) return 1;
    if (y == null) return -1;
    final c = Comparable.compare(x, y);
    if (c != 0) return urutan.naik ? c : -c;
    return seri(a, b);
  });
  return hasil;
}

/// Tanggal terbaru baris kondisi yang dipakai, atau null.
DateTime? tanggalJenuh(Iterable<BarisPemindai> semua) =>
    [for (final b in semua) ?b.jenuh?.tanggal]
        .fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);

/// JB20. Status daftar jenuh. Tanpa saklar, jadi `dimatikan` tidak muncul.
/// - kosong: tak satu pun saham dihitung.
/// - basi: tanggal kondisi terbaru tertinggal dari [acuan] (acuan IHSG).
/// - sebagian: ada saham yang belum dihitung.
/// - segar: selain itu.
///
/// USULAN: batas basi dan sebagian di atas.
FreshnessStatus statusJenuh(Iterable<BarisPemindai> semua, {DateTime? acuan}) {
  final r = ringkasJenuh(semua);
  if (!r.ada) return FreshnessStatus.kosong;
  final terbaru = tanggalJenuh(semua);
  if (terbaru != null &&
      acuan != null &&
      selisihHariBursa(terbaru, acuan) > 0) {
    return FreshnessStatus.basi;
  }
  return r.belum > 0 ? FreshnessStatus.sebagian : FreshnessStatus.segar;
}
