/// Aturan Perhatian (revisi 4l, 4m, N1). Murni Dart.
///
/// Mode live: alasan dihitung SERVER (`v_orbit_harian.perhatian_alasan`, K3
/// satu sumber) dan app hanya menampilkannya lewat [alasanDariServer].
/// [alasanPerhatian] (hitungan app) tinggal untuk mode sample dan uji.
///
/// Perhatian netral arah: menyatakan "perlu dilihat", bukan baik atau buruk.
/// Kata penilaian tidak dipakai di UI.
library;

import 'kategori_broker.dart';

/// PUTUSAN (K11, disetujui Ikhsan 23 Nov 2026): batas atas Stoch RSI %K. Di atas ini masuk
/// Perhatian. Kalibrasi dengan data nyata.
const double ambangStochAtas = 95;

/// PUTUSAN (K11, disetujui Ikhsan 23 Nov 2026): batas bawah Stoch RSI %K. Di bawah ini masuk
/// Perhatian.
const double ambangStochBawah = 5;

/// PUTUSAN (K11, disetujui Ikhsan 23 Nov 2026): |ubah harian| dalam persen, sama atau lebih
/// besar masuk Perhatian.
const double ambangUbahHarianPersen = 4;

/// Jenis alasan Perhatian.
enum JenisAlasan {
  /// Kelompok BIG konsisten (7D dan 1M sama).
  big,

  /// Kelompok RITEL konsisten (7D dan 1M sama).
  ritel,

  /// Stoch RSI %K di luar batas.
  stochRsi,

  /// Ubah harian besar.
  ubahHarian,

  /// Alasan dari server yang belum dikenal app; teks aslinya ditampilkan apa
  /// adanya supaya tidak ada alasan yang hilang diam-diam.
  lain,
}

/// Satu alasan Perhatian.
class AlasanPerhatian {
  /// Membuat alasan.
  const AlasanPerhatian(this.jenis, this.teks, {this.arah, this.kuat = false});

  /// Jenis alasan.
  final JenisAlasan jenis;

  /// Teks singkat untuk kolom Perhatian, mis. `BIG ▲`, `RITEL ▼`.
  final String teks;

  /// Arah kategori (hanya untuk BIG dan RITEL).
  final ArahKategori? arah;

  /// 3M ikut sama (hanya untuk BIG dan RITEL).
  final bool kuat;

  @override
  bool operator ==(Object other) =>
      other is AlasanPerhatian &&
      other.jenis == jenis &&
      other.teks == teks &&
      other.arah == arah &&
      other.kuat == kuat;

  @override
  int get hashCode => Object.hash(jenis, teks, arah, kuat);

  @override
  String toString() => 'AlasanPerhatian($teks)';
}

/// Mengumpulkan alasan Perhatian sebuah saham. Daftar kosong = tidak masuk
/// Perhatian.
///
/// [kategori] null = saham tanpa data broker: alasan BIG dan RITEL tidak ada.
/// [stochK] dan [ubahPct] null = tidak ada data: tidak pernah dianggap 0.
/// Ambang mengikuti konstanta K11 (PUTUSAN) di berkas ini.
List<AlasanPerhatian> alasanPerhatian({
  KategoriBroker? kategori,
  double? stochK,
  double? ubahPct,
}) {
  final hasil = <AlasanPerhatian>[];
  if (kategori != null) {
    final big = _alasanKelompok(JenisAlasan.big, 'BIG', kategori.big);
    if (big != null) hasil.add(big);
    final ritel = _alasanKelompok(JenisAlasan.ritel, 'RITEL', kategori.ritel);
    if (ritel != null) hasil.add(ritel);
  }
  if (stochK != null) {
    if (stochK > ambangStochAtas) {
      hasil.add(const AlasanPerhatian(JenisAlasan.stochRsi, 'STOCH RSI >95'));
    } else if (stochK < ambangStochBawah) {
      hasil.add(const AlasanPerhatian(JenisAlasan.stochRsi, 'STOCH RSI <5'));
    }
  }
  if (ubahPct != null && ubahPct.abs() >= ambangUbahHarianPersen) {
    hasil.add(
      AlasanPerhatian(
        JenisAlasan.ubahHarian,
        ubahPct > 0 ? 'UBAH ▲ ≥4%' : 'UBAH ▼ ≥4%',
      ),
    );
  }
  return hasil;
}

/// Mengubah kolom `perhatian_alasan` dari `v_orbit_harian` (K3: satu sumber di
/// server, PUTUSAN Ikhsan 23 Nov 2026) menjadi daftar alasan untuk ditampilkan.
///
/// Token dipisah `;` (server memakai `; `): `stoch>95`, `stoch<5`, `ubah>=4%`,
/// `big_akum`, `big_dist`, `ritel_akum`, `ritel_dist`. [teks] null (tidak ada
/// data) dan `''` (tidak ada alasan) sama-sama memberi daftar kosong. [ubahPct]
/// hanya dipakai untuk arah panah pada `ubah>=4%`; null memberi `UBAH ≥4%`
/// tanpa panah. Token tak dikenal jadi [JenisAlasan.lain] dengan teks aslinya.
/// Perhatian netral arah: tidak ada kata penilaian.
List<AlasanPerhatian> alasanDariServer(String? teks, {double? ubahPct}) {
  if (teks == null) return const [];
  AlasanPerhatian kelompok(JenisAlasan j, String nama, ArahKategori a) =>
      AlasanPerhatian(j, '$nama ${a.panah}', arah: a);
  return [
    for (final token in teks.split(';').map((t) => t.trim()))
      if (token.isNotEmpty)
        switch (token) {
          'stoch>95' => const AlasanPerhatian(
            JenisAlasan.stochRsi,
            'STOCH RSI >95',
          ),
          'stoch<5' => const AlasanPerhatian(
            JenisAlasan.stochRsi,
            'STOCH RSI <5',
          ),
          'ubah>=4%' => AlasanPerhatian(
            JenisAlasan.ubahHarian,
            ubahPct == null
                ? 'UBAH ≥4%'
                : (ubahPct > 0 ? 'UBAH ▲ ≥4%' : 'UBAH ▼ ≥4%'),
          ),
          'big_akum' => kelompok(
            JenisAlasan.big,
            'BIG',
            ArahKategori.akumulasi,
          ),
          'big_dist' => kelompok(
            JenisAlasan.big,
            'BIG',
            ArahKategori.distribusi,
          ),
          'ritel_akum' => kelompok(
            JenisAlasan.ritel,
            'RITEL',
            ArahKategori.akumulasi,
          ),
          'ritel_dist' => kelompok(
            JenisAlasan.ritel,
            'RITEL',
            ArahKategori.distribusi,
          ),
          _ => AlasanPerhatian(JenisAlasan.lain, token),
        },
  ];
}

/// Apakah saham masuk Perhatian.
bool masukPerhatian({
  KategoriBroker? kategori,
  double? stochK,
  double? ubahPct,
}) => alasanPerhatian(
  kategori: kategori,
  stochK: stochK,
  ubahPct: ubahPct,
).isNotEmpty;

AlasanPerhatian? _alasanKelompok(
  JenisAlasan jenis,
  String nama,
  KategoriKelompok k,
) {
  final arah = k.konsisten;
  if (arah == null) return null;
  return AlasanPerhatian(
    jenis,
    '$nama ${arah.panah}',
    arah: arah,
    kuat: k.tigaBulanIkut,
  );
}
