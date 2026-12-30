/// G9. Dua kartu tab IHSG: Rekap IHSG ("kota malam") dan Kalender bursa
/// (RK1 sampai RK10). Hitungannya di `lib/core/seluler/rekap_ihsg.dart` dan
/// `kalender_bursa.dart`.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:motor/motor.dart';

import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/kalender_bursa.dart';
import '../../core/seluler/rekap_ihsg.dart';
import '../../core/status/freshness_status.dart';
import '../../data/models/price_bar.dart';
import '../../data/repositories/providers.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/gerak_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_peta_panas.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_ihsg_seluler.dart';
import 'gerak_getar.dart';
import 'komponen_ihsg.dart';

/// RK2 (U): cukup untuk pembanding bulan dan tahun sebelumnya.
const int jumlahBarRekapIhsg = 520;

/// Bar IHSG untuk Rekap dan Kalender. Lewat cache bar yang sama.
final barRekapIhsgProvider = FutureProvider<List<PriceBar>>(
  (ref) => ref
      .watch(hargaRepositoryProvider)
      .bar(kodeIhsgYahoo, jumlah: jumlahBarRekapIhsg),
  retry: (_, _) => null,
);

/// Hanya bar yang punya harga tutup.
List<TutupHarian> tutupHarian(List<PriceBar> bar) => [
  for (final b in bar)
    if (b.close case final c?) (tanggal: b.tradeDate, tutup: c),
];

/// RK10: status kartu dari status harga IHSG dan bolong bulan berjalan.
FreshnessStatus statusRekap(List<TutupHarian> bar, FreshnessStatus? harga) {
  if (harga == FreshnessStatus.dimatikan) return FreshnessStatus.dimatikan;
  if (bar.isEmpty) return FreshnessStatus.kosong;
  if (harga == FreshnessStatus.basi) return FreshnessStatus.basi;
  final akhir = bar.last.tanggal;
  if (harga == FreshnessStatus.sebagian ||
      adaBolong(selBulan(bar, akhir.year, akhir.month))) {
    return FreshnessStatus.sebagian;
  }
  return FreshnessStatus.segar;
}

const _bulanPanjang = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', //
  'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

/// Pengganti isi saat data belum ada atau tidak boleh ditampilkan.
Widget? _tanpaData(List<TutupHarian> bar, FreshnessStatus status) {
  if (status == FreshnessStatus.dimatikan) {
    return const KartuKeadaan('Sumber data ini sedang dimatikan.');
  }
  if (bar.isEmpty || status == FreshnessStatus.kosong) {
    return const KartuKeadaan('Harga IHSG belum terambil.');
  }
  return null;
}

Widget _muat(
  WidgetRef ref,
  String judul,
  Widget Function(List<TutupHarian>, FreshnessStatus) isi,
) {
  final data = ref.watch(barRekapIhsgProvider);
  final harga = ref.watch(ringkasanIhsgProvider).value?.status;
  final bar = data.value;
  if (bar == null) {
    return BagianIhsg(
      judul: judul,
      child: data.hasError && !data.isLoading
          ? KartuKeadaan(
              '$judul gagal dimuat.',
              onCoba: () => ref.invalidate(barRekapIhsgProvider),
            )
          : const KartuTunggu(),
    );
  }
  final tutup = tutupHarian(bar);
  return isi(tutup, statusRekap(tutup, harga));
}

/// Kartu Rekap IHSG.
class BagianRekapIhsg extends ConsumerWidget {
  /// Membuat bagian.
  const BagianRekapIhsg({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _muat(ref, 'Rekap IHSG', IsiRekapIhsg.new);
}

/// Kartu Kalender bursa.
class BagianKalenderBursa extends ConsumerWidget {
  /// Membuat bagian.
  const BagianKalenderBursa({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _muat(ref, 'Kalender bursa', IsiKalenderBursa.new);
}

/// Isi kartu Rekap: segmen bulan atau tahun, angka, dan "kota malam".
class IsiRekapIhsg extends ConsumerStatefulWidget {
  /// Membuat isi.
  const IsiRekapIhsg(this.bar, this.status, {super.key});

  /// Tutup harian IHSG, urut naik.
  final List<TutupHarian> bar;

  /// Status data.
  final FreshnessStatus status;

  @override
  ConsumerState<IsiRekapIhsg> createState() => _IsiRekapState();
}

/// Lama gedung tumbuh sampai pegas terakhir diam.
const _lamaTumbuh = Duration(milliseconds: 1400);

class _IsiRekapState extends ConsumerState<IsiRekapIhsg>
    with TickerProviderStateMixin {
  RentangRekap _rentang = RentangRekap.bulan;
  late final AnimationController _tumbuh;
  late final SingleMotionController _angka;
  ScrollPosition? _gulir;
  final _kunciKota = GlobalKey();
  bool _terlihat = false;

  @override
  void initState() {
    super.initState();
    _tumbuh = AnimationController(vsync: this, duration: _lamaTumbuh);
    _angka = SingleMotionController(
      motion: PegasSeluler.angka,
      vsync: this,
      initialValue: 0,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _gulir?.removeListener(_jadwalkanCek);
    _gulir = Scrollable.maybeOf(context)?.position;
    _gulir?.addListener(_jadwalkanCek);
    _jadwalkanCek();
  }

  /// Posisi baru terbaca sesudah tata letak bingkai itu.
  void _jadwalkanCek() {
    if (_terlihat) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _cek());
  }

  @override
  void dispose() {
    _gulir?.removeListener(_jadwalkanCek);
    _tumbuh.dispose();
    _angka.dispose();
    super.dispose();
  }

  /// Gedung baru tumbuh saat kartunya pertama kali terlihat.
  void _cek() {
    if (_terlihat || !mounted) return;
    final kotak = _kunciKota.currentContext?.findRenderObject() as RenderBox?;
    if (kotak == null || !kotak.attached || !kotak.hasSize) return;
    final atas = kotak.localToGlobal(Offset.zero).dy;
    if (atas < MediaQuery.sizeOf(context).height &&
        atas + kotak.size.height > 0) {
      _terlihat = true;
      _tumbuh.forward(from: 0);
    }
  }

  void _pilih(RentangRekap r) {
    if (r == _rentang) return;
    final lama = rekapIhsg(widget.bar, _rentang)?.persen;
    final baru = rekapIhsg(widget.bar, r)?.persen;
    setState(() => _rentang = r);
    ref.read(getarProvider)(JenisGetar.pilih); // GD5
    if (!gerakPenuh(context, ref)) return;
    if (lama != null && baru != null) {
      _angka.value = lama;
      _angka.animateTo(baru);
    }
    _tumbuh.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final penuh = gerakPenuh(context, ref);
    final r = rekapIhsg(widget.bar, _rentang);
    final ganti = _tanpaData(widget.bar, widget.status);
    final bulan = _rentang == RentangRekap.bulan;
    return BagianIhsg(
      judul: 'Rekap IHSG',
      status: widget.status,
      child:
          ganti ??
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: WarnaSeluler.lavender,
                borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _segmen(r!),
                          const SizedBox(height: 12),
                          AnimatedBuilder(
                            animation: _angka,
                            builder: (context, _) => Text(
                              formatPersen(
                                _angka.isAnimating && r.persen != null
                                    ? _angka.value
                                    : r.persen,
                                2,
                              ),
                              style: HurufSeluler.judul(
                                40,
                                warna: WarnaSeluler.dasar,
                              ),
                            ),
                          ),
                          Text(
                            kalimatRekap(r, _rentang),
                            style: HurufSeluler.isi(
                              13,
                              berat: FontWeight.w700,
                              warna: WarnaSeluler.dasar,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // RK6: gedung tidak bisa diketuk.
                    Semantics(
                      container: true,
                      image: true,
                      label:
                          'Kota malam, ${r.naik} ${bulan ? 'hari' : 'bulan'} '
                          'naik dan ${r.turun} ${bulan ? 'hari' : 'bulan'} '
                          'turun.',
                      child: AspectRatio(
                        key: _kunciKota,
                        aspectRatio: 358 / 150,
                        child: AnimatedBuilder(
                          animation: _tumbuh,
                          builder: (context, _) => CustomPaint(
                            painter: PelukisKotaMalam(
                              r.gedung,
                              detik: penuh && _tumbuh.value < 1
                                  ? _tumbuh.value *
                                        _lamaTumbuh.inMilliseconds /
                                        1000
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Satu gedung satu ${bulan ? 'hari' : 'bulan'} bursa, tingginya '
                'mengikuti penutupan. Gedung kosong berarti turun.',
                style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
              ),
            ],
          ),
    );
  }

  /// Segmen di atas lavender: aktif gelap, tidak aktif bertinta gelap.
  Widget _segmen(RekapIhsg r) => Container(
    padding: const EdgeInsets.all(4),
    decoration: ShapeDecoration(
      color: WarnaSeluler.dasar.withValues(alpha: 0.14),
      shape: const StadiumBorder(),
    ),
    child: Row(
      children: [
        for (final (rentang, label) in [
          (RentangRekap.bulan, _bulanPanjang[r.sampai.month - 1]),
          (RentangRekap.tahun, '${r.sampai.year}'),
        ])
          Expanded(
            child: Semantics(
              container: true,
              button: true,
              selected: rentang == _rentang,
              label: label,
              excludeSemantics: true,
              onTap: () => _pilih(rentang),
              child: Material(
                color: rentang == _rentang
                    ? WarnaSeluler.dasar
                    : Colors.transparent,
                shape: const StadiumBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _pilih(rentang),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: BentukSeluler.sentuhMinimum,
                    ),
                    child: Center(
                      heightFactor: 1,
                      // Teks besar dikecilkan, bukan dipotong di tengah kata.
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          style: HurufSeluler.isi(
                            15,
                            berat: FontWeight.w800,
                            warna: rentang == _rentang
                                ? WarnaSeluler.lavender
                                : WarnaSeluler.dasar,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// RK5: kanvas 358 x 150, satu gedung per hari atau per bulan.
class PelukisKotaMalam extends CustomPainter {
  /// Membuat pelukis. [detik] null berarti semua gedung sudah berdiri.
  const PelukisKotaMalam(this.gedung, {this.detik});

  /// Gedung dari kiri ke kanan.
  final List<GedungRekap> gedung;

  /// Waktu sejak mulai tumbuh.
  final double? detik;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 358);
    final gelap = Paint()..color = WarnaSeluler.dasar;
    // Bulan sabit.
    canvas.drawCircle(const Offset(298, 30), 16, gelap);
    canvas.drawCircle(
      const Offset(291, 25),
      14,
      Paint()..color = WarnaSeluler.lavender,
    );
    if (gedung.isNotEmpty) {
      final terendah = gedung.map((g) => g.tutup).reduce(math.min);
      final tertinggi = gedung.map((g) => g.tutup).reduce(math.max);
      final slot = 358 / gedung.length;
      final t = detik;
      for (final (n, g) in gedung.indexed) {
        final h = tinggiGedung(g.tutup, terendah, tertinggi);
        final w = math.max(1.0, slot - 6);
        final x = n * slot + 3;
        final turun = t == null
            ? 0.0
            : PegasSeluler.gedung(n)
                  .createSimulation(start: 110, end: 0, velocity: 0)
                  .x(t);
        final y = 150 - h + turun;
        final kotak = RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h + 8),
          const Radius.circular(3),
        );
        // Naik terisi; turun (dan tetap, USULAN) lavender bergaris.
        final naik = g.arah > 0;
        canvas.drawRRect(
          kotak,
          Paint()..color = naik ? WarnaSeluler.dasar : WarnaSeluler.lavender,
        );
        canvas.drawRRect(
          kotak,
          Paint()
            ..color = WarnaSeluler.dasar
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
        if (!naik) continue;
        final kolom = math.max(1, w ~/ 9);
        final baris = (h - 14) ~/ 13;
        final jendela = Paint()..color = WarnaSeluler.kunyit;
        for (var p = 0; p < kolom; p++) {
          for (var q = 0; q < baris; q++) {
            if (!jendelaGedung(n, p, q)) continue;
            canvas.drawRect(
              Rect.fromLTWH(
                x + (p + 0.5) * w / kolom - 1.7,
                y + 9 + q * 13,
                3.4,
                5,
              ),
              jendela,
            );
          }
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(PelukisKotaMalam lama) =>
      lama.detik != detik || lama.gedung != gedung;
}

const double _tinggiSel = 52;
const double _jarakSel = 6;

/// Isi kartu Kalender bursa.
class IsiKalenderBursa extends ConsumerStatefulWidget {
  /// Membuat isi.
  const IsiKalenderBursa(this.bar, this.status, {super.key});

  /// Tutup harian IHSG, urut naik.
  final List<TutupHarian> bar;

  /// Status data.
  final FreshnessStatus status;

  @override
  ConsumerState<IsiKalenderBursa> createState() => _IsiKalenderState();
}

class _IsiKalenderState extends ConsumerState<IsiKalenderBursa>
    with SingleTickerProviderStateMixin {
  /// Bulan yang dibuka; null = bulan data terakhir.
  (int, int)? _bulan;

  /// Hari yang dipilih; null = hari bursa terakhir di bulan itu.
  DateTime? _pilihan;

  /// Geser masuk bulan baru (RK9).
  late final SingleMotionController _geser;

  @override
  void initState() {
    super.initState();
    _geser = SingleMotionController(
      motion: PegasSeluler.halaman,
      vsync: this,
      initialValue: 0,
    );
  }

  @override
  void dispose() {
    _geser.dispose();
    super.dispose();
  }

  void _pindah((int, int) bulan, double dari) {
    setState(() {
      _bulan = bulan;
      _pilihan = null;
    });
    ref.read(getarProvider)(JenisGetar.pilih); // GD5
    if (gerakPenuh(context, ref)) {
      _geser.value = dari;
      _geser.animateTo(0);
    }
  }

  void _pilih(SelKalender s, SelKalender? kini) {
    // RK9: libur dan "-" tidak bisa dipilih.
    if (s.jenis != JenisSel.bursa || s.tanggal == kini?.tanggal) return;
    setState(() => _pilihan = s.tanggal);
    ref.read(getarProvider)(JenisGetar.pilih);
  }

  @override
  Widget build(BuildContext context) {
    final daftar = bulanKalender(widget.bar);
    final ganti = _tanpaData(widget.bar, widget.status);
    if (ganti != null || daftar.isEmpty) {
      return BagianIhsg(
        judul: 'Kalender bursa',
        status: widget.status,
        child: ganti ?? const KartuKeadaan('Harga IHSG belum terambil.'),
      );
    }
    final i = _bulan == null ? daftar.length - 1 : daftar.indexOf(_bulan!);
    final posisi = i < 0 ? daftar.length - 1 : i;
    final (tahun, bulan) = daftar[posisi];
    final sel = selBulan(widget.bar, tahun, bulan);
    final bursa = [
      for (final s in sel)
        if (s.jenis == JenisSel.bursa) s,
    ];
    final kini =
        bursa.where((s) => s.tanggal == _pilihan).firstOrNull ??
        bursa.lastOrNull;

    return BagianIhsg(
      judul: '${_bulanPanjang[bulan - 1]} $tahun',
      aksi: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _TombolBulan(
            label: 'Bulan sebelumnya',
            putar: false,
            onTekan: posisi > 0 ? () => _pindah(daftar[posisi - 1], -60) : null,
          ),
          const SizedBox(width: 6),
          _TombolBulan(
            label: 'Bulan berikutnya',
            putar: true,
            onTekan: posisi < daftar.length - 1
                ? () => _pindah(daftar[posisi + 1], 60)
                : null,
          ),
        ],
      ),
      child: KartuSeluler(
        isi: const EdgeInsets.all(16),
        child: AnimatedBuilder(
          animation: _geser,
          builder: (context, anak) =>
              Transform.translate(offset: Offset(_geser.value, 0), child: anak),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Terpilih(kini, widget.status),
              const SizedBox(height: 12),
              _kisi(sel, kini),
            ],
          ),
        ),
      ),
    );
  }

  Widget _kisi(List<SelKalender> sel, SelKalender? kini) {
    final gaya = HurufSeluler.isi(
      12,
      berat: FontWeight.w700,
      warna: WarnaSeluler.teks3,
    );
    final jumlahBaris = sel.isEmpty ? 0 : sel.last.baris + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final h in const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum'])
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(h, style: gaya),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, batas) {
            final lebar = (batas.maxWidth - 4 * _jarakSel) / 5;
            SelKalender? di(Offset p) {
              final kolom = p.dx ~/ (lebar + _jarakSel);
              final baris = p.dy ~/ (_tinggiSel + _jarakSel);
              return sel
                  .where((s) => s.kolom == kolom && s.baris == baris)
                  .firstOrNull;
            }

            void sentuh(Offset p) {
              final s = di(p);
              if (s != null) _pilih(s, kini);
            }

            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => sentuh(d.localPosition),
              // RK9: geser mendatar = susur hari.
              onHorizontalDragStart: (d) => sentuh(d.localPosition),
              onHorizontalDragUpdate: (d) => _susur(di(d.localPosition)),
              child: SizedBox(
                height: math.max(
                  0,
                  jumlahBaris * (_tinggiSel + _jarakSel) - _jarakSel,
                ),
                child: Stack(
                  children: [
                    for (final s in sel)
                      Positioned(
                        left: s.kolom * (lebar + _jarakSel),
                        top: s.baris * (_tinggiSel + _jarakSel),
                        width: lebar,
                        height: _tinggiSel,
                        child: _Sel(
                          key: Key('sel-${s.tanggal.day}'),
                          sel: s,
                          terpilih: s.tanggal == kini?.tanggal,
                          onPilih: () => _pilih(s, kini),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// Selama geser, pilihan dibandingkan dengan yang sudah dipilih (bukan yang
  /// ada saat kisi dibangun).
  void _susur(SelKalender? s) {
    if (s == null || s.jenis != JenisSel.bursa || s.tanggal == _pilihan) return;
    setState(() => _pilihan = s.tanggal);
    ref.read(getarProvider)(JenisGetar.pilih);
  }
}

/// Tombol bulan 44 px; mati di ujung (opasitas 0,4).
class _TombolBulan extends StatelessWidget {
  const _TombolBulan({
    required this.label,
    required this.putar,
    required this.onTekan,
  });

  final String label;

  /// Panah dibalik (ke kanan).
  final bool putar;
  final VoidCallback? onTekan;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    enabled: onTekan != null,
    label: label,
    excludeSemantics: true,
    onTap: onTekan,
    child: Opacity(
      opacity: onTekan == null ? 0.4 : 1,
      child: Material(
        color: WarnaSeluler.permukaan,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTekan,
          child: SizedBox.square(
            dimension: BentukSeluler.sentuhMinimum,
            child: Center(
              child: Transform.rotate(
                angle: putar ? math.pi : 0,
                child: const IkonSeluler(
                  JenisIkon.kembali,
                  ukuran: 20,
                  warna: WarnaSeluler.teks,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Tanggal, tutup, poin, dan persen hari terpilih.
class _Terpilih extends StatelessWidget {
  const _Terpilih(this.sel, this.status);

  final SelKalender? sel;
  final FreshnessStatus status;

  @override
  Widget build(BuildContext context) {
    final s = sel;
    final kecil = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);
    final tanggal = s == null
        ? teksKosong
        : '${namaHariSingkat(s.tanggal)} ${s.tanggal.day} '
              '${namaBulanSingkat(s.tanggal.month)}';
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 12,
      runSpacing: 6,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TagStatus(status),
            const SizedBox(height: 8),
            Text(tanggal, style: kecil),
            Text(
              formatDesimal(s?.tutup, 2),
              style: HurufSeluler.judul(32, berat: FontWeight.w700),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            TeksPerubahan(persen: s?.persen),
            Text('${formatTanda(s?.poin, 2)} poin', style: kecil),
          ],
        ),
      ],
    );
  }
}

/// Satu kotak hari.
class _Sel extends StatelessWidget {
  const _Sel({
    required this.sel,
    required this.terpilih,
    required this.onPilih,
    super.key,
  });

  final SelKalender sel;
  final bool terpilih;
  final VoidCallback onPilih;

  @override
  Widget build(BuildContext context) {
    final bursa = sel.jenis == JenisSel.bursa;
    final libur = sel.jenis == JenisSel.libur;
    final t = tingkatKalender(sel.persen);
    final warna = t == null ? null : TingkatPetaPanas.values[t].warna;
    final tinta = warna?.teks ?? WarnaSeluler.teks3;
    final bawah = libur
        ? 'libur'
        : bursa && sel.persen != null
        ? formatTanda(sel.persen, 1)
        : teksKosong;
    final dibaca =
        '${sel.tanggal.day} ${namaBulanSingkat(sel.tanggal.month)}, '
        '${libur
            ? 'libur'
            : bursa
            ? 'tutup ${formatDesimal(sel.tutup, 2)}, '
                  '${ArahHarga.dari(sel.persen)?.kata ?? 'perubahan'} '
                  '${formatPersen(sel.persen, 2)}'
            : 'tidak ada data'}';

    final isi = Container(
      decoration: BoxDecoration(
        color:
            warna?.latar ?? (libur ? Colors.transparent : WarnaSeluler.dasar),
        borderRadius: BorderRadius.circular(14),
        border: terpilih
            ? Border.all(color: WarnaSeluler.teks, width: 2)
            : null,
      ),
      alignment: Alignment.center,
      // Teks besar dikecilkan supaya tetap muat di kotak 52 px.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${sel.tanggal.day}',
              style: HurufSeluler.isi(16, berat: FontWeight.w800, warna: tinta),
            ),
            Text(
              bawah,
              style: HurufSeluler.isi(12, berat: FontWeight.w700, warna: tinta),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      container: true,
      button: bursa,
      selected: terpilih,
      label: dibaca,
      excludeSemantics: true,
      onTap: bursa ? onPilih : null,
      child: libur
          ? CustomPaint(
              foregroundPainter: const GarisPutus(radius: 14),
              child: isi,
            )
          : isi,
    );
  }
}
