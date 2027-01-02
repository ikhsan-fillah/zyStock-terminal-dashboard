/// Matematika tab Orbit (T2): proyeksi 3D, jarak dari matahari, arah sektor,
/// posisi planet, dan ukuran. Murni Dart, tanpa Flutter, supaya mudah diuji
/// dengan vektor emas (input tetap, output tetap).
///
/// Rumus mengikuti `docs/revisi/implementasi-tab-orbit.md` bagian 4.1 sampai
/// 4.4 (PUTUSAN). Sumbu dunia: x kanan, y BAWAH, z ke arah kamera; matahari
/// (IHSG) di (0, 0, 0).
library;

import 'dart:math' as math;

/// Jarak kamera ke bidang proyeksi (F pada rumus perspektif).
const double jarakKamera = 1000;

/// Batas zoom (PUTUSAN).
const double zoomMin = 0.6;

/// Batas zoom (PUTUSAN).
const double zoomMaks = 2.6;

/// Batas kemiringan (radian, PUTUSAN).
const double pitchMaks = 1.3;

/// Sudut default putar horizontal (radian).
const double yawAwal = 0.6;

/// Sudut default miring (radian).
const double pitchAwal = 0.35;

/// Jarak minimum planet dari matahari (px dunia): planet tidak tertutup
/// matahari (radius matahari sekitar 66 px).
const double jarakMin = 125;

/// Jarak planet pada |vs MA20| = 15% atau lebih (dipotong).
const double jarakMaksPlanet = 305;

/// Vektor 3D tak berubah.
class Vec3 {
  /// Membuat vektor.
  const Vec3(this.x, this.y, this.z);

  /// Titik asal.
  static const Vec3 nol = Vec3(0, 0, 0);

  /// Komponen x (kanan).
  final double x;

  /// Komponen y (bawah).
  final double y;

  /// Komponen z (ke kamera).
  final double z;

  /// Penjumlahan.
  Vec3 operator +(Vec3 o) => Vec3(x + o.x, y + o.y, z + o.z);

  /// Pengurangan.
  Vec3 operator -(Vec3 o) => Vec3(x - o.x, y - o.y, z - o.z);

  /// Perkalian skalar.
  Vec3 operator *(double k) => Vec3(x * k, y * k, z * k);

  /// Panjang.
  double get panjang => math.sqrt(x * x + y * y + z * z);

  /// Vektor satuan; nol bila panjangnya nol.
  Vec3 get satuan {
    final p = panjang;
    return p == 0 ? Vec3.nol : Vec3(x / p, y / p, z / p);
  }

  /// Hasil kali titik.
  double titik(Vec3 o) => x * o.x + y * o.y + z * o.z;

  /// Hasil kali silang.
  Vec3 silang(Vec3 o) =>
      Vec3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);

  @override
  bool operator ==(Object other) =>
      other is Vec3 && other.x == x && other.y == y && other.z == z;

  @override
  int get hashCode => Object.hash(x, y, z);

  @override
  String toString() => 'Vec3($x, $y, $z)';
}

/// Keadaan kamera: putar, miring, zoom, dan fokus.
class KameraOrbit {
  /// Membuat kamera.
  const KameraOrbit({
    this.yaw = yawAwal,
    this.pitch = pitchAwal,
    this.zoom = 1,
    this.fokus = Vec3.nol,
  });

  /// Putar horizontal (radian).
  final double yaw;

  /// Miring (radian), dibatasi ±[pitchMaks].
  final double pitch;

  /// Zoom, dibatasi [zoomMin] sampai [zoomMaks].
  final double zoom;

  /// Titik dunia yang jadi pusat layar.
  final Vec3 fokus;

  /// Salinan dengan nilai diganti; [pitch] dan [zoom] dijepit.
  KameraOrbit salin({double? yaw, double? pitch, double? zoom, Vec3? fokus}) =>
      KameraOrbit(
        yaw: yaw ?? this.yaw,
        pitch: (pitch ?? this.pitch).clamp(-pitchMaks, pitchMaks).toDouble(),
        zoom: (zoom ?? this.zoom).clamp(zoomMin, zoomMaks).toDouble(),
        fokus: fokus ?? this.fokus,
      );
}

/// Hasil proyeksi satu titik dunia ke layar.
class TitikLayar {
  /// Membuat titik layar.
  const TitikLayar({
    required this.x,
    required this.y,
    required this.z2,
    required this.sc,
  });

  /// Koordinat layar x.
  final double x;

  /// Koordinat layar y.
  final double y;

  /// Kedalaman setelah rotasi (besar = dekat kamera).
  final double z2;

  /// Faktor perspektif.
  final double sc;

  /// Kedalaman untuk redupnya: 0,45 (jauh) sampai 1 (dekat).
  double get kedalaman => 0.45 + 0.55 * ((z2 + 300) / 600).clamp(0.0, 1.0);
}

/// Memproyeksikan titik dunia [p] ke layar dengan pusat ([cx], [cy]). SATU
/// transformasi ini dipakai painter dan hit-test.
TitikLayar proyeksi(Vec3 p, KameraOrbit k, double cx, double cy) {
  final q = p - k.fokus;
  final cy0 = math.cos(k.yaw);
  final sy0 = math.sin(k.yaw);
  final x1 = q.x * cy0 + q.z * sy0;
  final z1 = -q.x * sy0 + q.z * cy0;
  final cp = math.cos(k.pitch);
  final sp = math.sin(k.pitch);
  final y2 = q.y * cp - z1 * sp;
  final z2 = q.y * sp + z1 * cp;
  final penyebut = jarakKamera - z2;
  final sc = jarakKamera / (penyebut < 1 ? 1 : penyebut);
  return TitikLayar(
    x: cx + x1 * sc * k.zoom,
    y: cy + y2 * sc * k.zoom,
    z2: z2,
    sc: sc,
  );
}

/// Jarak planet dari matahari untuk |vs MA20| = [pct] persen: 125 sampai 305,
/// dipotong di 15%. Tidak ada data: [pct] null memberi null (planet tidak
/// digambar), bukan 125.
double? jarakDariMa20(double? pct) {
  if (pct == null || !pct.isFinite) return null;
  final p = pct.abs();
  return jarakMin + math.pow(math.min(15, p) / 15, 0.7) * 180;
}

/// Hash FNV-1a 32 bit atas [teks] (stabil antar sesi dan platform).
int fnv1a(String teks) {
  var h = 0x811c9dc5;
  for (final c in teks.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

/// Arah sektor ke-[i] dari [n] sektor pada bola (spiral Fibonacci).
Vec3 arahSektor(int i, int n) {
  final y = 1 - 2 * (i + 0.5) / n;
  final r = math.sqrt(math.max(0, 1 - y * y));
  final th = i * 2.399963 + 0.4;
  return Vec3(math.cos(th) * r, y, math.sin(th) * r);
}

/// Arah satuan "jitter" planet [kode] di dalam kerucut (setengah sudut
/// 0,52 sqrt(u) rad) di sekitar [arah]. Deterministik per kode.
Vec3 jitterArah(String kode, Vec3 arah) {
  final u = (fnv1a('o$kode') & 0xFFFF) / 65536;
  final fase = (fnv1a('p$kode') & 0xFFFF) / 65536 * 2 * math.pi;
  final a = 0.52 * math.sqrt(u);
  final d = arah.satuan;
  // Basis tegak lurus d.
  final acuan = d.y.abs() < 0.9 ? const Vec3(0, 1, 0) : const Vec3(1, 0, 0);
  final e1 = d.silang(acuan).satuan;
  final e2 = d.silang(e1).satuan;
  final menyamping = (e1 * math.cos(fase) + e2 * math.sin(fase)) * math.sin(a);
  return (d * math.cos(a) + menyamping).satuan;
}

/// Posisi dunia planet: `jd * R + arahSektor * pisah * 170`, [pisah] 0 sampai 1.
Vec3 posisiPlanet({
  required String kode,
  required Vec3 arahSektorSatuan,
  required double radius,
  double pisah = 0,
}) =>
    jitterArah(kode, arahSektorSatuan) * radius +
    arahSektorSatuan * (pisah * 170);

/// Diameter planet (px layar): `(4 + min(8, volRasio*3.2)) * sc * min(1.35, zoom)`.
/// [volRasio] null (volume tidak diketahui) dihitung sebagai 0: planet tetap
/// digambar dengan ukuran terkecil, tetapi tidak pernah dianggap volume tinggi.
double diameterPlanet({
  required double? volRasio,
  required double sc,
  required double zoom,
}) {
  final v = volRasio == null || !volRasio.isFinite ? 0.0 : volRasio;
  return ((4 + math.min(8, v * 3.2)) * sc * math.min(1.35, zoom))
      .roundToDouble();
}

/// Diameter matahari (px): `132 * min(1,25, zoom)`.
double diameterMatahari(double zoom) => 132 * math.min(1.25, zoom);

/// Besaran ubah (0 sampai 1) untuk lebar dan terang benang: `|ubah| / 4`.
double besaranUbah(double? ubahPct) =>
    ubahPct == null || !ubahPct.isFinite ? 0 : math.min(1, ubahPct.abs() / 4);

/// Interpolasi halus berbasis dt: `v += (target - v) * (1 - exp(-dt/tau))`.
double lerpWaktu(double nilai, double target, double dt, double tau) =>
    nilai + (target - nilai) * (1 - math.exp(-dt / tau));
