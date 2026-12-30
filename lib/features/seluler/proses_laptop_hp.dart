/// G12 dan G13. Kartu progres analisa di laptop: satu saham (artboard 26a;
/// AL5) dan naik tinggi (artboard 26b; AL6). Tahap dan waktu dibaca dari
/// antrean, bukan diperkirakan.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../data/models/permintaan_laptop.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'gerak_getar.dart';
import 'komponen_permintaan_hp.dart';

/// Isi satu langkah: judul kartu, judul langkah, keterangan (dan sesudah
/// selesai bila berbeda), catatan bawah, bacaan jalur HP ke laptop, dan
/// apakah langkah itu menunggu pilihan pengguna di laptop (kunyit).
typedef TahapKartu = ({
  String kartu,
  String langkah,
  String ket,
  String? sudah,
  String catatan,
  String ucap,
  bool tunggu,
});

const String _catatanAntre =
    'Nyalakan laptop dan buka zyStock. Permintaan hangus kalau tidak '
    'diambil dalam 12 jam.';
const String _catatanJalan =
    'Kamu boleh pindah halaman. Laptop tetap mengerjakan.';

const TahapKartu _antre = (
  kartu: 'Menunggu laptop',
  langkah: 'Antre',
  ket: 'laptop belum mengambil',
  sudah: 'sudah diambil laptop',
  catatan: _catatanAntre,
  ucap: 'HP menunggu laptop',
  tunggu: false,
);

/// AL5: tahap analisa satu saham.
const List<TahapKartu> _tahapSaham = [
  _antre,
  (
    kartu: 'Mengambil data',
    langkah: 'Mengambil data',
    ket: 'harga, teknikal, ML, broker',
    sudah: null,
    catatan: _catatanJalan,
    ucap: 'Laptop mengambil data',
    tunggu: false,
  ),
  (
    kartu: 'Claude sedang menganalisa',
    langkah: 'Claude menganalisa',
    ket: 'arah, zona entry, SL, TP, keyakinan',
    sudah: null,
    catatan: _catatanJalan,
    ucap: 'Claude menganalisa di laptop',
    tunggu: false,
  ),
  (
    kartu: 'Memeriksa hasil',
    langkah: 'Memeriksa dan menyimpan',
    ket: 'tick IDX, urutan level',
    sudah: null,
    catatan: 'Hasil yang tidak lolos pemeriksaan tidak disimpan.',
    ucap: 'Laptop memeriksa hasil',
    tunggu: false,
  ),
  (
    kartu: 'Selesai',
    langkah: 'Selesai',
    ket: 'analisa tampil di sini',
    sudah: null,
    catatan: 'Hasilnya tampil di bawah.',
    ucap: 'Hasil sudah sampai di HP',
    tunggu: false,
  ),
];

/// Judul kartu untuk [langkah] analisa satu saham.
String judulProsesSaham(int langkah) => _tahapSaham[langkah].kartu;

/// AL6: tahap analisa naik tinggi. [kandidat] null berarti jumlahnya belum
/// dilaporkan laptop.
List<TahapKartu> tahapNaik({int? kandidat}) => [
  _antre,
  (
    kartu: 'Mencari saham naik tinggi',
    langkah: 'Menyaring saham',
    ket: 'Big akum. atau sinyal naik',
    sudah: null,
    catatan: _catatanJalan,
    ucap: 'Laptop menyaring saham',
    tunggu: false,
  ),
  (
    kartu: 'Pilih saham di laptop',
    langkah: 'Pilih saham di laptop',
    ket: kandidat == null
        ? 'kandidat menunggu'
        : '${formatInt(kandidat)} kandidat menunggu',
    sudah: 'sudah dipilih',
    catatan: 'Buka laptop dan pilih saham yang mau dianalisa.',
    ucap: 'Laptop menunggu pilihanmu',
    tunggu: true,
  ),
  (
    kartu: 'Claude sedang menganalisa',
    langkah: 'Claude menganalisa',
    ket: 'saham yang kamu pilih',
    sudah: null,
    catatan: _catatanJalan,
    ucap: 'Claude menganalisa di laptop',
    tunggu: false,
  ),
  (
    kartu: 'Pilih hasil di laptop',
    langkah: 'Pilih hasil dan simpan',
    ket: 'hanya yang lolos pemeriksaan',
    sudah: null,
    catatan: 'Pilih di laptop hasil mana yang disimpan.',
    ucap: 'Laptop menunggu pilihan hasil',
    tunggu: true,
  ),
];

/// Kartu progres analisa satu saham untuk permintaan [p] pada [langkah]
/// (0 antre sampai 4 selesai).
class KartuProsesLaptop extends StatelessWidget {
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
  Widget build(BuildContext context) => KartuProses(
    judul: 'Analisa baru ${p.ticker}',
    dibuat: p.dibuat,
    tahap: _tahapSaham,
    langkah: langkah,
    // Hasil pulang ke HP sejak diperiksa.
    pulangDari: 3,
    onBatal: onBatal,
  );
}

/// Kartu lavender lima tahap: jalur HP ke laptop, segmen, dan daftar tahap.
class KartuProses extends ConsumerStatefulWidget {
  /// Membuat kartu.
  const KartuProses({
    required this.judul,
    required this.dibuat,
    required this.tahap,
    required this.langkah,
    this.pulangDari,
    this.onBatal,
    super.key,
  });

  /// Baris kecil di atas judul tahap.
  final String judul;

  /// Saat permintaan dibuat, awal hitungan waktu (AL10).
  final DateTime dibuat;

  /// Lima tahap.
  final List<TahapKartu> tahap;

  /// Langkah yang sedang dikerjakan.
  final int langkah;

  /// Langkah pertama yang titik-titiknya mengalir kembali ke HP.
  final int? pulangDari;

  /// Membatalkan; null berarti tombolnya tidak tampil.
  final VoidCallback? onBatal;

  @override
  ConsumerState<KartuProses> createState() => _KartuProsesState();
}

class _KartuProsesState extends ConsumerState<KartuProses>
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
    final tahap = widget.tahap;
    final t = tahap[k];
    final pulang = widget.pulangDari;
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
                Text(widget.judul, style: gaya(15)),
                WaktuBerjalan(
                  widget.dibuat,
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
                    painter: _PelukisJalur(
                      mengalir: k > 0,
                      pulang: pulang != null && k >= pulang,
                      fase: _alir.value,
                    ),
                    child: _Ujung(menunggu: k == 0, perluPilih: t.tunggu),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Semantics(
              label: 'Tahap ${k + 1} dari ${tahap.length}',
              child: AnimatedBuilder(
                animation: _degup,
                builder: (_, _) => Row(
                  children: [
                    for (var i = 0; i < tahap.length; i++) ...[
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
            for (var i = 0; i < tahap.length; i++)
              _Langkah(
                i,
                tahap: tahap[i],
                kini: k,
                akhir: i == tahap.length - 1,
                gaya: gaya,
              ),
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
  const _Ujung({required this.menunggu, required this.perluPilih});

  /// Laptop belum mengambil: lingkarannya kosong.
  final bool menunggu;

  /// Laptop menunggu pilihan pengguna: ikonnya kunyit (TT4).
  final bool perluPilih;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      _bulat(JenisIkon.ponsel, isi: true),
      _bulat(
        JenisIkon.laptop,
        isi: !menunggu,
        warna: perluPilih ? WarnaSeluler.kunyit : WarnaSeluler.lavender,
      ),
    ],
  );

  Widget _bulat(
    JenisIkon ikon, {
    required bool isi,
    Color warna = WarnaSeluler.lavender,
  }) => Container(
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
      warna: isi ? warna : WarnaSeluler.dasar,
    ),
  );
}

/// Titik-titik jalur dan titik yang mengalir: ke laptop saat mengerjakan,
/// kembali ke HP saat hasilnya pulang.
class _PelukisJalur extends CustomPainter {
  const _PelukisJalur({
    required this.mengalir,
    required this.pulang,
    required this.fase,
  });

  final bool mengalir;
  final bool pulang;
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
    if (!mengalir) return;
    final geser = (fase * 2 * langkahTitik) % langkahTitik;
    final tegas = Paint()..color = WarnaSeluler.dasar;
    for (var d = geser; d <= akhir - awal; d += langkahTitik) {
      canvas.drawCircle(Offset(pulang ? akhir - d : awal + d, y), 1.75, tegas);
    }
  }

  @override
  bool shouldRepaint(_PelukisJalur lama) =>
      lama.mengalir != mengalir || lama.pulang != pulang || lama.fase != fase;
}

/// Satu baris tahap: bulatan bernomor atau bercentang dan garis penyambung.
class _Langkah extends StatelessWidget {
  const _Langkah(
    this.i, {
    required this.tahap,
    required this.kini,
    required this.akhir,
    required this.gaya,
  });

  final int i;
  final TahapKartu tahap;
  final int kini;
  final bool akhir;
  final TextStyle Function(double, [FontWeight]) gaya;

  @override
  Widget build(BuildContext context) {
    final selesai = i < kini;
    final sekarang = i == kini;
    final ket = selesai ? tahap.sudah ?? tahap.ket : tahap.ket;
    return Semantics(
      label:
          '${tahap.langkah}, '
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
              padding: const EdgeInsets.only(bottom: 14),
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
                          ? (tahap.tunggu
                                ? WarnaSeluler.kunyit
                                : WarnaSeluler.teks)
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
                          tahap.langkah,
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
