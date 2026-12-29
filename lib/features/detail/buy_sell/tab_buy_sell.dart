/// Sub tab "BUY SELL" di Detail (IN2 sampai IN5, BT5, LB7, LB10; acuan 05,
/// 05b sampai 05m, 08).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../bersama/data_siang.dart';
import '../../../bersama/saham_terpilih.dart';
import '../../../core/buy_sell/indikator_buy_sell.dart';
import '../../../core/buy_sell/saham_terkuat.dart';
import '../../../core/buy_sell/siang.dart';
import '../../../core/buy_sell/teks_siang.dart' show jamWib;
import '../../../core/buy_sell/titik_balik.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/status/freshness_status.dart';
import '../../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../../data/models/harga_siang.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../utama/chart/data_chart_siang.dart';
import '../../utama/data_utama.dart';
import '../baris_sama_tinggi.dart';
import 'bingkai_kartu.dart';
import 'data_buy_sell.dart';
import 'kartu_potensi.dart';
import 'lapisan_tanda.dart';
import 'penjelasan_buy_sell.dart';
import '../../shell/rute.dart';
import '../../buy_sell/data_calon.dart';

/// Banyak baris "Tanda sebelumnya". USULAN (mengikuti acuan 05).
const int _barisRiwayat = 8;

/// Banyak hari bila chart belum melaporkan jendelanya.
const int _hariBawaan = 90;

const String kalimatTitikBalik =
    'Persen adalah peluang titik ini tetap menjadi dasar atau puncak, bukan '
    'peluang untung. Tanda penuh baru pasti 10 hari bursa kemudian.';
const String kalimatTerkuat =
    'Indikator pendukung, bukan saran beli atau jual. Keuntungannya belum '
    'terbukti.';

class TabBuySell extends ConsumerWidget {
  const TabBuySell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    final pilihan = ref.watch(pilihanTandaProvider);
    final terkuat = pilihan == PilihanTanda.terkuat;
    final segar = ref.watch(kesegaranProvider(kode)).value?.statusPanel;
    final titik = terkuat ? null : ref.watch(titikBalikProvider(kode));
    final hasil = terkuat ? ref.watch(terkuatProvider(kode)) : null;
    final bar = hasil?.bar ?? titik?.bar;
    final acuan = ref.watch(tanggalAcuanProvider);
    final hariIni = ref.watch(siangProvider.select((s) => s.hariIni));
    // BS1, ST1.
    final kurang = terkuat ? hasil == null : titik?.titik == null;
    final status = bar != null && kurang
        ? FreshnessStatus.kosong
        : (hasil != null && !hasil.peringkatAda)
        ? FreshnessStatus.sebagian
        : segar == FreshnessStatus.basi || segar == FreshnessStatus.dimatikan
        ? segar
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: ZyColors.panel,
            border: Border.all(color: ZyColors.line),
            borderRadius: BorderRadius.circular(3),
          ),
          child: Row(
            children: [
              // IN5. Selalu terlihat.
              Expanded(
                child: Text(
                  terkuat ? kalimatTerkuat : kalimatTitikBalik,
                  style: ZyText.isiTabel,
                ),
              ),
              if (pilihan == PilihanTanda.mati)
                const Text(
                  ' Tanda di chart sedang mati.',
                  style: ZyText.catatan,
                ),
              if (status != null) ...[
                const SizedBox(width: 8),
                ZyStatusTag(status),
              ],
              const SizedBox(width: 12),
              // LB10. Ke tab BUY SELL, sub tab Calon hari ini.
              ZyFocusable(
                key: const Key('bs-semua-calon'),
                radius: 3,
                onTap: () {
                  ref
                      .read(subTabBuySellProvider.notifier)
                      .pilih(SubTabBuySell.calon);
                  context.go(rutBuySell);
                },
                builder: (context, hover, fokus) => Text(
                  'Semua calon hari ini',
                  style: ZyText.isiTabel.copyWith(color: ZyColors.accent),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (bar == null || kurang)
          Container(
            height: 160,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ZyColors.panel,
              border: Border.all(color: ZyColors.line),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Text(
              bar == null ? teksKosong : 'Riwayat belum cukup',
              style: ZyText.isiTabel,
            ),
          )
        else
          LayoutBuilder(
            builder: (context, batas) {
              final kiri = (batas.maxWidth * 0.3).clamp(280.0, 372.0);
              final kanan = (batas.maxWidth * 0.34).clamp(320.0, 398.0);
              return BarisSamaTinggi(
                jarak: 6,
                tinggiMinimum: 320,
                lebar: [kiri, null, kanan],
                children: [
                  terkuat
                      ? _SekarangTerkuat(kode, hasil!)
                      : _SekarangTitik(kode, titik!),
                  _PerHari(kode: kode, titik: titik, terkuat: hasil),
                  _Riwayat(kode: kode, titik: titik, terkuat: hasil),
                ],
              );
            },
          ),
        const SizedBox(height: 6),
        PenjelasanBuySell(
          terkuat: terkuat,
          // LB1: hari siang bila penutupan hari ini belum masuk.
          siang: acuan != null && kunciHari(acuan) < kunciHari(hariIni),
        ),
      ],
    );
  }
}

Widget _baris(String label, String nilai, {Color? warna}) => Container(
  height: 26,
  decoration: const BoxDecoration(
    border: Border(bottom: BorderSide(color: ZyColors.rowLine)),
  ),
  child: Row(
    children: [
      Expanded(child: Text(label, style: ZyText.catatan)),
      Text(nilai, style: ZyText.isiTabelAngka.copyWith(color: warna)),
    ],
  ),
);

String _persenTitik(double harga, double titik) {
  if (titik == 0) return teksKosong;
  final p = (harga - titik) / titik * 100;
  return '${p < 0 ? '▼ −' : '▲ +'}${formatDesimal(p.abs(), 1)}%';
}

Color _warnaPersen(double harga, double titik) =>
    harga < titik ? ZyColors.down : ZyColors.up;

class _SekarangTitik extends ConsumerWidget {
  const _SekarangTitik(this.kode, this.hasil);

  final String kode;
  final HasilTitikBalik hasil;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sementara = ref.watch(tandaSementaraProvider(kode));
    final harga = ref.watch(hargaSiangProvider(kode));
    final adaHariIni =
        ref.watch(dataChartSiangProvider(kode)).value?.adaHariIni ?? false;
    final semua = hasil.titik!;
    final tanda = susunTanda(semua, sementara);
    void buka(DataTanda t) => bukaKartuTanda(context, kode: kode, tanda: t);
    DataTanda? cari(SisiTitik s, DateTime tgl) => tanda
        .where((t) => t.sisi == s && kunciHari(t.tanggal) == kunciHari(tgl))
        .firstOrNull;

    // LB7. Sementara baru, calon tadi malam yang masih ada, lalu yang gugur.
    final baru = [
      for (final t in sementara)
        if (t.baru && !t.gugur) t,
    ];
    final gugur = [
      for (final t in sementara)
        if (t.gugur) t,
    ];
    final calon = semua
        .where(
          (t) =>
              !t.pasti &&
              !gugur.any(
                (g) =>
                    g.sisi == t.sisi &&
                    kunciHari(g.tanggalTitik) == kunciHari(t.tanggal),
              ),
        )
        .lastOrNull;

    final blok = <Widget>[
      if (harga != null)
        for (final t in baru)
          _BlokSementara(
            kode: kode,
            tanda: t,
            harga: harga,
            buka: () => buka(cari(t.sisi, t.tanggalTitik)!),
          ),
      if (calon != null)
        _BlokCalon(
          kode: kode,
          titik: calon,
          tutup: hasil.bar.last.close!,
          harga: adaHariIni ? harga : null,
          buka: () => buka(cari(calon.sisi, calon.tanggal)!),
        ),
      if (harga != null)
        for (final t in gugur)
          _BlokSementara(
            kode: kode,
            tanda: t,
            harga: harga,
            buka: () => buka(cari(t.sisi, t.tanggalTitik)!),
          ),
    ];
    if (blok.isEmpty) {
      final akhir = semua.lastOrNull;
      final kini = adaHariIni && harga != null
          ? harga.harga
          : hasil.bar.last.close!;
      blok.add(
        Text(
          akhir == null
              ? 'Belum ada calon baru.'
              : 'Belum ada calon baru. Tanda terakhir ${namaSisi(akhir.sisi)} '
                    'di ${formatHargaKode(kode, akhir.harga)}, '
                    '${tanggalSingkat(akhir.tanggal)}. Harga sekarang '
                    '${_persenTitik(kini, akhir.harga)} dari sana.',
          style: ZyText.isiTabel,
        ),
      );
    }
    return ZyPanel(
      judul: 'Keadaan sekarang',
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: blok,
      ),
    );
  }
}

Widget _kepalaBlok(
  String teks,
  Color warna,
  String keterangan,
  String tombol,
  VoidCallback buka, {
  bool putus = false,
}) => Row(
  children: [
    TagKartu(teks, warna: warna, putus: putus),
    const SizedBox(width: 8),
    Expanded(child: Text(keterangan, style: ZyText.catatan)),
    ZyButton(label: tombol, onPressed: buka),
  ],
);

/// Dua angka berdampingan dengan garis atas, bawah, dan tengah (ukuran 08).
Widget _duaPotensi(List<Widget> kolom) => Container(
  padding: const EdgeInsets.symmetric(vertical: 8),
  decoration: const BoxDecoration(
    border: Border.symmetric(horizontal: BorderSide(color: ZyColors.line)),
  ),
  child: IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        kolom[0],
        const VerticalDivider(width: 29, thickness: 1, color: ZyColors.line),
        kolom[1],
      ],
    ),
  ),
);

Widget _kolom(String judul, String nilai, String ket, {Color? warna}) =>
    Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(judul, style: ZyText.catatan),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: nilai,
                  style: ZyText.hargaBar.copyWith(fontSize: 18, color: warna),
                ),
                TextSpan(text: ' $ket', style: ZyText.catatan),
              ],
            ),
          ),
        ],
      ),
    );

class _BlokSementara extends StatelessWidget {
  const _BlokSementara({
    required this.kode,
    required this.tanda,
    required this.harga,
    required this.buka,
  });

  final String kode;
  final TandaSiang tanda;
  final HargaSiang harga;
  final VoidCallback buka;

  @override
  Widget build(BuildContext context) {
    final t = tanda;
    final buy = t.sisi == SisiTitik.buy;
    final nama = namaSisi(t.sisi);
    final jam = jamWib(harga.waktuHarga);
    final ubah = _persenTitik(harga.harga, t.hargaTitik);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        t.gugur
            ? _kepalaBlok(
                '✕ $nama gugur',
                ZyColors.textBright,
                'pukul ${t.jamGugur ?? teksKosong}',
                'Buka kartu',
                buka,
              )
            : _kepalaBlok(
                '${buy ? '▲' : '▼'} $nama sementara',
                warnaSisi(t.sisi),
                'harga $jam',
                'Buka kartu',
                buka,
                putus: true,
              ),
        _duaPotensi(
          t.gugur
              ? [
                  _kolom(
                    'Harga sekarang',
                    formatHargaKode(kode, harga.harga),
                    '$ubah dari titik',
                  ),
                  _kolom(
                    'Potensi tadi malam',
                    t.semalam?.persen == null
                        ? teksKosong
                        : '${t.semalam!.persen}%',
                    'tidak berlaku lagi bila gugur',
                  ),
                ]
              : [
                  _kolom(
                    'Jarak dari titik',
                    t.jarak == null
                        ? teksKosong
                        : '${formatDesimal(t.jarak!, 2)}×',
                    'gerak wajar',
                  ),
                  _kolom('Potensi', teksKosong, 'sekitar 20.00 WIB'),
                ],
        ),
        Column(
          children: [
            _baris(
              'Titik ${buy ? 'terendah' : 'tertinggi'}',
              '${formatHargaKode(kode, t.hargaTitik)}, '
                  '${tanggalSingkat(t.tanggalTitik)}',
            ),
            _baris(
              'Harga $jam',
              '${formatHargaKode(kode, harga.harga)}  $ubah',
              warna: _warnaPersen(harga.harga, t.hargaTitik),
            ),
            _baris(
              'Gerak wajar sehari',
              t.atr == null
                  ? teksKosong
                  : 'Rp${formatHarga(t.atr!.roundToDouble())}',
            ),
          ],
        ),
        Text(
          t.gugur
              ? 'Harga sudah ${buy ? 'turun di bawah' : 'naik di atas'} '
                    '${formatHargaKode(kode, t.hargaTitik)}. Tanda ini tidak '
                    'kembali hari ini. Kepastiannya dari penutupan malam ini.'
              : 'Gugur bila harga ${buy ? 'turun di bawah' : 'naik di atas'} '
                    '${formatHargaKode(kode, t.hargaTitik)} sebelum bursa '
                    'tutup. Bukan saran ${buy ? 'beli' : 'jual'}.',
          style: ZyText.isiTabel,
        ),
      ],
    );
  }
}

class _BlokCalon extends StatelessWidget {
  const _BlokCalon({
    required this.kode,
    required this.titik,
    required this.tutup,
    required this.harga,
    required this.buka,
  });

  final String kode;
  final TitikBalik titik;
  final double tutup;

  /// Harga hari ini; null = belum ada bar hari ini.
  final HargaSiang? harga;

  final VoidCallback buka;

  @override
  Widget build(BuildContext context) {
    final t = titik;
    final buy = t.sisi == SisiTitik.buy;
    final nama = namaSisi(t.sisi);
    final awal = t.harian.firstOrNull;
    final kini = t.sekarang;
    final h = harga;
    final nilaiKini = h?.harga ?? tutup;
    final cek = t.cek;
    String persen(int? p) => p == null ? teksKosong : '$p%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        _kepalaBlok(
          '${buy ? '▲' : '▼'} $nama'
              '${kini?.persen == null ? '' : ' ${kini!.persen}%'}',
          warnaSisi(t.sisi),
          'hari ke-${t.umur}',
          'Lihat per hari',
          buka,
        ),
        _duaPotensi([
          _kolom(
            awal == null
                ? 'Potensi awal'
                : 'Potensi awal, ${tanggalSingkat(awal.tanggal)}',
            persen(awal?.nilai.persen),
            teksRentang(awal?.nilai.rentang),
          ),
          _kolom(
            h == null ? 'Potensi sekarang' : 'Potensi tadi malam',
            persen(kini?.persen),
            teksRentang(kini?.rentang),
            warna: warnaSisi(t.sisi),
          ),
        ]),
        Column(
          children: [
            _baris('Gabungan semua saham', persen(kini?.gabungan)),
            _baris(
              'Titik $nama $kode',
              kini == null
                  ? teksKosong
                  : '${kini.titikSaham}, ${kini.titikBertahan} bertahan',
            ),
            _baris(
              'Titik ${buy ? 'terendah' : 'tertinggi'}',
              '${formatHargaKode(kode, t.harga)}, ${tanggalSingkat(t.tanggal)}',
            ),
            _baris(
              h == null ? 'Tutup sekarang' : 'Harga ${jamWib(h.waktuHarga)}',
              '${formatHargaKode(kode, nilaiKini)}  '
              '${_persenTitik(nilaiKini, t.harga)}',
              warna: _warnaPersen(nilaiKini, t.harga),
            ),
          ],
        ),
        if (cek != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (label, ya) in [
                ('StochRSI berbalik', cek.stoch),
                if (cek.candle != null) ('Candle penuh', cek.candle!),
                (buy ? 'MACD jenuh lalu pudar' : 'MACD memudar', cek.macd),
              ])
                Text(
                  '${ya ? '✓' : '✕'}  $label',
                  semanticsLabel: '$label: ${ya ? 'ya' : 'tidak'}',
                  style: ZyText.isiTabel.copyWith(
                    color: ya ? ZyColors.text : ZyColors.dim,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _SekarangTerkuat extends ConsumerWidget {
  const _SekarangTerkuat(this.kode, this.h);

  final String kode;
  final HasilSahamTerkuat h;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final peringkat = ref.watch(kekuatanHarianProvider(kode)).value ?? const {};
    final akhir = h.bar.length - 1;
    final kunci = kunciHari(h.bar[akhir].tradeDate);
    final kuat = peringkat.entries
        .where((e) => kunciHari(e.key) == kunci)
        .firstOrNull
        ?.value;
    final buka = h.buka;
    final label = [
      for (final l in LabelTerkuat.values)
        if (h.aktif[l]![akhir]) l.nama,
    ];
    final sementara = ref.watch(sellSementaraProvider(kode));
    return ZyPanel(
      judul: 'Keadaan sekarang',
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (sementara)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TagKartu(
                  '▼ SELL sementara',
                  warna: ZyColors.down,
                  putus: true,
                ),
              ),
            ),
          _baris(
            'BUY yang berjalan',
            !h.peringkatAda
                ? teksKosong
                : buka == null
                ? 'tidak ada'
                : '${tanggalSingkat(h.bar[buka].tradeDate)}, '
                      '${formatHargaKode(kode, h.bar[buka].close)}',
          ),
          _baris(
            'Kekuatan',
            kuat == null ? teksKosong : '${(kuat * 100).round()} dari 100',
          ),
          _baris('Tren naik', h.trenNaik[akhir] ? 'ya' : 'belum'),
          _baris(
            'Label hari ini',
            label.isEmpty ? teksKosong : label.join(', '),
          ),
          const SizedBox(height: 10),
          if (!h.peringkatAda)
            // ST10.
            const Text(
              'BUY menunggu peringkat dari server',
              style: ZyText.isiTabel,
            ),
          const Text(
            'BUY hanya muncul di 20% saham terkuat yang sedang tren naik. SELL '
            'tidak mengakhiri BUY; yang mengakhirinya adalah tren patah.',
            style: ZyText.catatan,
          ),
        ],
      ),
    );
  }
}

/// Satu baris pita: nama, nilai per hari, dan nilai hari terakhir.
typedef _Pita = ({
  String nama,
  String? ket,
  Color warna,
  List<bool> aktif,
  List<bool>? mulai,
});

class _PerHari extends ConsumerWidget {
  const _PerHari({required this.kode, this.titik, this.terkuat});

  final String kode;
  final HasilTitikBalik? titik;
  final HasilSahamTerkuat? terkuat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bar = terkuat?.bar ?? titik!.bar;
    final jendela = ref.watch(jendelaChartProvider);
    var a = bar.length > _hariBawaan ? bar.length - _hariBawaan : 0;
    var b = bar.length;
    if (jendela != null && jendela.kode == kode) {
      final dari = bar.indexWhere(
        (x) => kunciHari(x.tradeDate) >= kunciHari(jendela.awal),
      );
      final sampai = bar.lastIndexWhere(
        (x) => kunciHari(x.tradeDate) <= kunciHari(jendela.akhir),
      );
      if (dari >= 0 && sampai >= dari) {
        a = dari;
        b = sampai + 1;
      }
    }
    final h = terkuat;
    final t = titik;
    final pita = <_Pita>[
      if (t != null) ...[
        (
          nama: 'MACD pudar',
          ket: 'Batang merah sudah dalam, lalu mulai memendek.',
          warna: ZyColors.pitaPudar,
          aktif: [for (final m in t.macd) m == StatusMacd.memudar],
          mulai: null,
        ),
        (
          nama: 'Sideways',
          ket: 'StochRSI di bawah 20, tetapi batang merahnya dangkal.',
          warna: ZyColors.dim,
          aktif: [for (final m in t.macd) m == StatusMacd.sideways],
          mulai: null,
        ),
        (
          nama: 'Dimainkan',
          ket:
              'Gerak harian minimal 4% dan volume minimal 1,5 kali biasanya '
              'dalam 20 hari terakhir.',
          warna: ZyColors.pitaDimainkan,
          aktif: t.dimainkan,
          mulai: null,
        ),
      ],
      if (h != null) ...[
        (
          nama: 'Tren naik',
          ket: null,
          warna: ZyColors.pitaPudar,
          aktif: h.trenNaik,
          mulai: null,
        ),
        (
          nama: 'Saham terkuat',
          ket: null,
          warna: ZyColors.pitaPudar,
          aktif: [for (final x in h.terkuat) x == true],
          mulai: null,
        ),
        for (final l in LabelTerkuat.values)
          (
            nama: l.nama,
            ket: null,
            warna: labelAtas(l) ? ZyColors.warn : ZyColors.accent,
            aktif: h.aktif[l]!,
            mulai: h.mulai[l],
          ),
      ],
    ];
    final banyak = b - a;
    final adaHariIni =
        ref.watch(dataChartSiangProvider(kode)).value?.adaHariIni ?? false;
    return ZyPanel(
      judul: 'Keadaan per hari',
      aksi: Text(
        adaHariIni
            ? 'sampai penutupan ${tanggalSingkat(bar.last.tradeDate)}'
            : 'hari yang sama dengan chart',
        style: ZyText.catatan,
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final p in pita)
            Padding(
              padding: EdgeInsets.only(bottom: p.ket == null ? 14 : 24),
              child: Semantics(
                container: true,
                excludeSemantics: true,
                label: '${p.nama}: ${p.aktif[b - 1] ? 'ya' : 'tidak'}',
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 108,
                      child: Padding(
                        padding: EdgeInsets.only(top: p.ket == null ? 0 : 8),
                        child: Text(
                          p.nama,
                          style: ZyText.catatan.copyWith(
                            color: ZyColors.textBright,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: 14,
                            child: CustomPaint(
                              painter: _LukisPita(
                                p.aktif.sublist(a, b),
                                p.mulai?.sublist(a, b),
                                p.warna,
                              ),
                            ),
                          ),
                          if (p.ket != null)
                            Text(p.ket!, style: ZyText.keterangan),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: 52,
                      child: Padding(
                        padding: EdgeInsets.only(top: p.ket == null ? 0 : 8),
                        child: Text(
                          p.aktif[b - 1] ? 'ya' : 'tidak',
                          textAlign: TextAlign.right,
                          style: ZyText.catatan,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Row(
            children: [
              const SizedBox(width: 108),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, batas) {
                    // Sampai 8 tanggal (ukuran 08), dikurangi bila sempit.
                    final n = (batas.maxWidth / 56).floor().clamp(2, 8);
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (var i = 0; i < n; i++)
                          Text(
                            tanggalSingkat(
                              bar[a + ((banyak - 1) * i / (n - 1)).round()]
                                  .tradeDate,
                            ),
                            style: ZyText.angkaKecil,
                          ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(
                width: 52,
                child: Text(
                  'kini',
                  textAlign: TextAlign.right,
                  style: ZyText.keterangan,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LukisPita extends CustomPainter {
  const _LukisPita(this.aktif, this.mulai, this.warna);

  final List<bool> aktif;

  /// Hari label muncul (lebih terang); null = semua sama terang.
  final List<bool>? mulai;

  final Color warna;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = ZyColors.bg0);
    if (aktif.isEmpty) return;
    final w = size.width / aktif.length;
    for (var i = 0; i < aktif.length; i++) {
      if (!aktif[i]) continue;
      final terang = mulai == null || mulai![i];
      canvas.drawRect(
        Rect.fromLTWH(i * w, 0, w + 0.3, size.height),
        Paint()..color = warna.withValues(alpha: terang ? 0.9 : 0.45),
      );
    }
  }

  @override
  bool shouldRepaint(_LukisPita lama) =>
      lama.aktif != aktif || lama.mulai != mulai || lama.warna != warna;
}

/// IN3. "Tanda sebelumnya"; klik atau Enter membuka kartunya.
class _Riwayat extends StatelessWidget {
  const _Riwayat({required this.kode, this.titik, this.terkuat});

  final String kode;
  final HasilTitikBalik? titik;
  final HasilSahamTerkuat? terkuat;

  @override
  Widget build(BuildContext context) {
    final h = terkuat;
    final semua = h != null
        ? susunTerkuat(h, null)
        : susunTanda(
            titik!.titik!,
            const [],
          ).where((t) => t.jenis == JenisTanda.pasti).toList();
    semua.sort((a, b) => b.tanggal.compareTo(a.tanggal));
    // Lebar kolom dari ukuran 08.
    Widget isi(List<Widget> sel) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          SizedBox(width: 60, child: sel[0]),
          SizedBox(width: 50, child: sel[1]),
          SizedBox(width: 50, child: sel[2]),
          const SizedBox(width: 6),
          SizedBox(width: 70, child: sel[3]),
          const SizedBox(width: 8),
          Expanded(child: sel[4]),
        ],
      ),
    );
    Text kanan(String t, [TextStyle? g]) => Text(
      t,
      textAlign: TextAlign.right,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: g ?? ZyText.isiTabelAngka,
    );
    return ZyPanel(
      judul: 'Tanda sebelumnya',
      aksi: h == null
          ? const Text('klik untuk potensi awalnya', style: ZyText.catatan)
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          isi([
            const Text('Sinyal', style: ZyText.keterangan),
            const Text('Tanggal', style: ZyText.keterangan),
            kanan('Harga', ZyText.keterangan),
            kanan(h == null ? 'Potensi awal' : 'Potensi', ZyText.keterangan),
            kanan(h == null ? 'Pasti' : 'Sebab', ZyText.keterangan),
          ]),
          if (semua.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(teksKosong, style: ZyText.isiTabel),
            ),
          for (final t in semua.take(_barisRiwayat))
            ZyFocusable(
              key: Key('bs-riwayat-${t.sisi.name}-${kunciHari(t.tanggal)}'),
              radius: 0,
              semanticLabel:
                  '${namaSisi(t.sisi)} ${tanggalSingkat(t.tanggal)} di '
                  '${formatHargaKode(kode, t.harga)}. Buka kartu.',
              onTap: () => bukaKartuTanda(context, kode: kode, tanda: t),
              builder: (context, hover, fokus) {
                final x = t.titik;
                return Container(
                  height: 28,
                  color: hover || fokus ? ZyColors.rowSel : null,
                  child: isi([
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TagKartu(
                        '${t.sisi == SisiTitik.buy ? '▲' : '▼'} '
                        '${namaSisi(t.sisi)}',
                        warna: warnaSisi(t.sisi),
                        latar: t.sisi == SisiTitik.buy
                            ? ZyColors.tagSegarBg
                            : ZyColors.tagNegBg,
                        kecil: true,
                      ),
                    ),
                    Text(
                      tanggalSingkat(t.tanggal),
                      style: ZyText.isiTabelAngka,
                    ),
                    kanan(formatHargaKode(kode, t.harga)),
                    kanan(
                      x?.harian.firstOrNull?.nilai.persen == null
                          ? teksKosong
                          : '${x!.harian.first.nilai.persen}%',
                    ),
                    kanan(
                      t.terkuat
                          ? t.sebab!
                          : x?.tanggalPasti == null || x?.ubahSaatPasti == null
                          ? teksKosong
                          : '${tanggalSingkat(x!.tanggalPasti!)} '
                                '${x.ubahSaatPasti! < 0 ? '▼ −' : '▲ +'}'
                                '${formatDesimal(x.ubahSaatPasti!.abs(), 1)}%',
                    ),
                  ]),
                );
              },
            ),
        ],
      ),
    );
  }
}
