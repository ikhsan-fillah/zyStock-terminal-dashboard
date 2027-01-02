/// Rincian analisa (artboard 6, `/analisa?kode=BBCA`): analisa terbaru saham
/// terpilih. Seluruhnya hanya baca (K4): tidak ada level yang bisa diubah dan
/// tidak ada tombol minta atau salin analisa.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/app_config.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/detail_saham.dart';
import '../../core/swing/istilah_swing.dart';
import '../../core/swing/keputusan_swing.dart';
import '../../core/swing/permintaan.dart' show pesanIndeksBukanSaham;
import '../../core/swing/teks_swing.dart';
import '../../core/swing/umur_analisa.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/models/swing_status.dart';
import '../../data/repositories/providers.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../swing/data_swing.dart';
import 'data_analisa_hp.dart';
import 'data_detail.dart';
import 'grafik_candle.dart';
import 'halaman_tab.dart';
import 'kartu_chart.dart';
import 'komponen_analisa_hp.dart';
import 'komponen_ihsg.dart';
import 'kontrol_cache.dart';
import 'layar_chart_penuh.dart';
import 'panel_rincian_hp.dart';
import 'rute_seluler.dart';
import 'tangga_level_hp.dart';

/// Rincian analisa saham [kode].
class LayarRincianHp extends ConsumerWidget {
  /// Membuat layar.
  const LayarRincianHp(this.kode, {super.key});

  /// Saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contoh = ref.watch(appConfigProvider).mode == ModeData.sample;
    final terbaru = isIndeks(kode)
        ? const AsyncData<SwingAnalisa?>(null)
        : ref.watch(swingTerbaruProvider(kode));
    final analisa = terbaru.value;
    final lihat = analisa == null
        ? null
        : ref.watch(statusAnalisaSwingProvider(analisa.id));
    void coba() =>
        segarkanSemua(ProviderScope.containerOf(context, listen: false));

    final bagian = <Widget>[];
    if (isIndeks(kode)) {
      bagian.add(
        const KartuKeadaan(pesanIndeksBukanSaham, judul: 'Hanya untuk saham'),
      );
    } else if (analisa == null && terbaru.hasError) {
      bagian.add(KartuKeadaan('Analisa swing gagal dibaca.', onCoba: coba));
    } else if (analisa == null && terbaru.isLoading) {
      bagian.add(const KartuTunggu(tinggi: 320));
    } else if (analisa == null) {
      bagian.add(
        KartuKeadaan(
          'Belum pernah ada analisa swing untuk $kode. Analisa dibuat di '
          'laptop.',
          judul: 'Belum ada analisa',
        ),
      );
    } else {
      bagian.addAll(_isi(context, ref, analisa, lihat!, coba));
      bagian.add(
        Text(
          'Level tidak bisa diubah di HP.${contoh ? ' Data contoh.' : ''}',
          textAlign: TextAlign.center,
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
      );
    }

    return HalamanTab(
      judul: 'Rincian analisa',
      kepalaKhusus: _Kepala(
        kode: kode,
        analisa: analisa,
        lihat: lihat,
        contoh: contoh,
      ),
      bagian: bagian,
    );
  }

  List<Widget> _isi(
    BuildContext context,
    WidgetRef ref,
    SwingAnalisa a,
    LihatStatusSwing lihat,
    VoidCallback coba,
  ) {
    final hasil = ref.watch(dataDetailProvider(kode));
    // Data saham lain tidak pernah ditampilkan di bawah kode yang baru.
    final nilai = hasil.value?.data.kode == kode ? hasil.value : null;
    final umur = umurDari(nilai?.data, a);
    final tutup = tutupDari(nilai?.data);
    final baris = switch (lihat) {
      StatusSwingAda(:final status) => status,
      _ => null,
    };
    return [
      _Keputusan(analisa: a, umur: umur),
      _KartuStatus(analisa: a, lihat: lihat, umur: umur, onCoba: coba),
      TanggaLevelHp(
        key: ValueKey('tangga-$kode'),
        analisa: a,
        status: baris,
        tutup: tutup,
      ),
      if (nilai == null && hasil.hasError && !hasil.isLoading)
        KartuKeadaan('Data harga belum bisa dimuat.', onCoba: coba)
      else if (nilai == null)
        const KartuTunggu(tinggi: 320)
      else if (nilai.data.kosong)
        const KartuKeadaan(
          'Belum ada data harga untuk saham ini.',
          judul: 'Belum ada data',
        )
      else
        _ChartSwing(hasil: nilai, swing: (analisa: a, status: lihat)),
      DasarArgumenHp(a.argumen),
      BatalBilaHp(a.syaratBatal, ruleVersion: a.ruleVersion),
      PemeriksaanHp(kode, key: ValueKey('periksa-$kode')),
      HasilRiwayatHp(kode),
    ];
  }
}

class _Kepala extends StatelessWidget {
  const _Kepala({
    required this.kode,
    required this.analisa,
    required this.lihat,
    required this.contoh,
  });

  final String kode;
  final SwingAnalisa? analisa;
  final LihatStatusSwing? lihat;
  final bool contoh;

  @override
  Widget build(BuildContext context) {
    final a = analisa;
    final l = lihat;
    final tag = l == null
        ? null
        : TagSeluler(
            teksTagStatus(l, levelBatal: a?.levelBatal),
            latar: WarnaSeluler.lavender,
            warna: WarnaSeluler.dasar,
          );
    final besar = teksBesar(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            TombolBulat(
              ikon: JenisIkon.kembali,
              label: 'Kembali ke Analisa',
              onTekan: () => context.go(rutAnalisaSeluler),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      labelKode(kode),
                      style: HurufSeluler.isi(17, berat: FontWeight.w800),
                    ),
                  ),
                  Text(
                    a == null
                        ? 'Analisa $teksKosong'
                        : 'Analisa ${formatTanggal(a.tanggal)}',
                    style: HurufSeluler.isi(
                      13,
                      berat: FontWeight.w600,
                      warna: WarnaSeluler.teks3,
                    ),
                  ),
                ],
              ),
            ),
            if (tag != null && !besar) ...[const SizedBox(width: 8), tag],
          ],
        ),
        if (tag != null && besar) ...[const SizedBox(height: 8), tag],
        if (contoh)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: TagSeluler('Data contoh'),
          ),
      ],
    );
  }
}

/// Blok "Keputusan Claude": arah, keyakinan, dan gerak harga sejak analisa.
class _Keputusan extends StatelessWidget {
  const _Keputusan({required this.analisa, required this.umur});

  final SwingAnalisa analisa;
  final UmurAnalisa? umur;

  @override
  Widget build(BuildContext context) {
    final a = analisa;
    final ikon = ikonArah(a.arah);
    final k = a.keyakinan;
    final u = umur;
    final kecil = HurufSeluler.isi(
      13,
      berat: FontWeight.w700,
      warna: WarnaSeluler.teks2,
    );
    Widget petak(List<Widget> isi) => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: WarnaSeluler.dasar,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: isi,
      ),
    );

    return KartuSeluler(
      warna: WarnaSeluler.lavender,
      radius: 32,
      isi: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Keputusan Claude',
            style: HurufSeluler.isi(
              15,
              berat: FontWeight.w700,
              warna: WarnaSeluler.dasar,
            ),
          ),
          const SizedBox(height: 12),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: MergeSemantics(
              child: Row(
                children: [
                  if (ikon != null) ...[
                    IkonSeluler(
                      ikon,
                      ukuran: 48,
                      tebal: 2.6,
                      warna: WarnaSeluler.dasar,
                    ),
                    const SizedBox(width: 12),
                  ],
                  Text(
                    namaArahHp(a.arah),
                    style: HurufSeluler.judul(48, warna: WarnaSeluler.dasar),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          DuaKolom(
            kiri: Semantics(
              container: true,
              label:
                  'Keyakinan ${k ?? 'tidak ada data'} dari '
                  '$jumlahTingkatKeyakinan, ${labelKeyakinan(k)}, menilai '
                  'rencana',
              excludeSemantics: true,
              child: petak([
                Text('Keyakinan', style: kecil),
                const SizedBox(height: 6),
                Text(
                  k == null ? teksKosong : '$k/$jumlahTingkatKeyakinan',
                  style: HurufSeluler.judul(24),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 5,
                  children: [
                    for (var i = 1; i <= jumlahTingkatKeyakinan; i++)
                      Container(
                        width: 13,
                        height: 13,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: k != null && i <= k
                              ? WarnaSeluler.lavender
                              : null,
                          border: k != null && i <= k
                              ? null
                              : Border.all(color: WarnaSeluler.teks3, width: 2),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text('${labelKeyakinan(k)}, menilai rencana', style: kecil),
              ]),
            ),
            kanan: MergeSemantics(
              child: petak([
                Text('Sejak analisa', style: kecil),
                const SizedBox(height: 6),
                if (u == null)
                  Text(teksKosong, style: HurufSeluler.judul(24))
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      children: [
                        PenandaArah(_arahDari(u.persenGerak), ukuran: 22),
                        const SizedBox(width: 6),
                        Text(
                          formatPersen(u.persenGerak, 1),
                          style: HurufSeluler.judul(
                            24,
                            warna: _arahDari(u.persenGerak).warna,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  u == null
                      ? 'Hari bursa $teksKosong'
                      : '${formatInt(u.hariBursa)} hari bursa',
                  style: kecil,
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Arah gerak harga dari persen.
ArahHarga _arahDari(double persen) => persen > 0
    ? ArahHarga.naik
    : persen < 0
    ? ArahHarga.turun
    : ArahHarga.netral;

/// Status sentuhan dan satu baris harga sejak analisa; gap dan catatan server
/// ditulis sendiri bila ada.
class _KartuStatus extends StatelessWidget {
  const _KartuStatus({
    required this.analisa,
    required this.lihat,
    required this.umur,
    required this.onCoba,
  });

  final SwingAnalisa analisa;
  final LihatStatusSwing lihat;
  final UmurAnalisa? umur;
  final VoidCallback onCoba;

  @override
  Widget build(BuildContext context) {
    final l = lihat;
    final s = l is StatusSwingAda ? l.status : null;
    final kuning = s?.perluKeputusan ?? false;
    final warna = kuning ? WarnaSeluler.kunyit : WarnaSeluler.teks;
    final gaya = HurufSeluler.isi(15, berat: FontWeight.w600, warna: warna);
    final kecil = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);
    final utama = switch (l) {
      StatusSwingAda(:final status) => kalimatStatus(
        status,
        analisa,
        lengkap: false,
      ),
      StatusSwingBelum() => '$teksBelumDievaluasi.',
      StatusSwingMemuat() => 'Memuat status…',
      StatusSwingGalat() => 'Status sentuhan tidak bisa dibaca saat ini.',
    };
    // Tanpa baris status, desktop memakai peringatan umur; HP juga.
    final harga = s == null ? pesanUmurAnalisa(umur) : kalimatHargaHp(umur);
    return MergeSemantics(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: kuning ? WarnaSeluler.kunyitTipis : WarnaSeluler.permukaan,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (kuning)
              Text(
                'Perlu keputusan',
                style: HurufSeluler.isi(
                  13,
                  berat: FontWeight.w800,
                  warna: warna,
                ),
              ),
            Text(utama, style: gaya),
            if (s?.keputusan case final k?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  'Keputusan: ${k.label.nama}. ${kalimatKeputusan(k)}',
                  style: gaya,
                ),
              ),
            if (harga != null) Text(harga, style: gaya),
            if (s != null && teksGap(s) != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(teksGap(s)!, style: kecil),
              ),
            if (s?.catatan?.trim().isNotEmpty ?? false)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Catatan: ${s!.catatan!.trim()}', style: kecil),
              ),
            if (l is StatusSwingGalat) ...[
              const SizedBox(height: 10),
              TombolPil(
                label: 'Coba lagi',
                ikon: JenisIkon.ulang,
                onTekan: onCoba,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// "Harga naik +8,8% sejak analisa (7 hari bursa)." Null bila umurnya tidak
/// diketahui atau belum ada hari bursa sejak analisa (aturan desktop).
String? kalimatHargaHp(UmurAnalisa? umur) {
  if (umur == null || umur.hariBursa < 1) return null;
  final g = umur.persenGerak;
  final kata = g > 0 ? 'naik' : (g < 0 ? 'turun' : 'tetap');
  return 'Harga $kata ${formatPersen(g, 1)} sejak analisa '
      '(${umur.hariBursa} hari bursa).';
}

/// Gap harga dari `gap_tanggal` dan `gap_keterangan`; null bila keduanya
/// kosong. Nilai yang tidak dikenal ditulis apa adanya.
String? teksGap(SwingStatus s) {
  final ket = s.gapKeterangan?.trim();
  if (s.gapTanggal == null && (ket == null || ket.isEmpty)) return null;
  final isi = switch (ket) {
    SwingStatus.gapBukaDiBawahSl => 'buka di bawah SL',
    SwingStatus.gapBukaDiAtasTp1 => 'buka di atas TP1',
    null || '' => teksKosong,
    _ => ket,
  };
  final t = s.gapTanggal;
  return 'Gap ${t == null ? teksKosong : tanggalPendek(t)}: $isi';
}

/// Chart candle dengan garis level, gerakan sama dengan Detail.
class _ChartSwing extends StatelessWidget {
  const _ChartSwing({required this.hasil, required this.swing});

  final DataDetail hasil;
  final SwingDetail swing;

  @override
  Widget build(BuildContext context) => Consumer(
    builder: (context, ref, _) {
      final zona = teksZonaEntry(swing);
      return KartuSeluler(
        isi: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Chart swing',
                      style: HurufSeluler.judul(20, berat: FontWeight.w700),
                    ),
                  ),
                ),
                TombolBulat(
                  ikon: JenisIkon.perbesar,
                  latar: WarnaSeluler.permukaan2,
                  label: 'Chart layar penuh',
                  onTekan: () => context.push(rutChartSeluler),
                ),
              ],
            ),
            const SizedBox(height: 6),
            OhlcDetail(hasil.data),
            const SizedBox(height: 8),
            SizedBox(
              height: tinggiChartKartu(ref.watch(konfigDetailProvider)),
              child: GrafikCandle(
                hasil: hasil,
                label: labelChart(hasil.data),
                swing: swing,
                // MC1, MT1: tanda hanya di chart Detail dan layar penuh.
                tanda: false,
              ),
            ),
            if (zona != null) ...[
              const SizedBox(height: 8),
              Text(zona, style: HurufSeluler.isi(13, berat: FontWeight.w700)),
            ],
          ],
        ),
      );
    },
  );
}
