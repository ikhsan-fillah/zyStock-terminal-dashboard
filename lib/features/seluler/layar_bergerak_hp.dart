/// Saham bergerak di HP (MG1 sampai MG5, LS8 sampai LS11).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/status_siang.dart' show teksUmurHarga;
import '../../core/buy_sell/teks_siang.dart';
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/saham_bergerak.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/harga_siang.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/buy_sell/susunan_tanda.dart' show namaSisi;
import '../ihsg/data_bergerak.dart';
import '../ihsg/jalur_gerak.dart';
import '../ihsg/teks_bergerak.dart';
import '../utama/data_utama.dart';
import 'data_tab_ihsg.dart';
import 'komponen_ihsg.dart';
import 'panel_saring_ihsg.dart' show bukaDetail;
import 'rute_seluler.dart';

/// MG3. Baris yang tampil sebelum tombol.
const int gerakTampilSekarang = 7;
const int gerakTampilSempat = 3;

/// MG3. Sisi pertama: yang "sekarang"-nya lebih banyak; sama = naik.
int sisiPertamaGerak(HasilGerak h) =>
    h.naik.sekarang.length >= h.turun.sekarang.length ? 1 : -1;

class LayarBergerakHp extends ConsumerStatefulWidget {
  const LayarBergerakHp({super.key});

  @override
  ConsumerState<LayarBergerakHp> createState() => _LayarBergerakState();
}

class _LayarBergerakState extends ConsumerState<LayarBergerakHp> {
  /// null = ikut [sisiPertamaGerak].
  int? _sisi;
  bool _semuaSekarang = false, _semuaSempat = false;

  @override
  Widget build(BuildContext context) {
    final siang = ref.watch(siangProvider);
    final batas = ref.watch(batasGerakProvider);
    final refDate = ref.watch(tanggalAcuanProvider);
    final daftar = ref.watch(kodeWatchlistSayaProvider);
    final kode = daftar.value ?? const <String>[];
    final status = siang.status;
    final ada =
        status != FreshnessStatus.kosong && status != FreshnessStatus.dimatikan;

    HasilGerak hitung(int b, [Map<String, List<PotretSiang>> p = const {}]) =>
        sahamBergerak(
          kode: kode,
          harga: siang.harga,
          hariIni: siang.hariIni,
          batas: b,
          potret: p,
        );
    final tanpaPotret = hitung(batas);
    final sisi = _sisi ?? sisiPertamaGerak(tanpaPotret);
    final dipilih = sisi > 0 ? tanpaPotret.naik : tanpaPotret.turun;
    // Potret hanya dimuat untuk saham yang tampil.
    final potret = <String, List<PotretSiang>>{
      if (ada)
        for (final x in [
          ..._potong(dipilih.sekarang, _semuaSekarang, gerakTampilSekarang),
          ..._potong(dipilih.sempat, _semuaSempat, gerakTampilSempat),
        ])
          x.kode: ref.watch(potretSiangProvider(x.kode)).value ?? const [],
    };
    final hasil = hitung(batas, potret);
    final isi = sisi > 0 ? hasil.naik : hasil.turun;
    final tanda = ada
        ? tandaGerak(ref, siang, refDate, kode)
        : const <String, TandaGerak>{};

    final terbaru = waktuHargaTerbaru(
      siang.harga.values.where((h) => h.kode != kodeIhsgYahoo),
      siang.hariIni,
    );
    final penutupan = refDate == null
        ? 'penutupan'
        : 'penutupan ${tanggalSingkat(refDate)}';
    final pesan = switch (status) {
      FreshnessStatus.kosong =>
        'Belum ada harga hari ini. Harga pertama masuk sekitar 09.10 WIB. '
            'Daftar ini terisi sesudahnya.',
      FreshnessStatus.dimatikan =>
        'Harga siang sedang dimatikan. Daftar ini butuh harga siang. Halaman '
            'lain tetap memakai $penutupan.',
      FreshnessStatus.basi when terbaru != null =>
        'Harga ${jamWib(terbaru)} WIB, '
            '${teksUmurHarga(terbaru, siang.sekarang)}. Daftar ini mungkin '
            'sudah berubah.',
      FreshnessStatus.sebagian => pesanSebagian(siang, kode),
      _ => null,
    };
    final abu = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);
    final kata = sisi > 0 ? 'naik' : 'turun';

    String jumlah(List<SahamGerak> s) => ada ? formatInt(s.length) : teksKosong;

    Widget kartuBatas(int b) {
      final h = hitung(b);
      final terpilih = b == batas;
      final tinta = terpilih ? WarnaSeluler.dasar : WarnaSeluler.teks2;
      final naik = jumlah(h.naik.sekarang);
      final turun = jumlah(h.turun.sekarang);
      return Expanded(
        child: Semantics(
          button: true,
          selected: terpilih,
          label: 'Batas $b persen: $naik naik, $turun turun',
          excludeSemantics: true,
          onTap: () => _pilihBatas(b),
          child: Material(
            color: terpilih ? WarnaSeluler.kunyit : WarnaSeluler.permukaan,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => _pilihBatas(b),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 12,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      Text('$b%', style: HurufSeluler.judul(24, warna: tinta)),
                      // MU2: ikon tren, bukan segitiga.
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final (arah, n) in [
                            (ArahHarga.naik, naik),
                            (ArahHarga.turun, turun),
                          ]) ...[
                            PenandaArah(arah, ukuran: 12, warna: tinta),
                            Text(
                              ' $n ',
                              style: HurufSeluler.isi(
                                12,
                                berat: FontWeight.w700,
                                warna: tinta,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget bagian(
      String judul,
      String ket,
      List<SahamGerak> semua,
      bool buka,
      int awal,
      VoidCallback tambah,
    ) {
      final tampil = _potong(semua, buka, awal);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 8),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 8,
              children: [
                Semantics(
                  header: true,
                  child: Text(judul, style: HurufSeluler.judul(22)),
                ),
                Text(ket, style: abu),
              ],
            ),
          ),
          if (tampil.isNotEmpty)
            KartuSeluler(
              isi: EdgeInsets.zero,
              child: Column(
                children: [
                  for (final (i, x) in tampil.indexed) ...[
                    if (i > 0)
                      const Divider(height: 1, color: WarnaSeluler.permukaan3),
                    _Baris(
                      key: Key('gerak-$judul-${x.kode}'),
                      saham: x,
                      batas: batas,
                      potret: potret[x.kode] ?? const [],
                      tanda: tanda[x.kode],
                      onTekan: () => bukaDetail(context, ref, x.kode),
                    ),
                  ],
                ],
              ),
            ),
          if (tampil.length < semua.length) ...[
            const SizedBox(height: 8),
            TombolPil(
              label: 'Lihat ${semua.length - tampil.length} saham lainnya',
              latar: WarnaSeluler.permukaan2,
              teks: WarnaSeluler.teks,
              lebarPenuh: true,
              onTekan: tambah,
            ),
          ],
        ],
      );
    }

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Row(
              children: [
                TombolBulat(
                  ikon: JenisIkon.kembali,
                  label: 'Kembali',
                  onTekan: () => context.canPop()
                      ? context.pop()
                      : context.go(rutIhsgSeluler),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Saham bergerak',
                          style: HurufSeluler.judul(22),
                        ),
                      ),
                      Text(
                        'Watchlist, harga '
                        '${terbaru == null ? teksKosong : '${jamWib(terbaru)} WIB'}',
                        style: abu,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TagStatus(status),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              spacing: 8,
              children: [for (final b in pilihanBatasGerak) kartuBatas(b)],
            ),
            const SizedBox(height: 12),
            SegmenSeluler<int>(
              pilihan: sisiPertamaGerak(tanpaPotret) > 0
                  ? const [1, -1]
                  : const [-1, 1],
              nilai: sisi,
              label: (s) => s > 0
                  ? 'Naik ${jumlah(tanpaPotret.naik.sekarang)}'
                  : 'Turun ${jumlah(tanpaPotret.turun.sekarang)}',
              onPilih: (s) => setState(() {
                _sisi = s;
                _semuaSekarang = _semuaSempat = false;
              }),
            ),
            if (pesan != null) ...[
              const SizedBox(height: 12),
              KartuSeluler(child: Text(pesan, style: HurufSeluler.isi(14))),
            ],
            if (!daftar.hasValue) ...[
              const SizedBox(height: 12),
              daftar.hasError
                  ? KartuKeadaan(
                      'Daftar saham tidak bisa dibaca. Periksa koneksi.',
                      onCoba: () => ref.invalidate(watchlistProvider),
                    )
                  : const KartuTunggu(tinggi: 200),
            ] else if (ada) ...[
              if (isi.sekarang.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 18),
                  child: Text(
                    isi.sempat.isEmpty
                        ? 'Hari ini belum ada yang $kata $batas% atau lebih.'
                        : 'Sekarang tidak ada yang $kata $batas% atau lebih.',
                    style: HurufSeluler.isi(14),
                  ),
                )
              else
                bagian(
                  'Sekarang',
                  '${isi.sekarang.length} saham, terbesar di atas',
                  isi.sekarang,
                  _semuaSekarang,
                  gerakTampilSekarang,
                  () => setState(() => _semuaSekarang = true),
                ),
              if (isi.sempat.isNotEmpty)
                bagian(
                  'Sempat',
                  '${isi.sempat.length} saham, sudah kembali di bawah batas',
                  isi.sempat,
                  _semuaSempat,
                  gerakTampilSempat,
                  () => setState(() => _semuaSempat = true),
                ),
            ],
            const SizedBox(height: 16),
            Text(kalimatBukanSinyal, style: HurufSeluler.isi(14)),
            const SizedBox(height: 4),
            Text(kalimatUjiGerak, style: abu),
            const SizedBox(height: 14),
            TombolPil(
              label: 'Atur notifikasi',
              latar: WarnaSeluler.permukaan2,
              teks: WarnaSeluler.teks,
              lebarPenuh: true,
              onTekan: () => context.push(rutNotifikasiSeluler),
            ),
          ],
        ),
      ),
    );
  }

  void _pilihBatas(int b) {
    ref.read(batasGerakProvider.notifier).pilih(b);
    setState(() => _semuaSekarang = _semuaSempat = false);
  }
}

List<SahamGerak> _potong(List<SahamGerak> s, bool buka, int awal) =>
    buka || s.length <= awal ? s : s.sublist(0, awal);

class _Baris extends StatelessWidget {
  const _Baris({
    required this.saham,
    required this.batas,
    required this.potret,
    required this.onTekan,
    this.tanda,
    super.key,
  });

  final SahamGerak saham;
  final int batas;
  final List<PotretSiang> potret;
  final TandaGerak? tanda;
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) {
    final x = saham;
    final t = tanda;
    final kode = labelKode(x.kode);
    final warna = x.ubah > 0
        ? WarnaSeluler.naik
        : x.ubah < 0
        ? WarnaSeluler.turun
        : WarnaSeluler.teks2;
    final abu = HurufSeluler.isi(13, warna: WarnaSeluler.teks3);
    final arah = x.ubah == 0 ? null : ArahHarga.dari(x.ubah);
    final ubah = '${arah == null ? '◆ ' : ''}${formatTanda(x.ubah, 1)}%';
    final teksTanda = t == null
        ? null
        : t.sementara
        ? '${namaSisi(t.sisi)} sementara'
        : '✕ ${namaSisi(t.sisi)} gugur';
    return Semantics(
      button: true,
      label:
          '$kode, ubah ${formatTanda(x.ubah, 1)} persen'
          '${teksTanda == null ? '' : ', $teksTanda'}. Buka Detail saham',
      excludeSemantics: true,
      onTap: onTekan,
      child: InkWell(
        onTap: onTekan,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Text(kode, style: HurufSeluler.judul(18)),
                  ),
                  Expanded(
                    flex: 4,
                    child: SizedBox(
                      height: 36,
                      child: CustomPaint(
                        painter: PelukisJalurGerak(
                          potret,
                          x,
                          warnaDasar: WarnaSeluler.teks3,
                          warnaGaris: warna,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (arah != null) ...[
                              PenandaArah(arah, ukuran: 17, warna: warna),
                              const SizedBox(width: 4),
                            ],
                            Flexible(
                              child: Text(
                                ubah,
                                style: HurufSeluler.isi(
                                  17,
                                  berat: FontWeight.w800,
                                  warna: warna,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${formatHargaKode(x.kode, x.harga)}, '
                          '${jamWib(x.waktuHarga)}',
                          textAlign: TextAlign.right,
                          style: abu,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                children: [
                  Text('Lewat $batas% ${x.lewat ?? teksKosong}', style: abu),
                  Text('Terjauh ${formatTanda(x.terjauh, 1)}%', style: abu),
                ],
              ),
              if (teksTanda != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: t!.sementara ? null : WarnaSeluler.permukaan3,
                        border: t.sementara
                            ? Border.all(color: WarnaSeluler.teks2)
                            : null,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        teksTanda,
                        style: HurufSeluler.isi(13, berat: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
