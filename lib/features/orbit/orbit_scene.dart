import 'dart:ui';

import '../../core/broker/kategori_broker.dart';
import '../../core/orbit/orbit_filter.dart';
import '../../core/orbit/orbit_math.dart';
import '../../core/orbit/orbit_model.dart';
import '../../core/orbit/orbit_tata.dart';
import '../ihsg/panel_pemindai.dart' show teksPersenArah;
import 'orbit_state.dart';

/// Arah warna (selalu disertai panah dan angka di daftar dan kartu).
enum ArahWarna {
  /// Naik: hijau.
  naik,

  /// Turun: merah.
  turun,

  /// Nol atau tidak ada data: abu.
  netral,
}

/// Arah warna dari ubah harian.
ArahWarna arahDariUbah(double? ubah) => ubah == null || ubah == 0
    ? ArahWarna.netral
    : (ubah > 0 ? ArahWarna.naik : ArahWarna.turun);

/// Satu planet siap digambar (sudah diproyeksikan).
class PlanetScene {
  /// Membuat planet.
  const PlanetScene({
    required this.kode,
    required this.pos,
    required this.z2,
    required this.sc,
    required this.depth,
    required this.diameter,
    required this.arah,
    required this.mag,
    required this.aktif,
    required this.terpilih,
    required this.volTinggi,
    required this.sektorIdx,
    required this.label,
  });

  /// Kode saham.
  final String kode;

  /// Posisi layar.
  final Offset pos;

  /// Kedalaman (besar = dekat).
  final double z2;

  /// Faktor perspektif.
  final double sc;

  /// Redup karena jauh (0,45 sampai 1).
  final double depth;

  /// Diameter px.
  final double diameter;

  /// Arah warna.
  final ArahWarna arah;

  /// Besaran ubah 0..1.
  final double mag;

  /// Lolos filter, sektor, dan pencarian (boleh diklik).
  final bool aktif;

  /// Sedang dipilih.
  final bool terpilih;

  /// Volume sedikitnya 2x rata-rata (benang mengalir).
  final bool volTinggi;

  /// Indeks sektor di tata letak (warna cincin).
  final int sektorIdx;

  /// Teks label atau null (tanpa label).
  final String? label;
}

/// Kapsul sektor.
class KapsulScene {
  /// Membuat kapsul.
  const KapsulScene({
    required this.id,
    required this.nama,
    required this.pos,
    required this.sektorIdx,
    required this.rataUbahPct,
    required this.jumlah,
    required this.redup,
    required this.terpilih,
    required this.lebar,
    required this.z2,
  });

  /// Id sektor.
  final String id;

  /// Nama sektor.
  final String nama;

  /// Pusat kapsul di layar.
  final Offset pos;

  /// Indeks warna sektor.
  final int sektorIdx;

  /// Rata-rata ubah atau null.
  final double? rataUbahPct;

  /// Jumlah saham.
  final int jumlah;

  /// Diredupkan (sektor lain sedang dipilih).
  final bool redup;

  /// Sektor ini yang dipilih.
  final bool terpilih;

  /// Lebar perkiraan px (dipakai painter dan hit-test).
  final double lebar;

  /// Kedalaman untuk urutan.
  final double z2;

  /// Tinggi kapsul.
  static const double tinggi = 22;

  /// Kotak kapsul di layar.
  Rect get kotak => Rect.fromCenter(center: pos, width: lebar, height: tinggi);
}

/// Matahari (IHSG) siap digambar.
class MatahariScene {
  /// Membuat matahari.
  const MatahariScene({
    required this.pos,
    required this.diameter,
    required this.arah,
    required this.tutup,
    required this.ubahPct,
    required this.adaData,
    required this.terpilih,
  });

  /// Posisi layar.
  final Offset pos;

  /// Diameter px (tanpa denyut).
  final double diameter;

  /// Arah warna.
  final ArahWarna arah;

  /// Tutup IHSG hari itu.
  final double? tutup;

  /// Ubah IHSG hari itu.
  final double? ubahPct;

  /// Ada data hari itu.
  final bool adaData;

  /// IHSG sedang dipilih.
  final bool terpilih;
}

/// Cincin persen (±5, ±10, ±15) di sekitar matahari.
class CincinScene {
  /// Membuat cincin.
  const CincinScene({required this.radius, required this.label});

  /// Radius layar px.
  final double radius;

  /// Label, mis. `±5%`.
  final String label;
}

/// Seluruh isi kanvas pada satu saat. Dibangun dari (data, state, kamera,
/// ukuran) oleh [bangunScene]; painter dan hit-test memakai objek yang sama.
class OrbitScene {
  /// Membuat scene.
  const OrbitScene({
    required this.ukuran,
    required this.matahari,
    required this.cincin,
    required this.planet,
    required this.kapsul,
  });

  /// Scene kosong.
  static const OrbitScene kosong = OrbitScene(
    ukuran: Size.zero,
    matahari: null,
    cincin: [],
    planet: [],
    kapsul: [],
  );

  /// Ukuran kanvas.
  final Size ukuran;

  /// Matahari; null bila IHSG tidak ada di data.
  final MatahariScene? matahari;

  /// Cincin persen.
  final List<CincinScene> cincin;

  /// Planet, urut kedalaman naik (jauh dulu).
  final List<PlanetScene> planet;

  /// Kapsul sektor.
  final List<KapsulScene> kapsul;
}

/// Perkiraan lebar kapsul sektor (px) dari teks.
double lebarKapsul(String nama, String ubah) =>
    26 + (nama.length + ubah.length + 1) * 6.4;

/// Membangun scene. Tidak ada angka karangan: planet tanpa data hari ke-k
/// tidak dibuat.
OrbitScene bangunScene({
  required OrbitSnapshot data,
  required OrbitViewState state,
  required KameraOrbit kamera,
  required double pisah,
  required Size ukuran,
}) {
  final k = state.hariKe;
  final cx = ukuran.width / 2;
  final cy = ukuran.height / 2;
  final tata = TataOrbit.dari(data);
  final sektorIdx = {
    for (var i = 0; i < tata.sektor.length; i++) tata.sektor[i].id: i,
  };
  final aktifKode = {
    for (final s in sahamAktif(
      data,
      k: k,
      filter: state.filter,
      sektorId: state.sektorId,
      q: state.query,
    ))
      s.kode,
  };

  final planet = <PlanetScene>[];
  for (final s in data.saham) {
    final h = s.pada(k);
    if (h == null || !h.bisaDigambar) continue;
    final dunia = tata.posisiSaham(data, s, k, pisah);
    if (dunia == null) continue;
    final p = proyeksi(dunia, kamera, cx, cy);
    final aktif = aktifKode.contains(s.kode);
    final terpilih = state.terpilih == s.kode;
    final big = h.arahBig;
    final penting =
        s.adaB ||
        h.perhatian ||
        state.sektorId != null ||
        state.query.isNotEmpty ||
        state.filter != FilterOrbit.semua ||
        kamera.zoom >= 1.3;
    final tampilLabel =
        terpilih ||
        (aktif && state.modeLabel == ModeLabelOrbit.semua) ||
        (aktif && state.modeLabel == ModeLabelOrbit.penting && penting) ||
        (aktif && big != null);
    String? label;
    if (tampilLabel) {
      final sufiks = big == ArahKategori.akumulasi
          ? ' ▲'
          : big == ArahKategori.distribusi
          ? ' ▼'
          : '';
      // WL12. "B" dipisah spasi supaya tidak terbaca sebagai bagian kode.
      label = '${s.adaB ? 'B ' : ''}${s.kode}$sufiks';
    }
    planet.add(
      PlanetScene(
        kode: s.kode,
        pos: Offset(p.x, p.y),
        z2: p.z2,
        sc: p.sc,
        depth: p.kedalaman,
        diameter: diameterPlanet(
          volRasio: h.volRasio,
          sc: p.sc,
          zoom: kamera.zoom,
        ),
        arah: arahDariUbah(h.ubahPct),
        mag: besaranUbah(h.ubahPct),
        aktif: aktif,
        terpilih: terpilih,
        volTinggi: h.volumeTinggi,
        sektorIdx: sektorIdx[idSektorEfektif(data, s)] ?? 0,
        label: label,
      ),
    );
  }
  planet.sort((a, b) => a.z2.compareTo(b.z2));

  final rata = {for (final r in ringkasSektor(data, k)) r.sektor.id: r};
  final kapsul = <KapsulScene>[];
  for (final sk in tata.sektor) {
    final dunia = tata.posisiKapsul(sk.id, pisah);
    if (dunia == null) continue;
    final p = proyeksi(dunia, kamera, cx, cy);
    final r = rata[sk.id];
    final ubah = r?.rataUbahPct;
    final teksUbah = teksPersenArah(ubah);
    kapsul.add(
      KapsulScene(
        id: sk.id,
        nama: sk.nama,
        pos: Offset(p.x, p.y),
        sektorIdx: sektorIdx[sk.id] ?? 0,
        rataUbahPct: ubah,
        jumlah: r?.jumlah ?? 0,
        redup: state.sektorId != null && state.sektorId != sk.id,
        terpilih: state.sektorId == sk.id,
        lebar: lebarKapsul(sk.nama, teksUbah),
        z2: p.z2,
      ),
    );
  }

  final hm = data.matahari?.pada(k);
  final pm = proyeksi(Vec3.nol, kamera, cx, cy);
  final matahari = data.matahari == null
      ? null
      : MatahariScene(
          pos: Offset(pm.x, pm.y),
          diameter: diameterMatahari(kamera.zoom),
          arah: arahDariUbah(hm?.ubahPct),
          tutup: hm?.tutup,
          ubahPct: hm?.ubahPct,
          adaData: hm?.tutup != null,
          terpilih: state.terpilih == kodeIhsgOrbit,
        );

  return OrbitScene(
    ukuran: ukuran,
    matahari: matahari,
    cincin: [
      for (final pct in const [5, 10, 15])
        CincinScene(
          radius: jarakDariMa20(pct.toDouble())! * kamera.zoom * pm.sc,
          label: '±$pct%',
        ),
    ],
    planet: planet,
    kapsul: kapsul,
  );
}

/// Hasil klik pada kanvas.
sealed class HasilHit {
  const HasilHit();
}

/// Planet saham [kode].
final class HitPlanet extends HasilHit {
  /// Membuat hasil.
  const HitPlanet(this.kode);

  /// Kode.
  final String kode;
}

/// Kapsul sektor [id].
final class HitSektor extends HasilHit {
  /// Membuat hasil.
  const HitSektor(this.id);

  /// Id sektor.
  final String id;
}

/// Matahari (IHSG).
final class HitMatahari extends HasilHit {
  /// Membuat hasil.
  const HitMatahari();
}

/// Radius klik planet (px): area sekitar 30 x 30.
const double radiusKlikPlanet = 15;

/// Mencari yang diklik di [titik]: planet aktif terdekat dalam 15 px (bila
/// beberapa, yang paling dekat kamera), lalu kapsul sektor, lalu matahari.
/// Planet yang tidak lolos filter tidak bisa diklik. Memakai scene yang sama
/// dengan painter (satu transformasi).
HasilHit? cariHit(OrbitScene scene, Offset titik) {
  PlanetScene? terbaik;
  var jarakTerbaik = double.infinity;
  for (final p in scene.planet) {
    if (!p.aktif && !p.terpilih) continue;
    final j = (p.pos - titik).distance;
    if (j > radiusKlikPlanet) continue;
    if (terbaik == null || p.z2 > terbaik.z2 + 1e-9) {
      terbaik = p;
      jarakTerbaik = j;
    } else if ((p.z2 - terbaik.z2).abs() <= 1e-9 && j < jarakTerbaik) {
      terbaik = p;
      jarakTerbaik = j;
    }
  }
  if (terbaik != null) return HitPlanet(terbaik.kode);
  for (final k in scene.kapsul) {
    if (k.kotak.contains(titik)) return HitSektor(k.id);
  }
  final m = scene.matahari;
  if (m != null && (m.pos - titik).distance <= m.diameter / 2) {
    return const HitMatahari();
  }
  return null;
}
