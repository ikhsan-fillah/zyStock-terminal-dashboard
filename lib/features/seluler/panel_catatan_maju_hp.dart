/// Sub halaman "Catatan maju" (MM1 sampai MM4; CM14 sampai CM31). Tidak
/// memakai harga siang (CM38).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/buy_sell/calon.dart';
import '../../core/buy_sell/titik_balik.dart';
import '../../core/format/format_angka.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/catatan_maju.dart';
import '../../data/repositories/catatan_maju_repository.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../buy_sell/data_calon.dart';
import 'komponen_ihsg.dart';
import 'panel_calon_hp.dart' show TagSisiHp;
import 'panel_saring_ihsg.dart' show bukaDetail;

/// MM4. Baris pertama yang tampil.
const int catatanTampilAwal = 6;

/// CM29. Berapa baris yang tampil sesudah [muat] kali "Muat 30 lagi".
int catatanTampil(int muat) =>
    catatanTampilAwal + muat * barisPerHalamanCatatan;

class CatatanMajuHp extends ConsumerStatefulWidget {
  const CatatanMajuHp({super.key});

  @override
  ConsumerState<CatatanMajuHp> createState() => _CatatanMajuHpState();
}

class _CatatanMajuHpState extends ConsumerState<CatatanMajuHp> {
  int _muat = 0;

  void _saring(SaringanCatatan s) {
    setState(() => _muat = 0);
    ref.read(saringanCatatanProvider.notifier).pilih(s);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(saringanCatatanProvider);
    final banyak = catatanTampil(_muat);
    final halaman = (banyak / barisPerHalamanCatatan).ceil();
    final semua = [
      for (var i = 0; i < halaman; i++)
        ref.watch(halamanCatatanProvider((s, i))),
    ];
    final baris = [for (final h in semua) ...?h.value];
    final tampil = baris.take(banyak).toList();
    final galat = semua.any((h) => h.hasError);
    final memuat = semua.any((h) => h.isLoading && !h.hasValue);
    final jumlah = ref.watch(hitungCatatanProvider(s)).value;
    final ringkas = ref.watch(ringkasCatatanProvider).value;
    final malam = ref.watch(malamCatatanProvider).value;
    final versi =
        malam?.versi ??
        ([for (final r in ringkas ?? const <RingkasCatatan>[]) r.versi]..sort())
            .lastOrNull;
    final kini = [
      for (final r in ringkas ?? const <RingkasCatatan>[])
        if (r.versi == versi) r,
    ];
    final ketepatan = [
      for (final k
          in ref.watch(ketepatanCatatanProvider).value ??
              const <KetepatanCatatan>[])
        if (k.versi == versi) k,
    ];
    // Belum terbaca ditulis "-", bukan 0.
    final selesai = ringkas == null
        ? null
        : kini.fold<int>(0, (n, r) => n + r.selesai);

    final abu = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);
    Widget judul(String t) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Semantics(
        header: true,
        child: Text(t, style: HurufSeluler.judul(22)),
      ),
    );
    Widget chips<T>(
      List<(T, String)> pilihan,
      T nilai,
      void Function(T) pilih,
    ) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (v, n) in pilihan)
            ChipPil(label: n, terpilih: v == nilai, onTekan: () => pilih(v)),
        ],
      ),
    );

    final atas = <Widget>[
      _Pengingat(selesai),
      judul('Hasil 3 minggu'),
      Text(
        'Mana yang lebih dulu terjadi sesudah tanda muncul, dibanding saham '
        'lain pada tanggal yang sama. Ungu: naik 10% dulu (SELL: turun 10% '
        'dulu). Kunyit: titiknya jebol dulu. Abu: tidak keduanya.',
        style: abu,
      ),
      const SizedBox(height: 8),
      if (ringkas == null)
        const KartuTunggu(tinggi: 120)
      else if (kini.isEmpty)
        Text(
          'Belum ada catatan. Catatan dimulai sesudah malam pertama dihitung.',
          style: abu,
        )
      else
        for (final r in kini)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Hasil(r),
          ),
      if (ketepatan.isNotEmpty) ...[
        judul('Potensi awal dibanding kenyataan'),
        KartuSeluler(
          isi: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final k in ketepatan) _Ketepatan(k),
              Text('Makin dekat dua angkanya, makin tepat.', style: abu),
            ],
          ),
        ),
      ],
      judul(
        jumlah == null
            ? 'Catatan'
            : '${formatDesimal(jumlah.total, 0)} catatan',
      ),
      if (jumlah != null)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            '${jumlah.total - jumlah.selesai - jumlah.dihentikan} berjalan, '
            '${jumlah.selesai} selesai'
            '${jumlah.dihentikan == 0 ? '' : ', ${jumlah.dihentikan} dihentikan'}',
            style: abu,
          ),
        ),
      chips<LingkupDaftar>(
        const [
          (LingkupDaftar.watchlist, '★ Watchlist'),
          (LingkupDaftar.semua, 'Semua saham'),
          (LingkupDaftar.broker, 'Broker'),
        ],
        s.lingkup,
        (v) => _saring((
          lingkup: v,
          jenis: s.jenis,
          sisi: s.sisi,
          status: s.status,
        )),
      ),
      chips<JenisCatatan?>(
        const [
          (null, 'Semua jenis'),
          (JenisCatatan.titikBalik, 'Titik balik'),
          (JenisCatatan.terkuat, 'Saham terkuat'),
        ],
        s.jenis,
        (v) => _saring((
          lingkup: s.lingkup,
          jenis: v,
          sisi: s.sisi,
          status: s.status,
        )),
      ),
      chips<SisiTitik?>(
        const [
          (null, 'BUY dan SELL'),
          (SisiTitik.buy, 'BUY'),
          (SisiTitik.sell, 'SELL'),
        ],
        s.sisi,
        (v) => _saring((
          lingkup: s.lingkup,
          jenis: s.jenis,
          sisi: v,
          status: s.status,
        )),
      ),
      chips<StatusSaring>(
        const [
          (StatusSaring.semua, 'Semua status'),
          (StatusSaring.berjalan, 'Berjalan'),
          (StatusSaring.selesai, 'Selesai'),
        ],
        s.status,
        (v) => _saring((
          lingkup: s.lingkup,
          jenis: s.jenis,
          sisi: s.sisi,
          status: v,
        )),
      ),
    ];

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverMainAxisGroup(
        slivers: [
          SliverList.list(children: atas),
          SliverList.builder(
            itemCount: tampil.length,
            itemBuilder: (context, i) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _Baris(
                tampil[i],
                onSaham: () => bukaDetail(context, ref, tampil[i].kode),
              ),
            ),
          ),
          SliverList.list(
            children: [
              if (galat) ...[
                // Baris yang sudah ada tetap tampil.
                KartuKeadaan(
                  'Catatan tidak bisa dibaca. Periksa koneksi.',
                  onCoba: () => ref.invalidate(halamanCatatanProvider),
                ),
              ] else if (memuat)
                const KartuTunggu(tinggi: 80)
              else if (tampil.isEmpty)
                Text('Belum ada catatan di saringan ini.', style: abu),
              if (jumlah != null && tampil.length < jumlah.total && !galat)
                TombolPil(
                  label: 'Muat $barisPerHalamanCatatan lagi',
                  latar: WarnaSeluler.permukaan2,
                  teks: WarnaSeluler.teks,
                  lebarPenuh: true,
                  onTekan: memuat ? null : () => setState(() => _muat++),
                ),
              const SizedBox(height: 8),
              Text(
                'Potensi adalah peluang titik ini tetap menjadi dasar atau '
                'puncak, bukan peluang untung.',
                style: abu,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// MM1, MM3. Catatan selesai menuju 300.
class _Pengingat extends StatelessWidget {
  const _Pengingat(this.selesai);

  final int? selesai;

  @override
  Widget build(BuildContext context) {
    final n = selesai;
    const tinta = WarnaSeluler.dasar;
    final tebal = HurufSeluler.isi(14, berat: FontWeight.w700, warna: tinta);
    return KartuSeluler(
      warna: WarnaSeluler.lavender,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            n == null ? teksKosong : formatDesimal(n, 0),
            style: HurufSeluler.judul(56, warna: tinta),
          ),
          Text('catatan sudah selesai', style: tebal),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: n == null
                  ? 0
                  : (n / selesaiUntukModel).clamp(0.0, 1.0).toDouble(),
              minHeight: 12,
              color: tinta,
              backgroundColor: tinta.withValues(alpha: 0.2),
              semanticsLabel: 'Catatan selesai menuju $selesaiUntukModel',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            n != null && n >= selesaiUntukModel
                ? 'Sudah 300 catatan. Saatnya membahas model peluang naik 10%.'
                : '${n ?? teksKosong} dari $selesaiUntukModel',
            style: tebal,
          ),
        ],
      ),
    );
  }
}

String _bulat(double? x) => x == null ? teksKosong : '${formatDesimal(x, 0)}%';

/// Hasil satu jenis dan sisi (MM1).
class _Hasil extends StatelessWidget {
  const _Hasil(this.r);

  final RingkasCatatan r;

  @override
  Widget build(BuildContext context) {
    final abu = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);
    final cukup = r.selesai >= selesaiMinimalRingkas && r.target != null;
    Widget batang(String nama, double? a, double? b, double? c) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Semantics(
        label:
            '$nama: target dulu ${_bulat(a)}, jebol dulu ${_bulat(b)}, '
            'tidak keduanya ${_bulat(c)}',
        excludeSemantics: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$nama: ${_bulat(a)} · ${_bulat(b)} · ${_bulat(c)}',
              style: abu,
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 12,
              child: Row(
                children: [
                  for (final (v, warna) in [
                    (a, WarnaSeluler.lavender),
                    (b, WarnaSeluler.kunyit),
                    (c, WarnaSeluler.permukaan3),
                  ])
                    if ((v ?? 0) >= 1)
                      Expanded(
                        flex: v!.round(),
                        child: Padding(
                          padding: const EdgeInsets.only(right: 2),
                          child: ColoredBox(color: warna),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    final median = r.median;
    return KartuSeluler(
      isi: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                r.jenis == JenisCatatan.terkuat
                    ? 'Saham terkuat'
                    : 'Titik balik',
                style: HurufSeluler.isi(16, berat: FontWeight.w800),
              ),
              TagSisiHp(r.sisi),
              Text('${r.selesai} selesai dari ${r.tercatat}', style: abu),
            ],
          ),
          if (!cukup)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                '${r.selesai} dari $selesaiMinimalRingkas, belum cukup untuk '
                'dibandingkan.',
                style: abu,
              ),
            )
          else ...[
            batang('Tanda ini', r.target, r.batas, r.tidak),
            batang(
              'Saham lain',
              r.bandingTarget,
              r.bandingBatas,
              r.bandingTidak,
            ),
            const SizedBox(height: 6),
            Text(
              'Median 3 minggu '
              '${median == null ? teksKosong : formatPersen(median, 1)}, saham '
              'lain ${r.bandingMedian == null ? teksKosong : formatPersen(r.bandingMedian, 1)}',
              style: abu,
            ),
          ],
        ],
      ),
    );
  }
}

const List<String> _kelompok = [
  'sampai 35%',
  '36–50%',
  '51–65%',
  'di atas 65%',
];

class _Ketepatan extends StatelessWidget {
  const _Ketepatan(this.k);

  final KetepatanCatatan k;

  @override
  Widget build(BuildContext context) {
    final nama = k.kelompok >= 1 && k.kelompok <= _kelompok.length
        ? _kelompok[k.kelompok - 1]
        : teksKosong;
    final isi = k.ditulis == null || k.nyata == null
        ? '${k.jumlah} dari $selesaiMinimalRingkas'
        : 'ditulis ${_bulat(k.ditulis)}, nyata ${_bulat(k.nyata)} '
              '(${k.jumlah}×)';
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        '$nama, angka ${k.angka}: $isi',
        style: HurufSeluler.isi(13),
      ),
    );
  }
}

/// Satu catatan.
class _Baris extends StatelessWidget {
  const _Baris(this.c, {required this.onSaham});

  final CatatanMaju c;
  final VoidCallback onSaham;

  @override
  Widget build(BuildContext context) {
    final abu = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);
    String minggu(double? x) => x == null ? teksKosong : formatPersen(x, 1);
    final tgl = c.tanggalStatus;
    final status = teksStatusTitik(c.statusTitik, c.sisi, c.jenis);
    return Material(
      color: WarnaSeluler.permukaan,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onSaham,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: MergeSemantics(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(c.kode, style: HurufSeluler.judul(18)),
                    const SizedBox(width: 8),
                    TagSisiHp(c.sisi),
                    const Spacer(),
                    Text(tanggalSingkat(c.tanggalLahir), style: abu),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${c.jenis == JenisCatatan.terkuat ? 'Saham terkuat' : 'Titik balik'}'
                  ' · potensi awal '
                  '${c.persenAwal == null ? teksKosong : '${c.persenAwal}%'}'
                  ' · ${tgl == null || status == teksKosong ? status : '$status ${tanggalSingkat(tgl)}'}',
                  style: abu,
                ),
                Text(
                  'Acuan ${formatHargaKode(c.kode, c.hargaAcuan)} · 1 mgg '
                  '${minggu(c.minggu1)} · 2 mgg ${minggu(c.minggu2)} · 3 mgg '
                  '${minggu(c.minggu3)}',
                  style: abu,
                ),
                Text(
                  c.hasil != null
                      ? teksHasil(c.hasil, c.sisi, c.jenis)
                      : switch (c.status) {
                          StatusCatatan.menunggu => 'Menunggu hari pertama',
                          StatusCatatan.dihentikan => 'Dihentikan',
                          _ => 'Berjalan, hari ${c.hari}',
                        },
                  style: HurufSeluler.isi(13, berat: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
