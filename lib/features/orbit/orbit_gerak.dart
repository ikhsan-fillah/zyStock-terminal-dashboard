import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/orbit/orbit_math.dart';

/// Gerak kamera Orbit (T5, T6): putar otomatis, terbang, pisahkan, seret, dan
/// zoom. Hanya memperbarui nilai kamera; tidak membangun ulang pohon widget:
/// painter mendengarkan objek ini lewat `repaint:`. Berbasis dt, jadi tidak
/// bergantung frame rate. Tidak ada Flutter selain [ChangeNotifier].
class OrbitGerak extends ChangeNotifier {
  /// Membuat gerak pada keadaan awal (yaw 0,6, pitch 0,35, zoom 1, fokus 0).
  OrbitGerak({this.auto = true});

  /// Kecepatan putar otomatis (rad/detik, sekitar 5 derajat/detik).
  static const double kecepatanPutar = 0.0875;

  /// Konstanta waktu terbang (detik).
  static const double tauTerbang = 0.23;

  /// Konstanta waktu pisahkan (detik).
  static const double tauPisah = 0.265;

  KameraOrbit _kamera = const KameraOrbit();
  double _pisah = 0;
  bool _pisahTarget = false;
  Vec3? _fokusTarget;
  double? _zoomTarget;
  bool _menyeret = false;
  double _yawAwalSeret = 0;
  double _pitchAwalSeret = 0;

  /// Putar otomatis menyala.
  bool auto;

  /// Waktu berjalan (detik) untuk aliran benang dan denyut matahari. Tidak
  /// bertambah saat [kurangiGerak].
  double waktu = 0;

  /// Gerak dikurangi (reduce-motion): terbang dan pisahkan langsung, tanpa
  /// putar otomatis.
  bool kurangiGerak = false;

  /// Kamera sekarang.
  KameraOrbit get kamera => _kamera;

  /// Nilai pemisahan sektor sekarang (0 sampai 1), dianimasikan.
  double get pisah => _pisah;

  /// Target pemisahan (tombol "Pisahkan").
  bool get pisahTarget => _pisahTarget;

  /// Apakah sedang terbang.
  bool get terbang => _fokusTarget != null || _zoomTarget != null;

  /// Apakah sedang menyeret.
  bool get menyeret => _menyeret;

  /// Mengatur ulang ke keadaan awal (yaw 0,6; pitch 0,35; zoom 1; fokus 0;
  /// pisah mati). Tidak menyentuh [auto].
  void aturUlang() {
    _kamera = const KameraOrbit();
    _fokusTarget = null;
    _zoomTarget = null;
    _pisahTarget = false;
    _pisah = 0;
    notifyListeners();
  }

  /// Terbang ke [fokus] dengan [zoom]; mematikan putar otomatis. Dengan
  /// [kurangiGerak] langsung sampai.
  void terbangKe(Vec3 fokus, double zoom) {
    auto = false;
    final z = zoom.clamp(zoomMin, zoomMaks).toDouble();
    if (kurangiGerak) {
      _kamera = _kamera.salin(fokus: fokus, zoom: z);
      _fokusTarget = null;
      _zoomTarget = null;
    } else {
      _fokusTarget = fokus;
      _zoomTarget = z;
    }
    notifyListeners();
  }

  /// Membatalkan terbang yang sedang berjalan.
  void batalTerbang() {
    _fokusTarget = null;
    _zoomTarget = null;
  }

  /// Memulai seret: mengingat sudut awal dan membatalkan terbang.
  void mulaiSeret() {
    _menyeret = true;
    _yawAwalSeret = _kamera.yaw;
    _pitchAwalSeret = _kamera.pitch;
    batalTerbang();
  }

  /// Seret sejauh ([dx], [dy]) piksel dari titik awal: yaw = yaw0 + dx*0,008,
  /// pitch = pitch0 + dy*0,008 (dijepit).
  void seretKe(double dx, double dy) {
    _kamera = _kamera.salin(
      yaw: _yawAwalSeret + dx * 0.008,
      pitch: _pitchAwalSeret + dy * 0.008,
    );
    notifyListeners();
  }

  /// Selesai menyeret.
  void akhiriSeret() => _menyeret = false;

  /// Zoom dikali [faktor] (dijepit); membatalkan terbang.
  void zoomKali(double faktor) {
    batalTerbang();
    _kamera = _kamera.salin(zoom: _kamera.zoom * faktor);
    notifyListeners();
  }

  /// Satu notch roda: 1,08 per langkah ke arah [naik] (zoom masuk).
  void roda({required bool masuk}) => zoomKali(masuk ? 1.08 : 1 / 1.08);

  /// Putar yaw sebesar [radian] dan mematikan putar otomatis.
  void putar(double radian) {
    auto = false;
    _kamera = _kamera.salin(yaw: _kamera.yaw + radian);
    notifyListeners();
  }

  /// Miring sebesar [radian] (dijepit).
  void miring(double radian) {
    _kamera = _kamera.salin(pitch: _kamera.pitch + radian);
    notifyListeners();
  }

  /// Mengatur target pemisahan sektor. Dengan [kurangiGerak] langsung.
  void setPisah(bool nyala) {
    _pisahTarget = nyala;
    if (kurangiGerak) _pisah = nyala ? 1 : 0;
    notifyListeners();
  }

  /// Memajukan animasi sebesar [dt] detik. Mengembalikan true bila ada yang
  /// berubah (dan memberi tahu pendengar).
  bool langkah(double dt) {
    if (dt <= 0) return false;
    var berubah = false;
    if (!kurangiGerak) {
      waktu += dt;
      berubah = true; // aliran benang dan denyut matahari
    }
    // Putar otomatis hanya saat tidak menyeret dan tidak terbang.
    if (auto && !kurangiGerak && !_menyeret && !terbang) {
      _kamera = _kamera.salin(yaw: _kamera.yaw + kecepatanPutar * dt);
      berubah = true;
    }
    if (terbang && !_menyeret) {
      var fokus = _kamera.fokus;
      var zoom = _kamera.zoom;
      final ft = _fokusTarget;
      final zt = _zoomTarget;
      if (ft != null) {
        fokus = Vec3(
          lerpWaktu(fokus.x, ft.x, dt, tauTerbang),
          lerpWaktu(fokus.y, ft.y, dt, tauTerbang),
          lerpWaktu(fokus.z, ft.z, dt, tauTerbang),
        );
      }
      if (zt != null) zoom = lerpWaktu(zoom, zt, dt, tauTerbang);
      final dekatFokus = ft == null || (fokus - ft).panjang < 0.6;
      final dekatZoom = zt == null || (zoom - zt).abs() < 0.005;
      if (dekatFokus && dekatZoom) {
        fokus = ft ?? fokus;
        zoom = zt ?? zoom;
        _fokusTarget = null;
        _zoomTarget = null;
      }
      _kamera = _kamera.salin(fokus: fokus, zoom: zoom);
      berubah = true;
    }
    final targetPisah = _pisahTarget ? 1.0 : 0.0;
    if (_pisah != targetPisah) {
      _pisah = lerpWaktu(_pisah, targetPisah, dt, tauPisah);
      if ((_pisah - targetPisah).abs() < 0.002) _pisah = targetPisah;
      berubah = true;
    }
    if (berubah) notifyListeners();
    return berubah;
  }

  /// Apakah ada yang masih bergerak (untuk menghentikan Ticker saat diam).
  bool get bergerak =>
      !kurangiGerak || terbang || _pisah != (_pisahTarget ? 1.0 : 0.0);

  /// Normalisasi yaw ke (-pi, pi] supaya tidak membesar tanpa batas.
  double get yawNormal =>
      math.atan2(math.sin(_kamera.yaw), math.cos(_kamera.yaw));
}
