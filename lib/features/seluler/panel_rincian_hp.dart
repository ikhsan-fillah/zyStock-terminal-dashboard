/// Bagian bawah Rincian: dasar argumen, "Batal bila", pemeriksaan data (bisa
/// dibuka-tutup), serta donat hasil dan riwayat analisa saham itu. Isinya sama
/// dengan panel desktop.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show statusSwingProvider;
import '../../core/format/format_angka.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/ringkasan_hasil.dart';
import '../../core/swing/teks_swing.dart';
import '../../data/models/swing_analisa.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../swing/analisa_b/pemeriksaan_analisa_b.dart';
import '../swing/pemeriksaan.dart';
import 'data_analisa_hp.dart';
import 'komponen_analisa_hp.dart';
import 'komponen_ihsg.dart';

TextStyle get _judul => HurufSeluler.judul(20, berat: FontWeight.w700);

TextStyle get _isi => HurufSeluler.isi(15, warna: WarnaSeluler.teks2);

/// "Dasar argumen" per sumber: Teknikal, ML, Broker dan konteks.
class DasarArgumenHp extends StatelessWidget {
  /// Membuat kartu.
  const DasarArgumenHp(this.argumen, {super.key});

  /// Argumen analisa.
  final List<ArgumenSwing> argumen;

  @override
  Widget build(BuildContext context) {
    List<String> teks(Set<SumberArgumen> sumber) => [
      for (final a in argumen)
        if (sumber.contains(a.sumber)) a.teks,
    ];
    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text('Dasar argumen', style: _judul)),
          const SizedBox(height: 10),
          if (argumen.isEmpty)
            Text(teksKosong, style: _isi)
          else
            for (final (nama, isi) in [
              ('Teknikal', teks({SumberArgumen.teknikal})),
              ('ML', teks({SumberArgumen.ml})),
              (
                'Broker dan konteks',
                teks({SumberArgumen.broker, SumberArgumen.konteks}),
              ),
            ]) ...[
              const SizedBox(height: 4),
              TagSeluler(nama),
              const SizedBox(height: 6),
              if (isi.isEmpty)
                Text(teksKosong, style: _isi)
              else
                for (final t in isi) Text(t, style: _isi),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

/// Kotak "Batal bila" bergaris merah, dengan keterangan "bukan saran".
class BatalBilaHp extends StatelessWidget {
  /// Membuat kotak.
  const BatalBilaHp(this.syarat, {required this.ruleVersion, super.key});

  /// `syarat_batal`.
  final String? syarat;

  /// `rule_version` analisa, untuk memilih keterangan data yang dipakai.
  final String? ruleVersion;

  @override
  Widget build(BuildContext context) {
    final butir = butirSyaratBatal(syarat);
    final gaya = HurufSeluler.isi(15);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        border: Border.all(
          color: WarnaSeluler.turun.withValues(alpha: 0.45),
          width: 2,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Batal bila',
              style: HurufSeluler.isi(
                15,
                berat: FontWeight.w800,
                warna: WarnaSeluler.turun,
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (butir.isEmpty)
            Text(teksKosong, style: gaya)
          else if (butir.length == 1)
            Text(butir.single, style: gaya)
          else
            for (final b in butir) Text('• $b', style: gaya),
          const SizedBox(height: 10),
          Text(
            keteranganHasilUntuk(ruleVersion),
            style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
          ),
        ],
      ),
    );
  }
}

/// "Pemeriksaan data": keadaan data SEKARANG, dari pemeriksaan yang sama dengan
/// desktop, ditambah status swing. Dimatikan dan ditunda tidak ikut dihitung.
class PemeriksaanHp extends ConsumerStatefulWidget {
  /// Membuat kartu.
  const PemeriksaanHp(this.kode, {super.key});

  /// Saham.
  final String kode;

  @override
  ConsumerState<PemeriksaanHp> createState() => _PemeriksaanHpState();
}

class _PemeriksaanHpState extends ConsumerState<PemeriksaanHp> {
  bool _terbuka = true;

  @override
  Widget build(BuildContext context) {
    // Berita dan Teknikal saham dari data nyata, sama dengan desktop
    // (putusan Ikhsan 17 Des 2026: berita dipakai, baris HP ikut diperbaiki).
    final periksa = ref.watch(pemeriksaanAnalisaBProvider(widget.kode));
    final swing = ref.watch(statusSwingProvider);
    final baris = [
      ...periksa.baris,
      BarisPeriksa(
        label: 'Status swing',
        status: swing.hasError ? FreshnessStatus.kosong : swing.value?.status,
        tagLabel: swing.hasError ? 'GAGAL DIBACA' : null,
        keterangan: swing.hasError
            ? 'Status sentuhan gagal dibaca.'
            : swing.value?.keterangan ?? 'Memuat…',
      ),
    ];
    final dihitung = [
      for (final b in baris)
        if (b.status != FreshnessStatus.dimatikan) b,
    ];
    final segar = dihitung
        .where((b) => b.status == FreshnessStatus.segar)
        .length;
    final ringkas = '$segar dari ${dihitung.length}';
    void balik() => setState(() => _terbuka = !_terbuka);

    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            button: true,
            expanded: _terbuka,
            label: 'Pemeriksaan data, $ringkas segar',
            excludeSemantics: true,
            onTap: balik,
            child: InkWell(
              onTap: balik,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Text('Pemeriksaan data', style: _judul),
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      children: [
                        TagSeluler(
                          ringkas,
                          latar: segar == dihitung.length
                              ? WarnaSeluler.naikTipis
                              : WarnaSeluler.kunyitTipis,
                          warna: segar == dihitung.length
                              ? WarnaSeluler.naik
                              : WarnaSeluler.kunyit,
                        ),
                        Text(
                          _terbuka ? 'Tutup' : 'Buka',
                          style: HurufSeluler.isi(
                            13,
                            berat: FontWeight.w800,
                            warna: WarnaSeluler.lavender,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_terbuka)
            for (final b in baris) _BarisData(b),
        ],
      ),
    );
  }
}

class _BarisData extends StatelessWidget {
  const _BarisData(this.baris);

  final BarisPeriksa baris;

  @override
  Widget build(BuildContext context) {
    final s = baris.status;
    final nama = baris.tagLabel ?? (s == null ? 'MEMUAT' : namaStatus(s));
    // Label dan tag ditulis huruf biasa di HP.
    final tag = '${nama[0]}${nama.substring(1).toLowerCase()}';
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: s == null
                  ? const SizedBox.square(dimension: 12)
                  : BentukStatus(s, warna: warnaStatus(s)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${baris.label}: $tag',
                    style: HurufSeluler.isi(15, berat: FontWeight.w600),
                  ),
                  Text(
                    // Akibat soal salin permintaan hanya berlaku di desktop.
                    baris.keterangan.replaceFirst(akibatTanpaHarga, ''),
                    style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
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

Color _warnaHasil(HasilSwing h) => switch (h) {
  HasilSwing.tp1 => WarnaSeluler.naik,
  HasilSwing.tp2 => WarnaSeluler.lavender,
  HasilSwing.cutLoss => WarnaSeluler.turun,
  HasilSwing.sideways => WarnaSeluler.teks3,
  HasilSwing.berjalan => WarnaSeluler.permukaan3,
};

const List<(HasilSwing, String)> _legenda = [
  (HasilSwing.tp1, 'TP1 tercapai'),
  (HasilSwing.tp2, 'TP2 tercapai'),
  (HasilSwing.sideways, 'Sideways'),
  (HasilSwing.cutLoss, 'Cut loss'),
];

class _Donat extends CustomPainter {
  const _Donat(this.ringkasan);

  final RingkasanHasil ringkasan;

  @override
  void paint(Canvas canvas, Size size) {
    final kotak = (Offset.zero & size).deflate(9);
    var mulai = -math.pi / 2;
    for (final (h, _) in _legenda) {
      final sapu = ringkasan.cacah(h) / ringkasan.selesai * 2 * math.pi;
      if (sapu <= 0) continue;
      canvas.drawArc(
        kotak,
        mulai,
        sapu,
        false,
        Paint()
          ..color = _warnaHasil(h)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 18,
      );
      mulai += sapu;
    }
  }

  @override
  bool shouldRepaint(_Donat lama) => lama.ringkasan != ringkasan;
}

/// "Hasil dan riwayat": donat hasil selesai (dari `swing_analisa.hasil`, jadi
/// terlewat, batal, kedaluwarsa, dan ambigu tidak ikut) dan riwayat analisa.
class HasilRiwayatHp extends ConsumerWidget {
  /// Membuat kartu.
  const HasilRiwayatHp(this.kode, {super.key});

  /// Saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final riwayat = ref.watch(riwayatAnalisaHpProvider(kode));
    final r = hitungRingkasanHasil([for (final b in riwayat) b.analisa.hasil]);
    // Antrean sama dengan segmen Analisa: yang sudah punya pengganti keluar.
    final digantikan = <String>{
      for (final b in riwayat) ?b.analisa.menggantikanId,
    };
    return KartuSeluler(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text('Hasil dan riwayat $kode', style: _judul),
          ),
          const SizedBox(height: 8),
          if (r.selesai == 0) ...[
            Text(teksKosong, style: HurufSeluler.judul(32)),
            Text('Belum ada hasil selesai.', style: _isi),
          ] else ...[
            Center(
              child: Semantics(
                container: true,
                image: true,
                label: [
                  '${r.selesai} analisa selesai',
                  for (final (h, nama) in _legenda) '$nama ${r.cacah(h)}',
                ].join(', '),
                excludeSemantics: true,
                child: SizedBox.square(
                  dimension: 140,
                  child: CustomPaint(
                    painter: _Donat(r),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(26),
                        child: FittedBox(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                formatInt(r.selesai),
                                style: HurufSeluler.judul(32),
                              ),
                              Text(
                                'selesai',
                                style: HurufSeluler.isi(
                                  13,
                                  warna: WarnaSeluler.teks3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            for (final (h, nama) in _legenda)
              MergeSemantics(
                child: Row(
                  children: [
                    Container(width: 10, height: 10, color: _warnaHasil(h)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(nama, style: _isi)),
                    Text(
                      '${formatInt(r.cacah(h))} · '
                      '${formatDesimal(r.persen(h), 0)}%',
                      style: HurufSeluler.isi(15, berat: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            if (r.nKecil) ...[
              const SizedBox(height: 8),
              Text(
                pesanNKecil(r.selesai),
                style: HurufSeluler.isi(13, warna: WarnaSeluler.kunyit),
              ),
            ],
          ],
          if (r.berjalan > 0)
            Text(
              pesanMasihBerjalan(r.berjalan),
              style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
            ),
          const SizedBox(height: 8),
          // Definisi hasil belum disetujui (Q6).
          const Align(
            alignment: Alignment.centerLeft,
            child: TagSeluler('Definisi hasil USULAN'),
          ),
          const SizedBox(height: 8),
          for (final b in riwayat)
            _BarisRiwayat(
              b,
              tampilkanKalimat:
                  (b.baris?.status.menuntutKeputusan ?? false) &&
                  !digantikan.contains(b.analisa.id),
            ),
        ],
      ),
    );
  }
}

class _BarisRiwayat extends StatelessWidget {
  const _BarisRiwayat(this.baris, {required this.tampilkanKalimat});

  final BarisAnalisaHp baris;
  final bool tampilkanKalimat;

  @override
  Widget build(BuildContext context) {
    final a = baris.analisa;
    final s = baris.baris;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: WarnaSeluler.garis)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  children: [
                    Text(
                      tanggalPendek(a.tanggal),
                      style: HurufSeluler.isi(15, berat: FontWeight.w800),
                    ),
                    ArahHp(a.arah),
                  ],
                ),
                TagSeluler(
                  teksTagStatus(baris.status, levelBatal: a.levelBatal),
                  latar: s?.status.menuntutKeputusan ?? false
                      ? WarnaSeluler.kunyit
                      : WarnaSeluler.permukaan2,
                  warna: s?.status.menuntutKeputusan ?? false
                      ? WarnaSeluler.dasar
                      : WarnaSeluler.teks2,
                ),
              ],
            ),
            if (tampilkanKalimat && s != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(kalimatStatus(s, a), style: _isi),
              ),
          ],
        ),
      ),
    );
  }
}
