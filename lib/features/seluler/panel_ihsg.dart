/// Kartu ringkasan IHSG. Punya tampilan untuk tiap status (aturan e), memuat
/// pertama kali (artboard 16), dan gagal tanpa data (R12).
///
/// A2 hanya ringkasan; isi lengkap tab IHSG dikerjakan di A4.
library;

import 'package:flutter/widgets.dart';

import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_ihsg_seluler.dart';

/// Kartu berisi data, untuk kelima status.
class KartuIhsg extends StatelessWidget {
  /// Membuat kartu.
  const KartuIhsg(this.data, {this.diperbarui, super.key});

  /// Ringkasan.
  final RingkasanIhsg data;

  /// Waktu data diambil dari server (null bila tidak dilacak).
  final DateTime? diperbarui;

  @override
  Widget build(BuildContext context) {
    final status = data.status;
    final hidup =
        status == FreshnessStatus.segar || status == FreshnessStatus.sebagian;
    final tinta = hidup ? WarnaSeluler.dasar : WarnaSeluler.teks2;
    final tanpaAngka =
        status == FreshnessStatus.kosong || status == FreshnessStatus.dimatikan;

    final kolom = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              labelIhsg,
              style: HurufSeluler.isi(17, berat: FontWeight.w800, warna: tinta),
            ),
            TagStatus(
              status,
              keterangan: status == FreshnessStatus.basi && data.tanggal != null
                  ? 'data ${tanggalSingkat(data.tanggal!)}'
                  : null,
              diAtasLavender: hidup,
            ),
          ],
        ),
        const SizedBox(height: 10),
        // Angka hero sudah sangat besar: diperkecil bila tidak muat.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            tanpaAngka ? teksKosong : formatDesimal(data.tutup, 2),
            style: HurufSeluler.judul(64, warna: tinta),
          ),
        ),
        const SizedBox(height: 6),
        if (!tanpaAngka)
          TeksPerubahan(
            persen: data.persen,
            selisih: data.selisih,
            ukuran: 17,
            warna: tinta,
          ),
        if (status == FreshnessStatus.basi) ...[
          const SizedBox(height: 10),
          Text(
            'Angka lama diredupkan, tidak disembunyikan. Tidak ada angka '
            'perkiraan.',
            style: HurufSeluler.isi(15, warna: WarnaSeluler.teks3),
          ),
        ],
        if (status == FreshnessStatus.dimatikan) ...[
          const SizedBox(height: 10),
          Text(
            'Sumber data ini sedang dimatikan.',
            style: HurufSeluler.isi(15, warna: WarnaSeluler.teks3),
          ),
        ],
        if (diperbarui != null) ...[
          const SizedBox(height: 10),
          Text(
            'diperbarui ${tanggalJamWib(diperbarui!)}',
            style: HurufSeluler.isi(13, warna: tinta),
          ),
        ],
      ],
    );

    const radius = BorderRadius.all(Radius.circular(BentukSeluler.radiusHero));
    if (status == FreshnessStatus.kosong) {
      return CustomPaint(
        painter: const _GarisPutus(),
        child: Padding(padding: const EdgeInsets.all(22), child: kolom),
      );
    }
    return ClipRRect(
      borderRadius: radius,
      child: ColoredBox(
        color: hidup ? WarnaSeluler.lavender : WarnaSeluler.permukaan2,
        child: CustomPaint(
          painter: status == FreshnessStatus.basi ? const _Arsir() : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
            child: SizedBox(width: double.infinity, child: kolom),
          ),
        ),
      ),
    );
  }
}

/// Memuat pertama kali: belum ada cache.
class KartuMemuat extends StatelessWidget {
  /// Membuat kartu.
  const KartuMemuat({super.key});

  static Widget _balok(double tinggi, double radius) => Container(
    height: tinggi,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      gradient: const LinearGradient(
        colors: [
          WarnaSeluler.permukaan2,
          WarnaSeluler.permukaan3,
          WarnaSeluler.permukaan2,
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      border: Border.all(color: WarnaSeluler.garis, width: 1.5),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _balok(200, BentukSeluler.radiusKartu),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _balok(120, 20)),
            const SizedBox(width: 12),
            Expanded(child: _balok(120, 20)),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Memuat data malam ini. Butuh koneksi untuk pertama kali.',
          style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
        ),
      ],
    ),
  );
}

/// Gagal memuat dan tidak ada data tersimpan.
class KartuGagalMuat extends StatelessWidget {
  /// Membuat kartu.
  const KartuGagalMuat({
    required this.offline,
    required this.onCoba,
    super.key,
  });

  /// True bila tidak sampai ke server.
  final bool offline;

  /// Mencoba lagi.
  final VoidCallback onCoba;

  @override
  Widget build(BuildContext context) => KartuSeluler(
    radius: BentukSeluler.radiusHero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const TagStatus(FreshnessStatus.kosong),
        const SizedBox(height: 10),
        Text(teksKosong, style: HurufSeluler.judul(64)),
        const SizedBox(height: 6),
        Text(
          offline
              ? 'Tidak ada koneksi, dan belum ada data tersimpan.'
              : 'Data tidak bisa dimuat, dan belum ada data tersimpan.',
          style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
        ),
        const SizedBox(height: 14),
        TombolPil(label: 'Coba lagi', ikon: JenisIkon.ulang, onTekan: onCoba),
      ],
    ),
  );
}

class _Arsir extends CustomPainter {
  const _Arsir();

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = WarnaSeluler.arsirBasi
      ..strokeWidth = 14;
    // Garis 135 derajat berjarak 28 (14 terisi, 14 kosong).
    for (var x = -size.height; x < size.width + size.height; x += 28 * 1.414) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), cat);
    }
  }

  @override
  bool shouldRepaint(_Arsir lama) => false;
}

class _GarisPutus extends CustomPainter {
  const _GarisPutus();

  @override
  void paint(Canvas canvas, Size size) {
    final cat = Paint()
      ..color = WarnaSeluler.permukaan3
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final tepi = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(BentukSeluler.radiusHero),
        ),
      );
    for (final m in tepi.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 14) {
        canvas.drawPath(m.extractPath(d, d + 8), cat);
      }
    }
  }

  @override
  bool shouldRepaint(_GarisPutus lama) => false;
}
