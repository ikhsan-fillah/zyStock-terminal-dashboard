/// Komponen dasar app HP: kartu, tombol, tag, dan tag status data.
///
/// Semua tinggi berupa MINIMUM, bukan tetap, supaya teks sistem besar tidak
/// terpotong.
library;

import 'package:flutter/material.dart';

import '../../core/status/freshness_status.dart';
import 'bentuk_seluler.dart';
import 'huruf_seluler.dart';
import 'ikon_seluler.dart';
import 'warna_seluler.dart';

/// Kartu permukaan.
class KartuSeluler extends StatelessWidget {
  /// Membuat kartu.
  const KartuSeluler({
    required this.child,
    this.warna = WarnaSeluler.permukaan,
    this.radius = BentukSeluler.radiusKartu,
    this.isi = const EdgeInsets.all(20),
    super.key,
  });

  /// Isi.
  final Widget child;

  /// Warna latar.
  final Color warna;

  /// Radius sudut.
  final double radius;

  /// Jarak dalam.
  final EdgeInsets isi;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: isi,
    decoration: BoxDecoration(
      color: warna,
      borderRadius: BorderRadius.circular(radius),
    ),
    child: child,
  );
}

/// Tombol bulat 48 x 48 berisi satu ikon, berlabel untuk pembaca layar.
class TombolBulat extends StatelessWidget {
  /// Membuat tombol.
  const TombolBulat({
    required this.ikon,
    required this.label,
    required this.onTekan,
    this.latar = WarnaSeluler.permukaan,
    super.key,
  });

  /// Warna lingkaran (ganti bila induknya sewarna).
  final Color latar;

  /// Ikon.
  final JenisIkon ikon;

  /// Nama tombol untuk pembaca layar dan tooltip.
  final String label;

  /// Aksi.
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTekan,
    child: Material(
      color: latar,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTekan,
        child: SizedBox.square(
          dimension: BentukSeluler.sentuhMinimum,
          child: Center(child: IkonSeluler(ikon, warna: WarnaSeluler.teks)),
        ),
      ),
    ),
  );
}

/// Tombol pil. Utama berlatar lavender; [latar] dan [teks] bisa diganti
/// (mis. tombol gelap di spanduk kunyit).
class TombolPil extends StatelessWidget {
  /// Membuat tombol. [onTekan] null berarti nonaktif.
  const TombolPil({
    required this.label,
    required this.onTekan,
    this.ikon,
    this.latar = WarnaSeluler.lavender,
    this.teks = WarnaSeluler.dasar,
    this.tinggi = 52,
    this.lebarPenuh = false,
    super.key,
  });

  /// Tulisan tombol.
  final String label;

  /// Aksi.
  final VoidCallback? onTekan;

  /// Ikon di depan tulisan.
  final JenisIkon? ikon;

  /// Warna latar.
  final Color latar;

  /// Warna tulisan.
  final Color teks;

  /// Tinggi minimum.
  final double tinggi;

  /// Apakah selebar induk.
  final bool lebarPenuh;

  @override
  Widget build(BuildContext context) {
    final aktif = onTekan != null;
    return Semantics(
      container: true,
      button: true,
      enabled: aktif,
      label: label,
      excludeSemantics: true,
      onTap: onTekan,
      child: Opacity(
        opacity: aktif ? 1 : 0.55,
        child: Material(
          color: latar,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTekan,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: tinggi,
                minWidth: lebarPenuh ? double.infinity : 0,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisSize: lebarPenuh
                      ? MainAxisSize.max
                      : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (ikon != null) ...[
                      IkonSeluler(ikon!, ukuran: 18, warna: teks),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: HurufSeluler.isi(
                          17,
                          berat: FontWeight.w800,
                          warna: teks,
                          tinggi: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pil kecil berisi teks (dan bentuk opsional).
class TagSeluler extends StatelessWidget {
  /// Membuat tag.
  const TagSeluler(
    this.teks, {
    this.latar = WarnaSeluler.permukaan2,
    this.warna = WarnaSeluler.teks2,
    this.garis,
    this.depan,
    this.lebarPenuh = false,
    super.key,
  });

  /// Apakah selebar induk dengan isi di tengah (sel tabel).
  final bool lebarPenuh;

  /// Tulisan.
  final String teks;

  /// Warna latar.
  final Color latar;

  /// Warna tulisan.
  final Color warna;

  /// Warna garis tepi (tanpa garis bila null).
  final Color? garis;

  /// Bentuk di depan tulisan.
  final Widget? depan;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 28),
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
    decoration: ShapeDecoration(
      color: latar,
      shape: StadiumBorder(
        side: garis == null
            ? BorderSide.none
            : BorderSide(color: garis!, width: 1.5),
      ),
    ),
    child: Row(
      mainAxisSize: lebarPenuh ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (depan != null) ...[depan!, const SizedBox(width: 5)],
        Flexible(
          child: Text(
            teks,
            style: HurufSeluler.isi(
              13,
              berat: FontWeight.w700,
              warna: warna,
              tinggi: 1.2,
            ),
          ),
        ),
      ],
    ),
  );
}

/// Nama status untuk HP (desain tanpa huruf kapital).
String namaStatus(FreshnessStatus status) => switch (status) {
  FreshnessStatus.segar => 'Segar',
  FreshnessStatus.sebagian => 'Sebagian',
  FreshnessStatus.basi => 'Basi',
  FreshnessStatus.kosong => 'Kosong',
  FreshnessStatus.dimatikan => 'Dimatikan',
};

/// Bentuk status: ● segar, ◐ sebagian, ◔ basi, ○ kosong, ⊘ dimatikan.
/// ⊘ hanya di HP (PUTUSAN 7 Des 2026); getter `ikon` yang dipakai desktop
/// tetap ○.
class BentukStatus extends StatelessWidget {
  /// Membuat bentuk.
  const BentukStatus(this.status, {required this.warna, super.key});

  /// Status.
  final FreshnessStatus status;

  /// Warna.
  final Color warna;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: const Size.square(12),
      painter: _PelukisStatus(status, warna),
    ),
  );
}

class _PelukisStatus extends CustomPainter {
  const _PelukisStatus(this.status, this.warna);

  final FreshnessStatus status;
  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 16, size.height / 16);
    const pusat = Offset(8, 8);
    final isi = Paint()..color = warna;
    final garis = Paint()
      ..color = warna
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    if (status == FreshnessStatus.segar) {
      canvas.drawCircle(pusat, 6, isi);
      return;
    }
    canvas.drawCircle(pusat, 5.6, garis);
    final lingkaran = Rect.fromCircle(center: pusat, radius: 5.6);
    const atas = -1.5707963267948966; // -90 derajat
    switch (status) {
      case FreshnessStatus.sebagian:
        canvas.drawArc(lingkaran, atas, 3.141592653589793, true, isi);
      case FreshnessStatus.basi:
        canvas.drawArc(lingkaran, atas, 1.5707963267948966, true, isi);
      case FreshnessStatus.dimatikan:
        // Garis miring "/" dari tepi ke tepi lingkaran: cos 45° x jari-jari.
        const d = 5.6 * 0.7071067811865476;
        canvas.drawLine(
          pusat + const Offset(-d, d),
          pusat + const Offset(d, -d),
          garis,
        );
      case FreshnessStatus.segar || FreshnessStatus.kosong:
        break;
    }
  }

  @override
  bool shouldRepaint(_PelukisStatus lama) =>
      lama.status != status || lama.warna != warna;
}

/// Tag status data: bentuk dan nama status, dengan keterangan opsional
/// ("Basi, data 4 Des").
class TagStatus extends StatelessWidget {
  /// Membuat tag. [diAtasLavender] memakai pil gelap seperti di blok hero.
  const TagStatus(
    this.status, {
    this.keterangan,
    this.diAtasLavender = false,
    super.key,
  });

  /// Status.
  final FreshnessStatus status;

  /// Teks tambahan sesudah nama status.
  final String? keterangan;

  /// Apakah di atas latar lavender.
  final bool diAtasLavender;

  @override
  Widget build(BuildContext context) {
    final (latar, warna, warnaBentuk) = switch (status) {
      FreshnessStatus.segar => (
        WarnaSeluler.naikTipis,
        WarnaSeluler.naik,
        WarnaSeluler.naik,
      ),
      FreshnessStatus.sebagian => (
        WarnaSeluler.kunyitTipis,
        WarnaSeluler.kunyit,
        WarnaSeluler.kunyit,
      ),
      FreshnessStatus.basi => (
        WarnaSeluler.kunyit,
        WarnaSeluler.dasar,
        WarnaSeluler.dasar,
      ),
      FreshnessStatus.kosong || FreshnessStatus.dimatikan => (
        WarnaSeluler.permukaan2,
        WarnaSeluler.teks2,
        WarnaSeluler.teks2,
      ),
    };
    final diHero = diAtasLavender && status != FreshnessStatus.basi;
    final nama = namaStatus(status);
    return TagSeluler(
      keterangan == null ? nama : '$nama, $keterangan',
      latar: diHero ? WarnaSeluler.dasar : latar,
      warna: diHero ? WarnaSeluler.teks : warna,
      depan: BentukStatus(status, warna: warnaBentuk),
    );
  }
}

/// Pilihan segmen berbentuk pil: satu aktif, selebar induk.
class SegmenSeluler<T> extends StatelessWidget {
  /// Membuat segmen.
  const SegmenSeluler({
    required this.pilihan,
    required this.nilai,
    required this.label,
    required this.onPilih,
    this.semantik,
    this.latar = WarnaSeluler.permukaan,
    this.tersedia,
    super.key,
  });

  /// Pilihan yang bisa ditekan; null berarti semua.
  final bool Function(T)? tersedia;

  /// Isi segmen.
  final List<T> pilihan;

  /// Yang aktif.
  final T nilai;

  /// Tulisan tiap pilihan.
  final String Function(T) label;

  /// Nama untuk pembaca layar; bawaan [label].
  final String Function(T)? semantik;

  /// Dipanggil saat dipilih.
  final ValueChanged<T> onPilih;

  /// Warna wadah (ganti bila induknya sewarna).
  final Color latar;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, batas) {
      // Teks besar: bila ada kata yang tidak muat dan akan patah di tengah,
      // pilihan disusun ke bawah.
      final tegak = !_muat(context, (batas.maxWidth - 10) / pilihan.length);
      return Container(
        padding: const EdgeInsets.all(5),
        decoration: ShapeDecoration(
          color: latar,
          shape: tegak
              ? RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    BentukSeluler.radiusKartu,
                  ),
                )
              : const StadiumBorder(),
        ),
        child: tegak
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final p in pilihan) _butir(p)],
              )
            : Row(
                children: [for (final p in pilihan) Expanded(child: _butir(p))],
              ),
      );
    },
  );

  TextStyle _gaya(Color warna) =>
      HurufSeluler.isi(15, berat: FontWeight.w700, warna: warna);

  /// Apakah tiap kata muat selebar [lebar].
  bool _muat(BuildContext context, double lebar) {
    if (!lebar.isFinite) return true;
    final pelukis = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    );
    try {
      for (final p in pilihan) {
        for (final kata in label(p).split(' ')) {
          pelukis
            ..text = TextSpan(text: kata, style: _gaya(WarnaSeluler.teks))
            ..layout();
          if (pelukis.width > lebar) return false;
        }
      }
      return true;
    } finally {
      pelukis.dispose();
    }
  }

  Widget _butir(T p) => Semantics(
    container: true,
    button: true,
    enabled: tersedia?.call(p) ?? true,
    selected: p == nilai,
    label: (semantik ?? label)(p),
    excludeSemantics: true,
    onTap: (tersedia?.call(p) ?? true) ? () => onPilih(p) : null,
    child: Material(
      color: p == nilai ? WarnaSeluler.teks : Colors.transparent,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: (tersedia?.call(p) ?? true) ? () => onPilih(p) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: BentukSeluler.sentuhMinimum,
          ),
          child: Center(
            heightFactor: 1,
            child: Text(
              label(p),
              style: HurufSeluler.isi(
                15,
                berat: FontWeight.w700,
                warna: p == nilai
                    ? WarnaSeluler.dasar
                    : (tersedia?.call(p) ?? true)
                    ? WarnaSeluler.teks2
                    : WarnaSeluler.teks3.withValues(alpha: 0.5),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Chip pil pilihan (artboard 3 dan 5): terpilih berlatar lavender.
class ChipPil extends StatelessWidget {
  /// Membuat chip.
  const ChipPil({
    required this.label,
    required this.terpilih,
    required this.onTekan,
    this.ikon,
    this.semantik,
    this.latar = WarnaSeluler.permukaan,
    this.latarTerpilih = WarnaSeluler.lavender,
    super.key,
  });

  /// Warna saat terpilih.
  final Color latarTerpilih;

  /// Tulisan chip.
  final String label;

  /// Apakah sedang dipilih.
  final bool terpilih;

  /// Aksi.
  final VoidCallback onTekan;

  /// Ikon di depan tulisan.
  final JenisIkon? ikon;

  /// Nama untuk pembaca layar; bawaan [label].
  final String? semantik;

  /// Warna saat tidak terpilih (ganti bila induknya sewarna).
  final Color latar;

  @override
  Widget build(BuildContext context) {
    final teks = terpilih ? WarnaSeluler.dasar : WarnaSeluler.teks2;
    return Semantics(
      container: true,
      button: true,
      selected: terpilih,
      label: semantik ?? label,
      excludeSemantics: true,
      onTap: onTekan,
      child: Material(
        color: terpilih ? latarTerpilih : latar,
        // Radius tetap, bukan StadiumBorder: pil setinggi 48 tampak sama, tetapi
        // chip yang melipat (teks besar) tidak terpotong lengkung.
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(BentukSeluler.sentuhMinimum / 2),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTekan,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: BentukSeluler.sentuhMinimum,
              minWidth: BentukSeluler.sentuhMinimum,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (ikon != null) ...[
                      IkonSeluler(ikon!, ukuran: 16, tebal: 2.6, warna: teks),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        style: HurufSeluler.isi(
                          15,
                          berat: FontWeight.w700,
                          warna: teks,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
