import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/orbit/orbit_math.dart';
import 'package:zystock/features/orbit/orbit_gerak.dart';

void main() {
  test('putar otomatis: 0,0875 rad/detik, berbasis dt', () {
    final g = OrbitGerak();
    final awal = g.kamera.yaw;
    g.langkah(2);
    expect(g.kamera.yaw - awal, closeTo(0.175, 1e-12));
    // Dua langkah 1 detik sama dengan satu langkah 2 detik.
    final h = OrbitGerak()
      ..langkah(1)
      ..langkah(1);
    expect(h.kamera.yaw, closeTo(g.kamera.yaw, 1e-12));
  });

  test('menyeret: yaw0 + dx*0,008, pitch dijepit; auto berhenti sementara', () {
    final g = OrbitGerak();
    g.mulaiSeret();
    g.seretKe(100, 50);
    expect(g.kamera.yaw, closeTo(yawAwal + 0.8, 1e-12));
    expect(g.kamera.pitch, closeTo(pitchAwal + 0.4, 1e-12));
    g.seretKe(0, 10000);
    expect(g.kamera.pitch, pitchMaks);
    g.seretKe(0, -10000);
    expect(g.kamera.pitch, -pitchMaks);
    final y = g.kamera.yaw;
    g.langkah(1); // menyeret: tidak berputar sendiri
    expect(g.kamera.yaw, y);
    g.akhiriSeret();
    g.langkah(1);
    expect(g.kamera.yaw, greaterThan(y));
  });

  test('roda: 1,08 per notch dan zoom terkunci 0,6 sampai 2,6', () {
    final g = OrbitGerak();
    g.roda(masuk: true);
    expect(g.kamera.zoom, closeTo(1.08, 1e-12));
    g.roda(masuk: false);
    expect(g.kamera.zoom, closeTo(1, 1e-12));
    for (var i = 0; i < 100; i++) {
      g.roda(masuk: true);
    }
    expect(g.kamera.zoom, zoomMaks);
    for (var i = 0; i < 200; i++) {
      g.roda(masuk: false);
    }
    expect(g.kamera.zoom, zoomMin);
  });

  test('terbang selesai kira-kira 1 detik dan mematikan auto', () {
    final g = OrbitGerak();
    g.terbangKe(const Vec3(200, -50, 100), 1.6);
    expect(g.auto, isFalse);
    var t = 0.0;
    while (g.terbang && t < 5) {
      g.langkah(1 / 60);
      t += 1 / 60;
    }
    expect(t, inInclusiveRange(0.7, 1.6));
    expect(g.kamera.fokus, const Vec3(200, -50, 100));
    expect(g.kamera.zoom, 1.6);
  });

  test('menyeret atau scroll membatalkan terbang yang berjalan', () {
    final g = OrbitGerak();
    g.terbangKe(const Vec3(300, 0, 0), 2);
    g.langkah(0.1);
    g.mulaiSeret();
    expect(g.terbang, isFalse);
    g.akhiriSeret();
    g.terbangKe(const Vec3(300, 0, 0), 2);
    g.roda(masuk: true);
    expect(g.terbang, isFalse);
  });

  test('putar tombol mematikan auto; miring dijepit', () {
    final g = OrbitGerak();
    g.putar(0.3);
    expect(g.auto, isFalse);
    g.miring(10);
    expect(g.kamera.pitch, pitchMaks);
  });

  test('pisahkan: menuju 1 dengan tau 0,265 lalu berhenti; bisa balik', () {
    final g = OrbitGerak(auto: false);
    g.setPisah(true);
    expect(g.bergerak, isTrue);
    for (var i = 0; i < 600; i++) {
      g.langkah(1 / 60);
    }
    expect(g.pisah, 1);
    expect(g.bergerak, isFalse);
    g.setPisah(false);
    for (var i = 0; i < 600; i++) {
      g.langkah(1 / 60);
    }
    expect(g.pisah, 0);
  });

  test('kurangi gerak: pisah dan terbang langsung, tanpa putar sendiri', () {
    final g = OrbitGerak()..kurangiGerak = true;
    g.setPisah(true);
    expect(g.pisah, 1);
    g.terbangKe(const Vec3(10, 10, 10), 2);
    expect(g.terbang, isFalse);
    expect(g.kamera.zoom, 2);
    final y = g.kamera.yaw;
    g.auto = true;
    g.langkah(5);
    expect(g.kamera.yaw, y);
    expect(g.bergerak, isFalse);
  });

  test('atur ulang: yaw 0,6; pitch 0,35; zoom 1; fokus 0; pisah mati', () {
    final g = OrbitGerak();
    g.putar(1);
    g.zoomKali(2);
    g.setPisah(true);
    g.langkah(1);
    g.aturUlang();
    expect(g.kamera.yaw, yawAwal);
    expect(g.kamera.pitch, pitchAwal);
    expect(g.kamera.zoom, 1);
    expect(g.kamera.fokus, Vec3.nol);
    expect(g.pisah, 0);
    expect(g.pisahTarget, isFalse);
  });
}
