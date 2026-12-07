import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/broker/keadaan_broker.dart';
import '../../../core/format/format_angka.dart';
import '../../../data/models/broker_models.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../../bersama/saham_terpilih.dart';
import '../../utama/data_utama.dart';
import 'data_broker.dart';
import 'format_broker.dart';

/// Jumlah hari bursa pada grafik.
const int jumlahHariNet = 10;

/// Jenis satu batang pada grafik net.
enum JenisBatang {
  /// Data lengkap: batang terisi hijau (naik) atau merah (turun).
  terisi,

  /// Data belum lengkap: batang kosong (hanya garis tepi), BUKAN net 0.
  kosong,

  /// Tidak ada data hari itu: garis datar abu, BUKAN net 0.
  hilang,
}

/// Satu titik grafik: tanggal, nilai, dan jenisnya.
class TitikNet {
  /// Membuat titik.
  const TitikNet(this.tanggal, this.nilai, this.jenis);

  /// Tanggal bursa.
  final DateTime tanggal;

  /// Net lot; null bila [jenis] hilang atau nilainya belum terbaca.
  final double? nilai;

  /// Jenis batang.
  final JenisBatang jenis;
}

/// Menyusun [jumlahHariNet] titik dari [tanggalBursa] (tanggal bar harga
/// saham itu, terlama dulu) dan [net] (hari yang ADA datanya). Hari tanpa
/// entri menjadi [JenisBatang.hilang]; hari tidak lengkap (atau nilainya
/// null) menjadi [JenisBatang.kosong]. Tidak pernah menjadikan hari yang
/// hilang sebagai net 0. [asing] memilih seri net asing, bukan net semua.
List<TitikNet> susunTitikNet(
  List<DateTime> tanggalBursa,
  List<NetHarianBroker> net, {
  required bool asing,
}) {
  final akhir = tanggalBursa.length > jumlahHariNet
      ? tanggalBursa.sublist(tanggalBursa.length - jumlahHariNet)
      : tanggalBursa;
  DateTime hari(DateTime t) => DateTime.utc(t.year, t.month, t.day);
  final peta = {for (final n in net) hari(n.tanggal): n};
  return [
    for (final t in akhir)
      () {
        final n = peta[hari(t)];
        if (n == null) return TitikNet(t, null, JenisBatang.hilang);
        final nilai = asing ? n.netAsingLot : n.netSemuaLot;
        return TitikNet(
          t,
          nilai,
          (!n.lengkap || nilai == null) ? JenisBatang.kosong : JenisBatang.terisi,
        );
      }(),
  ];
}

/// Panel "Broker · net 10 hari": dua grafik batang bertumpuk tanpa tombol.
/// Atas = net semua broker, bawah = net broker asing (judul ungu). Batang
/// hijau (naik) atau merah (turun) dengan penanda ▲ ▼ di label dan tooltip.
/// Hari yang datanya belum lengkap digambar batang kosong (outline); hari
/// yang hilang digambar garis datar abu dengan keterangan "tidak ada data,
/// bukan net 0". Nilai berasal dari data (fungsi Python Ikhsan), bukan
/// hitungan aplikasi.
class PanelBrokerNet10 extends ConsumerWidget {
  /// Membuat panel untuk saham terpilih.
  const PanelBrokerNet10({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final info = ref.watch(infoBrokerProvider(kode));
    final bar = ref.watch(barUtamaProvider(kode)).value;
    final nilai = info.value;
    return ZyPanel(
      judul: 'Broker · net 10 hari',
      aksi: nilai == null
          ? null
          : ZyStatusTag(nilai.keadaan.status, label: nilai.keadaan.label),
      child: info.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(4),
          child: Text('Memuat data broker…', style: ZyText.catatan),
        ),
        error: (_, _) => const ZyEmptyState(
          judul: 'Data broker gagal dibaca',
          penjelasan: 'Tabel broker_daily tidak bisa dibaca.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (i) {
          final tanggal = bar?.map((b) => b.tradeDate).toList() ?? const <DateTime>[];
          final net = i.data?.net10 ?? const <NetHarianBroker>[];
          final semua = susunTitikNet(tanggal, net, asing: false);
          final asing = susunTitikNet(tanggal, net, asing: true);
          final grafik = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GrafikNet(judul: 'Net semua broker · lot', titik: semua),
              const SizedBox(height: 8),
              GrafikNet(judul: 'Net broker asing · lot', titik: asing, ungu: true),
            ],
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              i.keadaan == KeadaanBroker.basi
                  ? Opacity(opacity: 0.6, child: grafik)
                  : grafik,
              const SizedBox(height: 6),
              const Text(
                'Batang kosong = hari belum lengkap. Garis datar abu = tidak '
                'ada data, bukan net 0. ▲ net beli, ▼ net jual.',
                style: ZyText.catatan,
              ),
              if (i.data != null && i.data!.net10.isEmpty)
                const Text(
                  'Seri net 10 hari belum tersedia: rumus net berasal dari '
                  'fungsi Python Ikhsan (Q5).',
                  style: ZyText.catatan,
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Satu grafik batang dengan judul dan [titik] harian.
class GrafikNet extends StatelessWidget {
  /// Membuat grafik. [ungu] mewarnai judul untuk net broker asing.
  const GrafikNet({
    required this.judul,
    required this.titik,
    this.ungu = false,
    super.key,
  });

  /// Judul grafik.
  final String judul;

  /// Titik per hari bursa, terlama dulu.
  final List<TitikNet> titik;

  /// Judul berwarna ungu (broker asing).
  final bool ungu;

  @override
  Widget build(BuildContext context) {
    final maks = titik
        .map((t) => t.nilai?.abs() ?? 0)
        .fold<double>(0, math.max);
    return Semantics(
      container: true,
      label: judul,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            judul,
            style: ZyText.catatan.copyWith(
              color: ungu ? ZyColors.ml : ZyColors.dim,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          if (titik.isEmpty)
            const Text(teksKosong, style: ZyText.isiTabelAngka)
          else
            SizedBox(
              height: 84,
              child: Row(
                children: [
                  for (final t in titik)
                    Expanded(child: _SelBatang(titik: t, maks: maks)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String _tanggalPendek(DateTime t) => '${t.day}/${t.month}';

/// Teks tooltip dan label pembaca layar untuk satu titik.
String teksTitikNet(TitikNet t) {
  final tgl = _tanggalPendek(t.tanggal);
  return switch (t.jenis) {
    JenisBatang.hilang => '$tgl: tidak ada data, bukan net 0',
    JenisBatang.kosong => t.nilai == null
        ? '$tgl: belum lengkap, nilai $teksKosong'
        : '$tgl: belum lengkap, sementara ${teksNetLot(t.nilai)} lot',
    JenisBatang.terisi => '$tgl: net ${teksNetLot(t.nilai)} lot',
  };
}

class _SelBatang extends StatelessWidget {
  const _SelBatang({required this.titik, required this.maks});

  final TitikNet titik;
  final double maks;

  @override
  Widget build(BuildContext context) {
    final arah = arahNet(titik.nilai);
    final penanda = titik.jenis == JenisBatang.hilang
        ? '–'
        : (titik.nilai == null ? '?' : arah.simbol);
    final teks = teksTitikNet(titik);
    return Tooltip(
      message: teks,
      child: Semantics(
        label: teks,
        excludeSemantics: true,
        child: Column(
          children: [
            Expanded(
              child: CustomPaint(
                size: Size.infinite,
                painter: _PainterBatang(titik: titik, maks: maks),
              ),
            ),
            Text(
              penanda,
              style: ZyText.catatan.copyWith(
                fontSize: 10,
                color: titik.jenis == JenisBatang.terisi ? arah.warna : ZyColors.dim,
              ),
            ),
            Text(
              _tanggalPendek(titik.tanggal),
              maxLines: 1,
              style: ZyText.catatan.copyWith(fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class _PainterBatang extends CustomPainter {
  const _PainterBatang({required this.titik, required this.maks});

  final TitikNet titik;
  final double maks;

  @override
  void paint(Canvas canvas, Size size) {
    final tengah = size.height / 2;
    final garis = Paint()
      ..color = ZyColors.lineControl
      ..strokeWidth = 1;
    final lebar = math.min(size.width - 6, 24.0);
    final kiri = (size.width - lebar) / 2;

    if (titik.jenis == JenisBatang.hilang) {
      // Garis datar abu: tidak ada data (bukan net 0).
      canvas.drawLine(
        Offset(kiri, tengah),
        Offset(kiri + lebar, tengah),
        Paint()
          ..color = ZyColors.mute
          ..strokeWidth = 2,
      );
      return;
    }
    canvas.drawLine(Offset(0, tengah), Offset(size.width, tengah), garis);
    final n = titik.nilai;
    if (n == null || maks <= 0) return;
    final tinggi = (n.abs() / maks).clamp(0.0, 1.0) * (tengah - 2);
    final atas = n >= 0 ? tengah - tinggi : tengah;
    final kotak = Rect.fromLTWH(kiri, atas, lebar, math.max(tinggi, 1));
    final warna = n >= 0 ? ZyColors.up : ZyColors.down;
    if (titik.jenis == JenisBatang.terisi) {
      canvas.drawRect(kotak, Paint()..color = warna.withValues(alpha: 0.85));
    } else {
      canvas.drawRect(
        kotak.deflate(0.5),
        Paint()
          ..color = warna
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(_PainterBatang old) =>
      old.titik != titik || old.maks != maks;
}
