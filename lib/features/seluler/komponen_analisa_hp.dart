/// Potongan bersama segmen Analisa, Rincian, dan strip swing: membuka Rincian,
/// teks tag status, penanda arah, bar posisi harga, dan tanda "mendekati level".
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/seluler/ambang_mendekati.dart';
import '../../core/format/format_angka.dart';
import '../../core/seluler/detail_saham.dart';
import '../../core/seluler/ringkasan_malam.dart';
import '../../core/seluler/teks_ringkasan.dart';
import '../../core/swing/keputusan_swing.dart';
import '../../core/swing/rencana_level.dart';
import '../../core/swing/teks_swing.dart';
import '../../core/swing/umur_analisa.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/models/swing_status.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../swing/data_swing.dart';
import 'data_detail.dart';
import 'data_jurnal_hp.dart';
import 'rute_seluler.dart';
import 'keadaan_notifikasi.dart';

/// Pemilih segmen Analisa | Jurnal (artboard 4 dan 5).
class SegmenAnalisaHp extends ConsumerWidget {
  /// Membuat pemilih.
  const SegmenAnalisaHp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      SegmenSeluler<SegmenAnalisa>(
        pilihan: SegmenAnalisa.values,
        nilai: ref.watch(segmenAnalisaProvider),
        label: (s) => s.label,
        semantik: (s) => 'Segmen ${s.label}',
        onPilih: ref.read(segmenAnalisaProvider.notifier).pilih,
      );
}

/// Membuka Rincian analisa [kode] (R2). Saham terpilih dipasang lebih dulu:
/// dipakai bersama Detail, dan rute yang sama persis tidak memasangnya lagi.
void bukaRincian(BuildContext context, WidgetRef ref, String kode) {
  ref.read(sahamTerpilihProvider.notifier).pilih(kode);
  context.go('$rutAnalisaSeluler?kode=$kode');
}

/// Teks tag status. Kesembilan status punya teks berbeda; status tidak dikenal
/// ditulis "-". [levelBatal] menambah sebab pada "Batal".
String teksTagStatus(LihatStatusSwing lihat, {double? levelBatal}) {
  switch (lihat) {
    case StatusSwingMemuat():
      return 'Memuat status';
    case StatusSwingGalat():
      return 'Status gagal dibaca';
    case StatusSwingBelum():
      return teksBelumDievaluasi;
    case StatusSwingAda(:final status):
      final sebab = sebabBatalDari(
        status: status.status,
        slTanggal: status.slTanggal,
        batalTanggal: status.batalTanggal,
        level: adaNilai(levelBatal) ? teksHarga(levelBatal) : null,
      );
      final nama = namaStatusPendek(status.status);
      return sebab == null
          ? nama
          : '$nama · ${sebab.akhiran.replaceFirst('KENA', 'kena')}';
  }
}

/// Kalimat rincian status sentuhan, sama dengan desktop. [lengkap] menyertakan
/// gap, catatan server, dan keputusan sesudah TP2 atau SL.
String kalimatStatus(SwingStatus s, SwingAnalisa a, {bool lengkap = true}) {
  final rincian = kalimatRincianStatus(
    status: s.status,
    entryTanggal: s.entryTanggal,
    tp1Tanggal: s.tp1Tanggal,
    tp2Tanggal: s.tp2Tanggal,
    slTanggal: s.slTanggal,
    batalTanggal: s.batalTanggal,
    gapTanggal: lengkap ? s.gapTanggal : null,
    gapKeterangan: lengkap ? s.gapKeterangan : null,
    levelBatal: a.levelBatal,
    catatan: lengkap ? s.catatan : null,
  );
  final k = s.keputusan;
  if (!lengkap || k == null) return rincian;
  return '$rincian ${k.label.nama}: ${kalimatKeputusan(k)}';
}

/// Ikon arah analisa; null bila arahnya tidak tercatat.
JenisIkon? ikonArah(ArahSwing? arah) => switch (arah) {
  ArahSwing.naik => JenisIkon.trenNaik,
  ArahSwing.turun => JenisIkon.trenTurun,
  ArahSwing.sideways => JenisIkon.netral,
  null => null,
};

/// Warna arah di atas latar gelap (selalu bersama ikon dan teks).
Color warnaArahHp(ArahSwing? arah) => switch (arah) {
  ArahSwing.naik => WarnaSeluler.naik,
  ArahSwing.turun => WarnaSeluler.turun,
  _ => WarnaSeluler.teks2,
};

/// Ikon tren (atau ◆) dan nama arah.
class ArahHp extends StatelessWidget {
  /// Membuat penanda. [keterangan] ditambahkan sesudah nama arah.
  const ArahHp(
    this.arah, {
    this.ukuran = 13,
    this.warna,
    this.keterangan,
    super.key,
  });

  /// Arah analisa.
  final ArahSwing? arah;

  /// Ukuran huruf.
  final double ukuran;

  /// Warna pengganti (mis. di atas lavender).
  final Color? warna;

  /// Teks tambahan, mis. "keyakinan 3".
  final String? keterangan;

  @override
  Widget build(BuildContext context) {
    final w = warna ?? warnaArahHp(arah);
    final ikon = ikonArah(arah);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (ikon != null) ...[
          IkonSeluler(
            ikon,
            ukuran: MediaQuery.textScalerOf(context).scale(ukuran) * 1.2,
            tebal: 2.6,
            warna: w,
          ),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: Text(
            [namaArahHp(arah), ?keterangan].join(', '),
            style: HurufSeluler.isi(ukuran, berat: FontWeight.w700, warna: w),
          ),
        ),
      ],
    );
  }
}

/// Bahan jarak ke level untuk satu analisa berstatus [s].
({String nama, double nilai, double persen})? jarakLevel(
  SwingAnalisa a,
  SwingStatus s,
  double? tutup,
) =>
    levelTerdekat(pantauDetail((analisa: a, status: StatusSwingAda(s)), tutup));

/// JR8 untuk satu analisa berstatus [s].
bool dekatAmbang(SwingAnalisa a, SwingStatus s, double? tutup, double ambang) =>
    mendekatiAmbang(
      penanda: s.mendekatiLevel == true,
      persen: ambang == ambangBawaan ? null : jarakLevel(a, s, tutup)?.persen,
      ambang: ambang,
    );

/// Nama level di tengah kalimat.
String namaLevelKalimat(String nama) =>
    nama == 'Zona entry' ? 'zona entry' : nama;

/// Tanda "mendekati level": penanda server, atau ambang pilihan (JR8).
/// Jaraknya ditulis dari level dan harga tutup yang sama.
class TandaMendekati extends ConsumerWidget {
  /// Membuat tanda.
  const TandaMendekati({
    required this.analisa,
    required this.status,
    required this.tutup,
    super.key,
  });

  /// Analisa.
  final SwingAnalisa analisa;

  /// Baris status.
  final SwingStatus status;

  /// Harga tutup terakhir.
  final double? tutup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ambang = ref.watch(ambangMendekatiProvider);
    if (!dekatAmbang(analisa, status, tutup, ambang)) {
      return const SizedBox.shrink();
    }
    final level = jarakLevel(analisa, status, tutup);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: WarnaSeluler.kunyitTipis,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const IkonSeluler(
            JenisIkon.bendera,
            ukuran: 18,
            warna: WarnaSeluler.kunyit,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              level == null
                  ? 'Mendekati level, jarak $teksKosong'
                  : '${formatDesimal(level.persen, 1)}% lagi ke '
                        '${namaLevelKalimat(level.nama)}',
              style: HurufSeluler.isi(
                15,
                berat: FontWeight.w700,
                warna: WarnaSeluler.kunyit,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bar mendatar SL sampai TP2 dengan penanda harga (artboard 4).
class BarPosisiHarga extends StatelessWidget {
  /// Membuat bar.
  const BarPosisiHarga({required this.level, required this.harga, super.key});

  /// Lima level analisa.
  final RencanaLevel level;

  /// Harga tutup terakhir; null berarti tanpa penanda.
  final double? harga;

  @override
  Widget build(BuildContext context) {
    final l = level;
    final f = math.min(MediaQuery.textScalerOf(context).scale(12) / 12, 1.6);
    final nilai = [l.sl, l.zonaBawah, l.zonaAtas, l.tp1, l.tp2, ?harga];
    final bawah = nilai.reduce(math.min);
    final rentang = math.max(nilai.reduce(math.max) - bawah, 1e-9);
    final label = HurufSeluler.isi(
      12,
      berat: FontWeight.w700,
      warna: WarnaSeluler.teks3,
      tinggi: 1.2,
    );
    return Semantics(
      container: true,
      image: true,
      label:
          'Posisi harga ${teksHarga(harga)}. SL ${teksHarga(l.sl)}, zona '
          'entry ${teksHarga(l.zonaBawah)} sampai ${teksHarga(l.zonaAtas)}, '
          'TP1 ${teksHarga(l.tp1)}, TP2 ${teksHarga(l.tp2)}',
      excludeSemantics: true,
      child: SizedBox(
        height: 36 + 28 * f,
        child: LayoutBuilder(
          builder: (context, batas) {
            final w = batas.maxWidth;
            double x(double v) => (v - bawah) / rentang * w;
            final atas = 16 * f + 4;
            Widget balok(double dari, double sampai, Color warna) => Positioned(
              left: x(dari),
              width: math.max(x(sampai) - x(dari), 2),
              top: atas,
              height: 18,
              child: ColoredBox(color: warna),
            );
            final lebarLabel = 40 * f;
            final nama = ['SL', 'Entry', 'TP1', 'TP2'];
            final pusat = susunLabel(
              [x(l.sl), x(l.zonaBawah), x(l.tp1), x(l.tp2)],
              tinggi: lebarLabel,
              atas: 0,
              bawah: w,
            );
            final lebarHarga = 64 * f;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: atas,
                  height: 18,
                  child: const DecoratedBox(
                    decoration: ShapeDecoration(
                      color: WarnaSeluler.permukaan3,
                      shape: StadiumBorder(),
                    ),
                  ),
                ),
                balok(
                  l.sl,
                  l.zonaBawah,
                  WarnaSeluler.turun.withValues(alpha: 0.35),
                ),
                balok(l.zonaBawah, l.zonaAtas, WarnaSeluler.lavender),
                balok(l.tp1, l.tp2, WarnaSeluler.naik.withValues(alpha: 0.35)),
                if (harga != null) ...[
                  Positioned(
                    left: x(harga!) - 2,
                    width: 4,
                    top: atas - 8,
                    height: 34,
                    child: const ColoredBox(color: WarnaSeluler.teks),
                  ),
                  Positioned(
                    left: (x(harga!) - lebarHarga / 2).clamp(
                      0,
                      math.max(w - lebarHarga, 0),
                    ),
                    width: lebarHarga,
                    top: 0,
                    child: Center(
                      child: DecoratedBox(
                        decoration: const ShapeDecoration(
                          color: WarnaSeluler.teks,
                          shape: StadiumBorder(),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            teksHarga(harga),
                            maxLines: 1,
                            style: HurufSeluler.isi(
                              12,
                              berat: FontWeight.w800,
                              warna: WarnaSeluler.dasar,
                              tinggi: 1.3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                for (var i = 0; i < nama.length; i++)
                  Positioned(
                    left: pusat[i] - lebarLabel / 2,
                    width: lebarLabel,
                    top: atas + 26,
                    child: Text(
                      nama[i],
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: label,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
