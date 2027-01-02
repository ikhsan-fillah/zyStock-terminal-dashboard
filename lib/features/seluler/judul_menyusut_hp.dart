/// Kode saham besar di Detail yang menyusut ke kepala saat digulir (JS1
/// sampai JS6). Digambar di atas halaman; tempatnya di alur halaman dikosongkan
/// oleh `KepalaSaham`.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/idx/kode_saham.dart';
import '../../core/seluler/judul_menyusut.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';

/// Kunci teks judul.
const Key kunciJudulMenyusut = Key('judul-menyusut');

/// Ukuran huruf judul besar.
const double _ukuranPenuh = 92;

/// JS4: di atas 130% ukuran awal judul tidak ikut membesar.
const double _skalaTeksMaks = 1.3;

TextStyle _gaya(double ukuran) => HurufSeluler.judul(ukuran, tinggi: 1);

/// Ukuran huruf dan tinggi judul [kode] supaya muat di lebar layar (JS4).
({double ukuran, double tinggi, double lebar, TextScaler skala}) ukurJudul(
  BuildContext context,
  String kode,
) {
  final media = MediaQuery.of(context);
  final skala = media.textScaler.clamp(maxScaleFactor: _skalaTeksMaks);
  final ruang =
      media.size.width -
      media.padding.horizontal -
      judulAwalX -
      BentukSeluler.tepi;
  final pelukis = TextPainter(
    text: TextSpan(text: labelKode(kode), style: _gaya(_ukuranPenuh)),
    textScaler: skala,
    textDirection: Directionality.of(context),
    maxLines: 1,
  )..layout();
  final lebar = pelukis.width;
  pelukis.dispose();
  final ukuran = lebar > ruang ? _ukuranPenuh * ruang / lebar : _ukuranPenuh;
  return (
    ukuran: ukuran,
    tinggi: skala.scale(ukuran),
    lebar: lebar > ruang ? ruang : lebar,
    skala: skala,
  );
}

/// Judul yang posisinya mengikuti [pengendali].
class JudulMenyusut extends StatelessWidget {
  /// Membuat judul.
  const JudulMenyusut({
    required this.kode,
    required this.pengendali,
    required this.awalY,
    required this.diam,
    this.geser,
    super.key,
  });

  /// Kode saham atau IHSG.
  final String kode;

  /// Gulir halaman Detail.
  final ScrollController pengendali;

  /// Posisi tegak judul saat belum digulir, menurut tata letak.
  final ValueListenable<double> awalY;

  /// Versi diam (GD6).
  final bool diam;

  /// Geser mendatar saat jari menarik kepala ke saham lain (KM8).
  final ValueListenable<double>? geser;

  @override
  Widget build(BuildContext context) {
    final ukur = ukurJudul(context, kode);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: Listenable.merge([pengendali, awalY, ?geser]),
        builder: (context, child) {
          final posisi = pengendali.positions.lastOrNull;
          final gulir = posisi != null && posisi.hasPixels
              ? posisi.pixels
              : 0.0;
          final k = judulMenyusut(gulir, diam: diam, y0: awalY.value);
          return Transform.translate(
            offset: Offset(k.x + (geser?.value ?? 0), k.y),
            child: Transform.scale(
              scale: k.skala,
              alignment: Alignment.topLeft,
              child: child,
            ),
          );
        },
        // GD9: hanya transform yang berubah per frame.
        child: RepaintBoundary(
          // JS6: satu judul saja.
          child: Semantics(
            header: true,
            child: Text(
              labelKode(kode),
              key: kunciJudulMenyusut,
              maxLines: 1,
              softWrap: false,
              textScaler: ukur.skala,
              style: _gaya(ukur.ukuran),
            ),
          ),
        ),
      ),
    );
  }
}
