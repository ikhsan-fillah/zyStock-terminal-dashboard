/// Aturan "Saring saham" app HP. Murni Dart.
///
/// Tidak ada aturan kategori baru: keanggotaan tiap chip memakai filter tab
/// Orbit (`orbit_filter.dart`) dan kelompok broker memakai
/// `KategoriKelompok.konsisten`, sama dengan desktop.
library;

import '../broker/kategori_broker.dart';
import '../broker/perhatian.dart';
import '../format/format_angka.dart';
import '../orbit/orbit_filter.dart';
import '../orbit/orbit_model.dart';

/// Chip saringan, urut seperti artboard 2.
enum PilihanSaring {
  /// BIG konsisten akumulasi.
  akum('Akum', FilterOrbit.akum),

  /// BIG konsisten distribusi.
  dist('Dist', FilterOrbit.dist),

  /// Sinyal naik (K21, belum diuji).
  sinyalNaik('Sinyal naik', FilterOrbit.sinyalNaik),

  /// Sinyal turun (K21, belum diuji).
  sinyalTurun('Sinyal turun', FilterOrbit.sinyalTurun),

  /// Masuk Perhatian.
  perhatian('Perhatian', FilterOrbit.perhatian);

  const PilihanSaring(this.label, this.filter);

  /// Teks chip.
  final String label;

  /// Filter Orbit yang sama.
  final FilterOrbit filter;

  /// Apakah chip tentang kategori broker (layar lengkapnya per saham B).
  bool get broker => this == akum || this == dist;
}

/// Banyak saham pada bagian "Saring saham" di tab IHSG.
const int batasSaringIhsg = 5;

/// Jumlah saham per chip, sama dengan angka chip Orbit desktop.
Map<PilihanSaring, int> hitungSaring(OrbitSnapshot d) {
  final orbit = hitungFilter(d, 0);
  return {for (final p in PilihanSaring.values) p: orbit[p.filter]!};
}

/// Saham yang lolos [pilihan] pada hari terbaru. Panjangnya sama dengan
/// [hitungSaring]. Urutan: untuk sinyal, skor terkuat dulu (USULAN); selain
/// itu seperti daftar Orbit (|ubah| terbesar).
List<OrbitSaham> daftarSaring(OrbitSnapshot d, PilihanSaring pilihan) {
  final urut = urutUbah(sahamAktif(d, k: 0, filter: pilihan.filter), 0);
  if (pilihan != PilihanSaring.sinyalNaik &&
      pilihan != PilihanSaring.sinyalTurun) {
    return urut;
  }
  double kuat(OrbitSaham s) => s.pada(0)?.sinyal?.rasio?.abs() ?? -1;
  // Urutan |ubah| dipertahankan untuk skor yang sama (sort tidak stabil,
  // jadi posisinya dipakai sebagai pemecah seri).
  final posisi = {for (var i = 0; i < urut.length; i++) urut[i].kode: i};
  return urut..sort((a, b) {
    final c = kuat(b).compareTo(kuat(a));
    return c != 0 ? c : posisi[a.kode]!.compareTo(posisi[b.kode]!);
  });
}

/// Alasan Perhatian dengan kata, tanpa ▲ ▼ (aturan f untuk Android).
String teksAlasanHp(AlasanPerhatian a, double? ubahPct) {
  String arah() => switch (a.arah) {
    ArahKategori.akumulasi => 'akumulasi',
    ArahKategori.distribusi => 'distribusi',
    _ => teksKosong,
  };
  return switch (a.jenis) {
    JenisAlasan.big => 'BIG ${arah()}',
    JenisAlasan.ritel => 'RITEL ${arah()}',
    JenisAlasan.stochRsi => a.teks.replaceFirst('STOCH RSI', 'Stoch RSI'),
    JenisAlasan.ubahHarian => switch (ubahPct) {
      final u? when u > 0 => 'naik 4% atau lebih',
      final u? when u < 0 => 'turun 4% atau lebih',
      _ => 'ubah 4% atau lebih',
    },
    JenisAlasan.lain => a.teks,
  };
}

/// Baris kecil di bawah kode saham: mengapa saham ini masuk [pilihan].
String keteranganSaring(PilihanSaring pilihan, OrbitHari? h) {
  if (h == null) return teksKosong;
  String sinyal(int arah, String kata, String lawan) {
    final s = h.sinyal;
    final maks = s?.maks;
    if (s == null || maks == null) return teksKosong;
    final cocok = s.komponen.where((k) => k.nilai == arah).length;
    final ubah = h.ubahPct;
    final berlawanan = ubah != null && ubah * arah < 0;
    return '$cocok dari $maks komponen $kata'
        '${berlawanan ? ', harga $lawan' : ''}';
  }

  return switch (pilihan) {
    PilihanSaring.akum => 'BIG akumulasi 7D dan 1M',
    PilihanSaring.dist => 'BIG distribusi 7D dan 1M',
    PilihanSaring.sinyalNaik => sinyal(1, 'naik', 'turun'),
    PilihanSaring.sinyalTurun => sinyal(-1, 'turun', 'naik'),
    PilihanSaring.perhatian =>
      h.alasan.isEmpty
          ? teksKosong
          : [for (final a in h.alasan) teksAlasanHp(a, h.ubahPct)].join(' · '),
  };
}

/// Sisi broker pada layar lengkap. RITEL dihitung sendiri.
enum SisiBroker {
  /// Kelompok BIG.
  big('BIG'),

  /// Kelompok RITEL.
  ritel('RITEL');

  const SisiBroker(this.label);

  /// Teks segmen.
  final String label;

  /// Kategori sisi ini.
  KategoriKelompok dari(KategoriBroker k) => this == big ? k.big : k.ritel;
}

/// Kelompok pada layar lengkap.
enum KelompokSaring {
  /// 7D dan 1M net beli.
  akumulasi,

  /// 7D dan 1M net jual.
  distribusi,

  /// 7D dan 1M terisi tetapi berbeda.
  campur,

  /// Tidak ada data, hari belum lengkap, atau 7D/1M kosong.
  belumAda,
}

/// Kelompok satu kategori. [cukup] false berarti hari 7D dan 1M belum lengkap,
/// jadi hurufnya tidak boleh dibaca sebagai tren.
KelompokSaring kelompokSaring(KategoriKelompok? k, {required bool cukup}) {
  if (k == null || !cukup) return KelompokSaring.belumAda;
  return switch (k.konsisten) {
    ArahKategori.akumulasi => KelompokSaring.akumulasi,
    ArahKategori.distribusi => KelompokSaring.distribusi,
    // 3M saja tidak cukup untuk disebut campur.
    _ when k.d7 != ArahKategori.kosong && k.m1 != ArahKategori.kosong =>
      KelompokSaring.campur,
    _ => KelompokSaring.belumAda,
  };
}
