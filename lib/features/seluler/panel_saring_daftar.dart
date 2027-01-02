/// Daftar Sinyal naik, Sinyal turun, dan Perhatian di halaman Saring (MR1,
/// MR2). Label dan skor dari penutupan; siang hanya harga dan persen.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/buy_sell/siang.dart' show ubahSiang;
import '../../core/format/format_angka.dart';
import '../../core/orbit/orbit_model.dart';
import '../../core/seluler/daftar_saham.dart';
import '../../core/seluler/saring.dart';
import '../../core/seluler/waktu_wib.dart' show jamWib;
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/catatan_maju.dart' show LingkupDaftar;
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/tahan_intip.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_daftar_saham.dart';
import 'komponen_ihsg.dart';
import 'lembar_intip.dart';
import 'mekar_seluler.dart';
import 'panel_pasar_siang.dart' show PesanSiang;
import 'panel_saring_ihsg.dart';

/// Urutan daftar (MR2).
enum UrutSaring {
  /// Skor paling kuat ke arah saringan.
  terkuat('Label terkuat'),

  /// Persen naik terbesar.
  naik('Naik'),

  /// Persen turun terbesar.
  turun('Turun'),

  /// Abjad.
  kode('Kode');

  const UrutSaring(this.label);

  /// Tulisan pil.
  final String label;
}

/// Harga satu baris: siang bila dipakai, selain itu penutupan.
typedef HargaSaring = ({
  double? harga,
  double? persen,
  String? jam,
  bool janggal,
});

/// MR1. Hanya harga dan persen yang mengikuti harga siang.
HargaSaring hargaSaring(OrbitSaham s, DataSiang? siang) {
  if (siang == null) {
    final h = s.pada(0);
    return (harga: h?.tutup, persen: h?.ubahPct, jam: null, janggal: false);
  }
  final h = siang.harga[s.kode];
  if (h == null || kunciHari(h.tanggal) != kunciHari(siang.hariIni)) {
    return (harga: null, persen: null, jam: null, janggal: false);
  }
  return (
    harga: h.janggal ? null : h.harga,
    persen: h.janggal ? null : ubahSiang(h),
    jam: jamWib(h.waktuHarga),
    janggal: h.janggal,
  );
}

/// MR2. Menyusun [daftar] menurut [urut]. Label terkuat: skor dibagi maks ke
/// arah saringan; Perhatian memakai urutan bawaannya.
List<OrbitSaham> urutSaring(
  List<OrbitSaham> daftar,
  UrutSaring urut,
  PilihanSaring pilihan,
  Map<String, HargaSaring> harga,
) {
  if (urut == UrutSaring.terkuat) {
    if (pilihan == PilihanSaring.perhatian) return daftar;
    final arah = pilihan == PilihanSaring.sinyalTurun ? -1 : 1;
    double kuat(OrbitSaham s) => (s.pada(0)?.sinyal?.rasio ?? -2) * arah;
    return [...daftar]..sort((a, b) {
      final c = kuat(b).compareTo(kuat(a));
      return c != 0 ? c : a.kode.compareTo(b.kode);
    });
  }
  final peta = {for (final s in daftar) s.kode: s};
  return [
    for (final k in urutDaftar(
      [for (final s in daftar) (kode: s.kode, persen: harga[s.kode]?.persen)],
      switch (urut) {
        UrutSaring.naik => UrutDaftar.naik,
        UrutSaring.turun => UrutDaftar.turun,
        _ => UrutDaftar.kode,
      },
    ))
      peta[k]!,
  ];
}

/// Ringkasan, segmen daftar, urutan, dan baris.
class IsiSaringSinyal extends ConsumerStatefulWidget {
  /// Membuat isi.
  const IsiSaringSinyal(
    this.data, {
    required this.pilihan,
    this.redup = false,
    super.key,
  });

  /// Snapshot Orbit.
  final OrbitSnapshot data;

  /// Chip aktif (bukan broker).
  final PilihanSaring pilihan;

  /// Data basi.
  final bool redup;

  @override
  ConsumerState<IsiSaringSinyal> createState() => _IsiSaringSinyalState();
}

class _IsiSaringSinyalState extends ConsumerState<IsiSaringSinyal> {
  LingkupDaftar _daftar = LingkupDaftar.semua;
  UrutSaring _urut = UrutSaring.terkuat;

  @override
  Widget build(BuildContext context) {
    final pilihan = widget.pilihan;
    final jam = ref.watch(jamSiangProvider);
    final siang = jam == null ? null : ref.watch(siangProvider);
    final anggota = _daftar == LingkupDaftar.semua
        ? null
        : ref.watch(kodeDaftarProvider(_daftar)).value?.toSet() ??
              const <String>{};
    final semua = [
      for (final s in daftarSaring(widget.data, pilihan))
        if (anggota == null || anggota.contains(s.kode)) s,
    ];
    final harga = {for (final s in semua) s.kode: hargaSaring(s, siang)};
    final urut = urutSaring(semua, _urut, pilihan, harga);
    final janggal = [
      for (final s in semua)
        if (harga[s.kode]!.janggal) s.kode,
    ];
    var naik = 0, turun = 0, ada = 0;
    for (final h in harga.values) {
      final p = h.persen;
      if (p == null) continue;
      ada++;
      if (p > 0) naik++;
      if (p < 0) turun++;
    }
    final tanggal = widget.data.tanggalAcuan;
    final kapan = tanggal == null ? '-' : tanggalSingkat(tanggal);
    final latar = switch (pilihan) {
      PilihanSaring.sinyalNaik => WarnaSeluler.naik,
      PilihanSaring.sinyalTurun => WarnaSeluler.turun,
      _ => WarnaSeluler.kunyit,
    };
    final tebal = HurufSeluler.isi(
      15,
      berat: FontWeight.w800,
      warna: WarnaSeluler.dasar,
    );
    final rinci = siang == null
        ? 'saham.'
        : ada == 0
        ? 'saham. Hari ini -'
        : 'saham. Hari ini\n$naik naik, $turun turun';
    final kepalaKolom = HurufSeluler.isi(13, warna: WarnaSeluler.teks3);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: latar,
            borderRadius: BorderRadius.circular(BentukSeluler.radiusHero),
          ),
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${pilihan.label} menurut penutupan $kapan',
                  style: tebal,
                ),
                Wrap(
                  spacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${semua.length}',
                      style: HurufSeluler.judul(72, warna: WarnaSeluler.dasar),
                    ),
                    Text(rinci, style: tebal),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (janggal.isNotEmpty) ...[
          const SizedBox(height: 14),
          PesanSiang(
            'Harga ${janggal.join(', ')} janggal, menunggu penutupan. '
            'Persennya tidak dihitung.',
          ),
        ],
        const SizedBox(height: 16),
        SegmenSeluler<LingkupDaftar>(
          pilihan: urutanDaftar,
          nilai: _daftar,
          label: (l) {
            final n = ref.watch(kodeDaftarProvider(l)).value?.length;
            return n == null ? namaDaftar(l) : '${namaDaftar(l)} $n';
          },
          onPilih: (l) => setState(() => _daftar = l),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final u in UrutSaring.values)
              ChipPil(
                label: u.label,
                terpilih: u == _urut,
                onTekan: () => setState(() => _urut = u),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text('Label, $kapan', style: kepalaKolom),
              Text(
                jam == null ? 'Penutupan $kapan' : 'Harga ${jamWib(jam)}',
                style: kepalaKolom,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        if (urut.isEmpty)
          KartuKeadaan(teksSaringKosong(pilihan))
        else
          Material(
            color: WarnaSeluler.permukaan,
            borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < urut.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, color: WarnaSeluler.garis),
                  _Baris(
                    urut[i],
                    harga[urut[i].kode]!,
                    pilihan: pilihan,
                    redup: widget.redup,
                    onBuka: (kode) => bukaDetail(context, ref, kode),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 12),
        Text(
          'Label tidak berubah siang hari. Yang berubah hanya harga dan '
          'persennya.',
          textAlign: TextAlign.center,
          style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
        ),
      ],
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris(
    this.saham,
    this.harga, {
    required this.pilihan,
    required this.redup,
    required this.onBuka,
  });

  final OrbitSaham saham;
  final HargaSaring harga;
  final PilihanSaring pilihan;
  final bool redup;
  final ValueChanged<String> onBuka;

  @override
  Widget build(BuildContext context) {
    final h = saham.pada(0);
    final sinyal = h?.sinyal;
    final teksHarga = formatHarga(harga.harga);
    final arah = ArahHarga.dari(harga.persen);
    final perhatian = pilihan == PilihanSaring.perhatian;
    final ket = perhatian || sinyal == null || !sinyal.terhitung
        ? keteranganSaring(pilihan, h)
        : 'skor ${sinyal.skor! > 0 ? '+' : ''}'
              '${formatInt(sinyal.skor!)} dari ${sinyal.maks}';
    final tinta = redup ? WarnaSeluler.teks2 : WarnaSeluler.teks;
    return SumberMekar(
      kode: saham.kode,
      child: Semantics(
        container: true,
        button: true,
        label: [
          saham.kode,
          harga.janggal ? 'harga janggal' : 'harga $teksHarga',
          if (arah != null) '${arah.kata} ${formatPersen(harga.persen, 2)}',
          ket,
        ].join(', '),
        excludeSemantics: true,
        onTap: () => onBuka(saham.kode),
        onLongPress: () => tampilkanIntip(context, saham.kode),
        child: TahanIntip(
          onTahan: (t) => tampilkanIntip(context, saham.kode, titik: t),
          child: InkWell(
            onTap: () => onBuka(saham.kode),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          saham.kode,
                          style: HurufSeluler.judul(19, warna: tinta),
                        ),
                        if (harga.jam != null)
                          Text(
                            harga.jam!,
                            style: HurufSeluler.isi(
                              13,
                              warna: WarnaSeluler.teks3,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!perhatian && sinyal != null)
                          SizedBox(
                            height: 34,
                            child: CustomPaint(
                              painter: _PelukisKomponen([
                                for (final k in sinyal.komponen) k.nilai,
                              ]),
                            ),
                          ),
                        Text(
                          ket,
                          style: HurufSeluler.isi(
                            13,
                            warna: WarnaSeluler.teks3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          harga.janggal ? 'janggal' : teksHarga,
                          style: HurufSeluler.judul(
                            17,
                            berat: FontWeight.w700,
                            warna: tinta,
                          ),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: TeksPerubahan(
                            persen: harga.persen,
                            ukuran: 13,
                            warna: redup ? WarnaSeluler.teks2 : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// MR2. Satu batang per komponen: ke atas mendukung naik, ke bawah mendukung
/// turun, netral atau tak terhitung berupa titik.
class _PelukisKomponen extends CustomPainter {
  const _PelukisKomponen(this.nilai);

  final List<int?> nilai;

  @override
  void paint(Canvas canvas, Size size) {
    if (nilai.isEmpty) return;
    final tengah = size.height / 2;
    final lebar = size.width / nilai.length;
    canvas.drawLine(
      Offset(0, tengah),
      Offset(size.width, tengah),
      Paint()
        ..color = WarnaSeluler.garis
        ..strokeWidth = 1,
    );
    for (var i = 0; i < nilai.length; i++) {
      final n = nilai[i] ?? 0;
      final kiri = i * lebar + 1.5;
      final kanan = (i + 1) * lebar - 1.5;
      canvas.drawRect(
        n > 0
            ? Rect.fromLTRB(kiri, 3, kanan, tengah)
            : n < 0
            ? Rect.fromLTRB(kiri, tengah, kanan, size.height - 3)
            : Rect.fromLTRB(kiri, tengah - 2, kanan, tengah + 2),
        Paint()
          ..color = n > 0
              ? WarnaSeluler.naik
              : n < 0
              ? WarnaSeluler.turun
              : WarnaSeluler.teks3,
      );
    }
  }

  @override
  bool shouldRepaint(_PelukisKomponen lama) => lama.nilai != nilai;
}
