/// Tata letak 3D Orbit: arah tiap sektor dan posisi dunia saham (T2). Murni
/// Dart. Sektor ditata pada bola dengan spiral Fibonacci (11 sektor IDX-IC,
/// ditambah "Lainnya" bila ada saham tanpa sektor).
library;

import 'orbit_filter.dart';
import 'orbit_math.dart';
import 'orbit_model.dart';

/// Jarak kapsul sektor dari matahari saat tidak dipisah.
const double jarakKapsulSektor = 345;

/// Jarak fokus saat terbang ke sektor saat tidak dipisah.
const double jarakFokusSektor = 190;

/// Tata letak sektor untuk satu [OrbitSnapshot].
class TataOrbit {
  TataOrbit._(this.sektor, this._arah);

  /// Membangun tata letak dari [d]. Urutan sektor menentukan arahnya, jadi
  /// stabil selama daftar sektor server tidak berubah.
  factory TataOrbit.dari(OrbitSnapshot d) {
    final sektor = sektorTata(d);
    return TataOrbit._(sektor, {
      for (var i = 0; i < sektor.length; i++)
        sektor[i].id: arahSektor(i, sektor.length),
    });
  }

  /// Sektor yang ditata, urut.
  final List<OrbitSektor> sektor;

  final Map<String, Vec3> _arah;

  /// Arah satuan sektor [id]; null bila tidak ada.
  Vec3? arahDari(String id) => _arah[id];

  /// Posisi dunia kapsul sektor [id] pada pemisahan [pisah] (0 sampai 1).
  Vec3? posisiKapsul(String id, double pisah) {
    final a = _arah[id];
    return a == null ? null : a * (jarakKapsulSektor + pisah * 170);
  }

  /// Fokus kamera saat terbang ke sektor [id].
  Vec3? fokusSektor(String id, double pisah) {
    final a = _arah[id];
    return a == null ? null : a * (jarakFokusSektor + pisah * 170);
  }

  /// Posisi dunia [s] pada hari ke-[k]; null bila tidak punya data hari itu
  /// (tidak digambar).
  Vec3? posisiSaham(OrbitSnapshot d, OrbitSaham s, int k, double pisah) {
    final r = jarakDariMa20(s.pada(k)?.vsMa20Pct);
    final arah = _arah[idSektorEfektif(d, s)];
    if (r == null || arah == null) return null;
    return posisiPlanet(
      kode: s.kode,
      arahSektorSatuan: arah,
      radius: r,
      pisah: pisah,
    );
  }
}
