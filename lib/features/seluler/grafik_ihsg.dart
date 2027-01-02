/// Grafik garis IHSG di kartu hero dan pilihan rentangnya. Grafik masih statis:
/// geser, cubit, dan crosshair dikerjakan di A6.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/format_angka.dart';
import '../../core/seluler/tab_ihsg.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_tab_ihsg.dart';
import 'komponen_ihsg.dart';

/// Grafik dan pilihan rentang. [diAtasLavender] memakai tinta gelap.
class GrafikIhsg extends ConsumerWidget {
  /// Membuat grafik.
  const GrafikIhsg({required this.diAtasLavender, super.key});

  /// Apakah di atas latar lavender.
  final bool diAtasLavender;

  /// Tinggi area gambar.
  static const double tinggi = 150;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rentang = ref.watch(rentangIhsgProvider);
    final bar = ref.watch(barIhsgProvider(rentang.jumlahDimuat));
    final tinta = diAtasLavender ? WarnaSeluler.dasar : WarnaSeluler.teks2;

    Widget pesan(String teks) => Container(
      constraints: const BoxConstraints(minHeight: tinggi),
      alignment: Alignment.center,
      child: Text(
        teks,
        textAlign: TextAlign.center,
        style: HurufSeluler.isi(15, warna: tinta),
      ),
    );

    final Widget gambar;
    if (bar.value case final daftar?) {
      final semua = [for (final b in daftar) ?b.close];
      final nilai = semua.length > rentang.jumlahBar
          ? semua.sublist(semua.length - rentang.jumlahBar)
          : semua;
      gambar = nilai.length < 2
          ? pesan('Grafik: -')
          : Semantics(
              image: true,
              label:
                  'Grafik IHSG ${rentang.nama}, dari '
                  '${formatDesimal(nilai.first, 2)} ke '
                  '${formatDesimal(nilai.last, 2)}',
              child: SizedBox(
                height: tinggi,
                width: double.infinity,
                child: CustomPaint(
                  painter: PelukisGaris(
                    nilai,
                    warna: tinta,
                    isi: WarnaSeluler.isiGrafik,
                  ),
                ),
              ),
            );
    } else {
      gambar = pesan(
        bar.hasError && !bar.isLoading
            ? 'Grafik gagal dimuat.'
            : 'Memuat grafik…',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        gambar,
        const SizedBox(height: 14),
        PilihRentang(
          terpilih: rentang,
          diAtasLavender: diAtasLavender,
          onPilih: ref.read(rentangIhsgProvider.notifier).pilih,
        ),
      ],
    );
  }
}

/// Lima tombol rentang. Teks besar: tombol turun baris, tidak diperkecil.
class PilihRentang extends StatelessWidget {
  /// Membuat pilihan.
  const PilihRentang({
    required this.terpilih,
    required this.onPilih,
    required this.diAtasLavender,
    super.key,
  });

  /// Rentang aktif.
  final RentangIhsg terpilih;

  /// Dipanggil saat tombol ditekan.
  final ValueChanged<RentangIhsg> onPilih;

  /// Apakah di atas latar lavender.
  final bool diAtasLavender;

  @override
  Widget build(BuildContext context) {
    Widget tombol(RentangIhsg r) {
      final aktif = r == terpilih;
      final latarAktif = diAtasLavender
          ? WarnaSeluler.dasar
          : WarnaSeluler.teks;
      final teksAktif = diAtasLavender
          ? WarnaSeluler.lavender
          : WarnaSeluler.dasar;
      final teks = diAtasLavender ? WarnaSeluler.dasar : WarnaSeluler.teks;
      return Semantics(
        container: true,
        button: true,
        selected: aktif,
        label: 'Rentang ${r.nama}',
        excludeSemantics: true,
        onTap: () => onPilih(r),
        child: Material(
          color: aktif ? latarAktif : Colors.transparent,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onPilih(r),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: BentukSeluler.sentuhMinimum,
                minWidth: BentukSeluler.sentuhMinimum,
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  // Dikecilkan seperlunya supaya "Maks" tidak patah.
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      r.label,
                      style: HurufSeluler.isi(
                        15,
                        berat: aktif ? FontWeight.w800 : FontWeight.w700,
                        warna: aktif ? teksAktif : teks,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final besar = teksBesar(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: diAtasLavender
            ? WarnaSeluler.isiGrafik
            : WarnaSeluler.permukaan3,
        borderRadius: BorderRadius.circular(
          besar ? BentukSeluler.radiusKartu : 999,
        ),
      ),
      child: besar
          ? Wrap(
              spacing: 4,
              runSpacing: 4,
              children: [for (final r in RentangIhsg.values) tombol(r)],
            )
          : Row(
              children: [
                for (final r in RentangIhsg.values) Expanded(child: tombol(r)),
              ],
            ),
    );
  }
}

/// Garis tutup dengan isian di bawahnya dan titik pada nilai terakhir. Dengan
/// [isi] null hanya garis (grafik mini).
class PelukisGaris extends CustomPainter {
  /// Membuat pelukis. [nilai] sedikitnya dua.
  const PelukisGaris(
    this.nilai, {
    required this.warna,
    this.isi,
    this.tebal = 2.5,
  });

  /// Deret terlama dulu.
  final List<double> nilai;

  /// Warna garis.
  final Color warna;

  /// Warna isian; null tanpa isian dan titik.
  final Color? isi;

  /// Tebal garis.
  final double tebal;

  @override
  void paint(Canvas canvas, Size size) {
    var rendah = nilai.first;
    var tinggi = nilai.first;
    for (final v in nilai) {
      if (v < rendah) rendah = v;
      if (v > tinggi) tinggi = v;
    }
    final jarak = tinggi - rendah;
    // Ruang untuk titik akhir dan cincinnya.
    final tepi = isi == null ? 1.0 : 13.0;
    final lebar = size.width - tepi - 1;
    Offset titik(int i) => Offset(
      1 + lebar * i / (nilai.length - 1),
      jarak == 0
          ? size.height / 2
          : tepi + (size.height - 2 * tepi) * (tinggi - nilai[i]) / jarak,
    );

    final garis = Path()..moveTo(titik(0).dx, titik(0).dy);
    for (var i = 1; i < nilai.length; i++) {
      garis.lineTo(titik(i).dx, titik(i).dy);
    }
    final akhir = titik(nilai.length - 1);
    if (isi case final warnaIsi?) {
      final bidang = Path.from(garis)
        ..lineTo(akhir.dx, size.height)
        ..lineTo(titik(0).dx, size.height)
        ..close();
      canvas.drawPath(bidang, Paint()..color = warnaIsi);
    }
    canvas.drawPath(
      garis,
      Paint()
        ..color = warna
        ..style = PaintingStyle.stroke
        ..strokeWidth = tebal
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    if (isi != null) {
      canvas
        ..drawCircle(akhir, 6, Paint()..color = warna)
        ..drawCircle(
          akhir,
          11,
          Paint()
            ..color = warna.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
    }
  }

  @override
  bool shouldRepaint(PelukisGaris lama) =>
      lama.nilai != nilai || lama.warna != warna || lama.isi != isi;
}
