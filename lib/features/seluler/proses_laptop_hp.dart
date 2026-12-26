/// G12. Kartu progres analisa satu saham di laptop (artboard 26a; AL5, AL8,
/// AL10). Tahap dan waktu dibaca dari antrean, bukan diperkirakan.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/permintaan_laptop.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gerak_getar.dart';
import 'komponen_permintaan_hp.dart';

/// Isi satu langkah: judul kartu, judul langkah, keterangan, catatan bawah,
/// dan bacaan jalur HP ke laptop.
const List<
  ({String kartu, String langkah, String ket, String catatan, String ucap})
>
_tahap = [
  (
    kartu: 'Menunggu laptop',
    langkah: 'Antre',
    ket: 'laptop belum mengambil',
    catatan:
        'Nyalakan laptop dan buka zyStock. Permintaan hangus kalau tidak '
        'diambil dalam 12 jam.',
    ucap: 'HP menunggu laptop',
  ),
  (
    kartu: 'Mengambil data',
    langkah: 'Mengambil data',
    ket: 'harga, teknikal, ML, broker',
    catatan: 'Kamu boleh pindah halaman. Laptop tetap mengerjakan.',
    ucap: 'Laptop mengambil data',
  ),
  (
    kartu: 'Claude sedang menganalisa',
    langkah: 'Claude menganalisa',
    ket: 'arah, zona entry, SL, TP, keyakinan',
    catatan: 'Kamu boleh pindah halaman. Laptop tetap mengerjakan.',
    ucap: 'Claude menganalisa di laptop',
  ),
  (
    kartu: 'Memeriksa hasil',
    langkah: 'Memeriksa dan menyimpan',
    ket: 'tick IDX, urutan level',
    catatan: 'Hasil yang tidak lolos pemeriksaan tidak disimpan.',
    ucap: 'Laptop memeriksa hasil',
  ),
  (
    kartu: 'Selesai',
    langkah: 'Selesai',
    ket: 'analisa tampil di sini',
    catatan: 'Hasilnya tampil di bawah.',
    ucap: 'Hasil sudah sampai di HP',
  ),
];

/// Kartu lavender lima tahap untuk permintaan [p] pada [langkah] (0 antre
/// sampai 4 selesai).
class KartuProsesLaptop extends ConsumerStatefulWidget {
  /// Membuat kartu. [onBatal] null berarti tidak bisa dibatalkan.
  const KartuProsesLaptop(
    this.p, {
    required this.langkah,
    this.onBatal,
    super.key,
  });

  /// Permintaan.
  final PermintaanLaptop p;

  /// Langkah yang sedang dikerjakan.
  final int langkah;

  /// Membatalkan selagi antre.
  final VoidCallback? onBatal;

  @override
  ConsumerState<KartuProsesLaptop> createState() => _KartuProsesState();
}

class _KartuProsesState extends ConsumerState<KartuProsesLaptop>
    with TickerProviderStateMixin {
  /// Garis putus yang mengalir di jalur HP ke laptop.
  late final AnimationController _alir = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );

  /// Kedip segmen tahap yang sedang dikerjakan.
  late final AnimationController _degup = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  );

  @override
  void dispose() {
    _alir.dispose();
    _degup.dispose();
    super.dispose();
  }

  void _atur(AnimationController c, bool jalan, {bool bolakBalik = false}) {
    if (jalan && !c.isAnimating) {
      c.repeat(reverse: bolakBalik);
    } else if (!jalan && c.isAnimating) {
      c
        ..stop()
        ..value = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.langkah;
    final penuh = gerakPenuh(context, ref);
    // GD6: gerak dimatikan berarti gambar diam.
    _atur(_alir, penuh && k > 0 && k < 4);
    _atur(_degup, penuh && k < 4, bolakBalik: true);
    TextStyle gaya(double ukuran, [FontWeight berat = FontWeight.w700]) =>
        HurufSeluler.isi(ukuran, berat: berat, warna: WarnaSeluler.dasar);
    final t = _tahap[k];
    return Semantics(
      liveRegion: true,
      child: KartuSeluler(
        warna: WarnaSeluler.lavender,
        radius: BentukSeluler.radiusHero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text('Analisa baru ${widget.p.ticker}', style: gaya(15)),
                WaktuBerjalan(
                  widget.p.dibuat,
                  bangun: (w) => TagSeluler(
                    w,
                    latar: WarnaSeluler.dasar,
                    warna: WarnaSeluler.teks,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              t.kartu,
              style: HurufSeluler.judul(30, warna: WarnaSeluler.dasar),
            ),
            const SizedBox(height: 18),
            Semantics(
              label: t.ucap,
              image: true,
              child: SizedBox(
                height: 44,
                child: AnimatedBuilder(
                  animation: _alir,
                  builder: (_, _) => CustomPaint(
                    painter: _PelukisJalur(langkah: k, fase: _alir.value),
                    child: _Ujung(menunggu: k == 0),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Semantics(
              label: 'Tahap ${k + 1} dari ${_tahap.length}',
              child: AnimatedBuilder(
                animation: _degup,
                builder: (_, _) => Row(
                  children: [
                    for (var i = 0; i < _tahap.length; i++) ...[
                      if (i > 0) const SizedBox(width: 4),
                      Expanded(
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(99),
                            color: WarnaSeluler.dasar.withValues(
                              alpha: i < k
                                  ? 1
                                  : i == k
                                  ? 1 - 0.65 * _degup.value
                                  : 0.2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            for (var i = 0; i < _tahap.length; i++)
              _Langkah(i, kini: k, gaya: gaya),
            const SizedBox(height: 4),
            Text(t.catatan, style: gaya(14, FontWeight.w600)),
            if (widget.onBatal != null) ...[
              const SizedBox(height: 18),
              TombolPil(
                label: 'Batalkan',
                latar: WarnaSeluler.dasar,
                teks: WarnaSeluler.lavender,
                lebarPenuh: true,
                onTekan: widget.onBatal,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Lingkaran HP dan laptop di kedua ujung jalur.
class _Ujung extends StatelessWidget {
  const _Ujung({required this.menunggu});

  /// Laptop belum mengambil: lingkarannya kosong.
  final bool menunggu;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      _bulat(JenisIkon.ponsel, isi: true),
      _bulat(JenisIkon.laptop, isi: !menunggu),
    ],
  );

  Widget _bulat(JenisIkon ikon, {required bool isi}) => Container(
    width: 44,
    height: 44,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: isi ? WarnaSeluler.dasar : null,
      border: Border.all(color: WarnaSeluler.dasar, width: 2),
    ),
    child: IkonSeluler(
      ikon,
      ukuran: 24,
      warna: isi ? WarnaSeluler.lavender : WarnaSeluler.dasar,
    ),
  );
}

/// Titik-titik jalur dan titik yang mengalir: ke laptop saat mengerjakan,
/// kembali ke HP saat hasilnya pulang.
class _PelukisJalur extends CustomPainter {
  const _PelukisJalur({required this.langkah, required this.fase});

  final int langkah;
  final double fase;

  @override
  void paint(Canvas canvas, Size size) {
    const awal = 50.0, langkahTitik = 11.0;
    final akhir = size.width - 50;
    final y = size.height / 2;
    final samar = Paint()..color = WarnaSeluler.dasar.withValues(alpha: 0.28);
    for (var x = awal; x <= akhir; x += langkahTitik) {
      canvas.drawCircle(Offset(x, y), 1.5, samar);
    }
    if (langkah == 0) return;
    final pulang = langkah >= 3;
    final geser = (fase * 2 * langkahTitik) % langkahTitik;
    final tegas = Paint()..color = WarnaSeluler.dasar;
    for (var d = geser; d <= akhir - awal; d += langkahTitik) {
      canvas.drawCircle(Offset(pulang ? akhir - d : awal + d, y), 1.75, tegas);
    }
  }

  @override
  bool shouldRepaint(_PelukisJalur lama) =>
      lama.langkah != langkah || lama.fase != fase;
}

/// Satu baris tahap: bulatan bernomor atau bercentang dan garis penyambung.
class _Langkah extends StatelessWidget {
  const _Langkah(this.i, {required this.kini, required this.gaya});

  final int i;
  final int kini;
  final TextStyle Function(double, [FontWeight]) gaya;

  @override
  Widget build(BuildContext context) {
    final selesai = i < kini;
    final sekarang = i == kini;
    final ket = selesai && i == 0 ? 'sudah diambil laptop' : _tahap[i].ket;
    final akhir = i == _tahap.length - 1;
    return Semantics(
      label:
          '${_tahap[i].langkah}, '
          '${selesai
              ? 'selesai'
              : sekarang
              ? 'sedang dikerjakan'
              : 'belum'}',
      excludeSemantics: true,
      child: Opacity(
        opacity: i > kini ? 0.85 : 1,
        child: Stack(
          children: [
            if (!akhir)
              Positioned(
                left: 13,
                top: 30,
                bottom: 2,
                child: Container(
                  width: 2,
                  color: WarnaSeluler.dasar.withValues(
                    alpha: selesai ? 1 : 0.25,
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.only(bottom: akhir ? 14 : 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selesai
                          ? WarnaSeluler.dasar
                          : sekarang
                          ? WarnaSeluler.teks
                          : null,
                      border: selesai
                          ? null
                          : Border.all(
                              color: WarnaSeluler.dasar.withValues(
                                alpha: sekarang ? 1 : 0.5,
                              ),
                              width: sekarang ? 7 : 2,
                            ),
                    ),
                    child: selesai
                        ? const IkonSeluler(
                            JenisIkon.centang,
                            ukuran: 16,
                            warna: WarnaSeluler.lavender,
                          )
                        : sekarang
                        ? null
                        : Text(
                            '${i + 1}',
                            textScaler: TextScaler.noScaling,
                            style: gaya(13, FontWeight.w800),
                          ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _tahap[i].langkah,
                          style: gaya(
                            15,
                            sekarang ? FontWeight.w800 : FontWeight.w700,
                          ),
                        ),
                        Text(ket, style: gaya(13, FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
