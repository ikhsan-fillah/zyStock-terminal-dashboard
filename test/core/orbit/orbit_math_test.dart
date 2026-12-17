import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/orbit/orbit_math.dart';

void main() {
  group('proyeksi (vektor emas)', () {
    const polos = KameraOrbit(yaw: 0, pitch: 0);

    test('yaw 0 dan pitch 0: (100,0,0) -> X = cx + 100, sc 1', () {
      final t = proyeksi(const Vec3(100, 0, 0), polos, 720, 430);
      expect(t.x, closeTo(820, 1e-9));
      expect(t.y, closeTo(430, 1e-9));
      expect(t.sc, 1);
      expect(t.z2, 0);
    });

    test('zoom mengalikan: zoom 2 -> X = cx + 200', () {
      final t = proyeksi(const Vec3(100, 0, 0), polos.salin(zoom: 2), 720, 430);
      expect(t.x, closeTo(920, 1e-9));
    });

    test('titik di depan (z=+500) membesar: sc = 1000 / 500', () {
      final t = proyeksi(const Vec3(100, 0, 500), polos, 0, 0);
      expect(t.sc, closeTo(2, 1e-12));
      expect(t.x, closeTo(200, 1e-9));
      expect(t.z2, 500);
    });

    test('yaw 90 derajat memutar x ke kedalaman', () {
      final t = proyeksi(
        const Vec3(100, 0, 0),
        const KameraOrbit(yaw: math.pi / 2, pitch: 0),
        0,
        0,
      );
      expect(t.x, closeTo(0, 1e-9));
      expect(t.z2, closeTo(-100, 1e-9));
    });

    test('fokus digeser: titik di fokus jatuh di pusat layar', () {
      final k = polos.salin(fokus: const Vec3(50, 20, 10));
      final t = proyeksi(const Vec3(50, 20, 10), k, 720, 430);
      expect((t.x, t.y), (720, 430));
    });

    test('kedalaman: 0,45 (jauh) sampai 1 (dekat), dijepit', () {
      const jauh = TitikLayar(x: 0, y: 0, z2: -900, sc: 1);
      const dekat = TitikLayar(x: 0, y: 0, z2: 900, sc: 1);
      const tengah = TitikLayar(x: 0, y: 0, z2: 0, sc: 1);
      expect(jauh.kedalaman, closeTo(0.45, 1e-12));
      expect(dekat.kedalaman, closeTo(1, 1e-12));
      expect(tengah.kedalaman, closeTo(0.45 + 0.55 * 0.5, 1e-12));
    });

    test('pitch dan zoom terkunci', () {
      final k = const KameraOrbit().salin(pitch: 9, zoom: 99);
      expect(k.pitch, pitchMaks);
      expect(k.zoom, zoomMaks);
      final b = const KameraOrbit().salin(pitch: -9, zoom: 0);
      expect(b.pitch, -pitchMaks);
      expect(b.zoom, zoomMin);
    });
  });

  group('jarak dari matahari', () {
    test('R(0) = 125, R(15) = 305, R(30) = 305 (dipotong)', () {
      expect(jarakDariMa20(0), 125);
      expect(jarakDariMa20(15), closeTo(305, 1e-9));
      expect(jarakDariMa20(30), closeTo(305, 1e-9));
    });

    test('memakai nilai mutlak: -5 sama dengan +5', () {
      expect(jarakDariMa20(-5), jarakDariMa20(5));
      expect(jarakDariMa20(5)!, closeTo(208.4, 0.1));
      expect(jarakDariMa20(10)!, closeTo(260.5, 0.2));
    });

    test('tidak ada data: null, bukan 125', () {
      expect(jarakDariMa20(null), isNull);
      expect(jarakDariMa20(double.nan), isNull);
    });
  });

  group('posisi planet', () {
    test('FNV-1a: nilai acuan', () {
      expect(fnv1a('a'), 0xe40c292c);
      expect(fnv1a(''), 0x811c9dc5);
    });

    test('jitter deterministik dan berupa vektor satuan dalam kerucut', () {
      final arah = arahSektor(3, 11);
      final a = jitterArah('BBCA', arah);
      final b = jitterArah('BBCA', arah);
      expect(a, b);
      expect(a.panjang, closeTo(1, 1e-9));
      final sudut = math.acos(a.titik(arah.satuan).clamp(-1.0, 1.0));
      expect(sudut, lessThanOrEqualTo(0.52 + 1e-9));
      expect(jitterArah('BBRI', arah), isNot(a));
    });

    test('arah sektor: satuan, semuanya berbeda', () {
      final semua = [for (var i = 0; i < 11; i++) arahSektor(i, 11)];
      for (final a in semua) {
        expect(a.panjang, closeTo(1, 1e-9));
      }
      expect(semua.toSet(), hasLength(11));
      // y pertama = 1 - 2 * 0,5 / 11.
      expect(semua.first.y, closeTo(1 - 1 / 11, 1e-12));
    });

    test('posisi: jd * R + arah * pisah * 170', () {
      final arah = arahSektor(0, 11);
      final tanpa = posisiPlanet(
        kode: 'BBCA',
        arahSektorSatuan: arah,
        radius: 200,
      );
      expect(tanpa.panjang, closeTo(200, 1e-9));
      final pisah = posisiPlanet(
        kode: 'BBCA',
        arahSektorSatuan: arah,
        radius: 200,
        pisah: 1,
      );
      final selisih = pisah - tanpa;
      expect(selisih.x, closeTo(arah.x * 170, 1e-9));
      expect(selisih.y, closeTo(arah.y * 170, 1e-9));
    });
  });

  group('ukuran dan gerak', () {
    test('diameter planet: tanpa volume 4, dipotong di 12', () {
      expect(diameterPlanet(volRasio: 0, sc: 1, zoom: 1), 4);
      expect(diameterPlanet(volRasio: null, sc: 1, zoom: 1), 4);
      expect(diameterPlanet(volRasio: 1, sc: 1, zoom: 1), 7);
      expect(diameterPlanet(volRasio: 10, sc: 1, zoom: 1), 12);
      // zoom di atas 1,35 tidak membesarkan lagi.
      expect(
        diameterPlanet(volRasio: 10, sc: 1, zoom: 2.6),
        diameterPlanet(volRasio: 10, sc: 1, zoom: 1.35),
      );
    });

    test('diameter matahari 132, dipotong di zoom 1,25', () {
      expect(diameterMatahari(1), 132);
      expect(diameterMatahari(2), 132 * 1.25);
    });

    test('besaran ubah: |ubah|/4 dipotong di 1; null = 0', () {
      expect(besaranUbah(2), 0.5);
      expect(besaranUbah(-8), 1);
      expect(besaranUbah(null), 0);
    });

    test('lerp berbasis dt: tau 0,23 -> sekitar 63% dalam satu tau', () {
      expect(lerpWaktu(0, 100, 0.23, 0.23), closeTo(63.2, 0.1));
      expect(lerpWaktu(5, 5, 1, 0.23), 5);
      // Dua langkah dt/2 sama dengan satu langkah dt.
      final a = lerpWaktu(lerpWaktu(0, 1, 0.1, 0.23), 1, 0.1, 0.23);
      expect(a, closeTo(lerpWaktu(0, 1, 0.2, 0.23), 1e-12));
    });
  });
}
