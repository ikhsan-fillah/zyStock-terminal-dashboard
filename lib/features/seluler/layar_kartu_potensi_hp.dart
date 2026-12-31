/// Kartu potensi (MK1 sampai MK6, CM11). Halaman mencari datanya sendiri dari
/// provider memakai kode, sisi, dan tanggal titik di alamatnya.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/calon.dart';
import '../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../core/buy_sell/siang.dart' show TandaSiang;
import '../../core/buy_sell/teks_siang.dart';
import '../../core/buy_sell/titik_balik.dart';
import '../../core/format/format_angka.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/catatan_maju.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../buy_sell/data_calon.dart';
import '../detail/buy_sell/data_buy_sell.dart' hide JendelaChart;
import '../detail/buy_sell/susunan_tanda.dart';
import '../utama/chart/data_chart_siang.dart';
import '../utama/data_utama.dart';
import 'grafik_potensi_hp.dart';
import 'komponen_ihsg.dart';
import 'panel_calon_hp.dart' show TagSisiHp, warnaSisiCalon;
import 'panel_saring_ihsg.dart' show bukaDetail;
import 'rute_seluler.dart';

/// MK1. Enam keadaan.
enum JenisKartu { calon, sementara, gugur, pasti, riwayatKurang, bawah50 }

JenisKartu pilihKeadaanKartu({
  required bool pasti,
  required bool sementara,
  required bool gugur,
  required SumberPersen? sumber,
  required double harga,
}) => gugur
    ? JenisKartu.gugur
    : sementara
    ? JenisKartu.sementara
    : pasti
    ? JenisKartu.pasti
    : harga < 50
    ? JenisKartu.bawah50
    : sumber == SumberPersen.gabungan
    ? JenisKartu.riwayatKurang
    : JenisKartu.calon;

class LayarKartuPotensiHp extends ConsumerWidget {
  const LayarKartuPotensiHp({
    required this.kode,
    required this.sisi,
    required this.tanggal,
    this.terkuat = false,
    super.key,
  });

  final String kode;
  final SisiTitik sisi;

  /// Tanggal titik (atau tanggal lahir Saham terkuat).
  final DateTime? tanggal;
  final bool terkuat;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final siang = ref.watch(siangProvider);
    final terbaru = waktuHargaTerbaru(siang.harga.values, siang.hariIni);
    final kepala = kepalaSiang(
      status: siang.status,
      harga: siang.harga.values,
      putaran: siang.putaran,
      hariIni: siang.hariIni,
      sekarang: siang.sekarang,
    );
    final abu = HurufSeluler.isi(13, warna: WarnaSeluler.teks2);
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
                      : context.go(rutBuySellSeluler),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Kartu potensi',
                          style: HurufSeluler.judul(22),
                        ),
                      ),
                      Text(
                        terbaru == null
                            ? kepala.keterangan
                            : 'Harga ${jamWib(terbaru)} WIB, '
                                  '${kepala.keterangan}',
                        style: abu,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TagStatus(siang.status),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: Text(kode, style: HurufSeluler.judul(40))),
                _Harga(kode),
              ],
            ),
            const SizedBox(height: 14),
            ..._isi(context, ref),
            const SizedBox(height: 14),
            TombolPil(
              label: 'Lihat saham $kode',
              latar: WarnaSeluler.permukaan2,
              teks: WarnaSeluler.teks,
              lebarPenuh: true,
              onTekan: () => bukaDetail(context, ref, kode),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _hilang(BuildContext context) => [
    KartuKeadaan(
      'Tanda ini sudah tidak ada.',
      aksi: [
        TombolPil(
          label: 'Kembali',
          onTekan: () => context.canPop()
              ? context.pop()
              : context.go(rutBuySellSeluler),
        ),
      ],
    ),
  ];

  List<Widget> _isi(BuildContext context, WidgetRef ref) {
    final tgl = tanggal;
    if (tgl == null) return _hilang(context);
    final hari = kunciHari(tgl);
    if (terkuat) return _terkuat(context, ref, hari);

    final daftarCalon = ref.watch(calonHarianProvider);
    final calon = daftarCalon.value
        ?.where(
          (c) =>
              c.kode == kode &&
              c.sisi == sisi &&
              kunciHari(c.tanggalTitik) == hari,
        )
        .firstOrNull;
    final siang = ref.watch(siangProvider);
    final refDate = ref.watch(tanggalAcuanProvider);
    if (calon != null) {
      final h = hargaDipakai(
        siang.harga[kode],
        refDate: refDate,
        hariIni: siang.hariIni,
        status: siang.status,
      );
      var keadaan = (gugur: false, jam: null as String?);
      if (h != null) {
        keadaan = keadaanTitik(
          calon.sisi,
          calon.hargaTitik,
          h,
          ref.watch(potretSiangProvider(kode)).value ?? const [],
        );
      }
      return _titik(
        context,
        ref,
        t: calon.keTitikBalik(),
        jenis: pilihKeadaanKartu(
          pasti: false,
          sementara: false,
          gugur: keadaan.gugur,
          sumber: calon.sumber,
          harga: calon.hargaTitik,
        ),
        jamGugur: keadaan.jam,
      );
    }

    final tanda = ref
        .watch(tandaSementaraProvider(kode))
        .where(
          (x) =>
              x.sisi == sisi &&
              kunciHari(x.tanggalTitik) == hari &&
              (x.baru || x.gugur),
        )
        .firstOrNull;
    if (tanda != null) return _sementara(context, ref, tanda);

    final hasil = ref.watch(titikBalikProvider(kode));
    final t = hasil?.titik
        ?.where((x) => x.sisi == sisi && kunciHari(x.tanggal) == hari)
        .firstOrNull;
    if (t != null) {
      return _titik(
        context,
        ref,
        t: t,
        jenis: pilihKeadaanKartu(
          pasti: t.pasti,
          sementara: false,
          gugur: false,
          sumber: t.sekarang?.sumber,
          harga: t.harga,
        ),
      );
    }
    if (hasil == null || (daftarCalon.isLoading && !daftarCalon.hasValue)) {
      return const [KartuTunggu(tinggi: 240)];
    }
    return _hilang(context);
  }

  /// Blok besar berwarna sisi; [garis] = tanpa isi (sementara).
  Widget _blok({
    required Color warna,
    required List<Widget> anak,
    bool garis = false,
  }) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: garis ? null : warna,
      border: garis ? Border.all(color: warna, width: 2) : null,
      borderRadius: BorderRadius.circular(32),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: anak,
    ),
  );

  Widget _angka(
    String judul,
    String nilai,
    String ket,
    Color tinta, {
    double ukuran = 34,
  }) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          style: HurufSeluler.isi(13, berat: FontWeight.w700, warna: tinta),
        ),
        Text(nilai, style: HurufSeluler.judul(ukuran, warna: tinta)),
        Text(ket, style: HurufSeluler.isi(13, warna: tinta)),
      ],
    ),
  );

  Widget _catatan(String t) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Text(t, style: HurufSeluler.isi(14, warna: WarnaSeluler.teks2)),
  );

  static const String _artiPotensi =
      'Potensi adalah peluang titik ini tetap menjadi dasar atau puncak, '
      'bukan peluang untung.';

  String _persen(int? p) => p == null ? teksKosong : '$p%';

  List<Widget> _titik(
    BuildContext context,
    WidgetRef ref, {
    required TitikBalik t,
    required JenisKartu jenis,
    String? jamGugur,
  }) {
    final pasti = jenis == JenisKartu.pasti;
    final gugur = jenis == JenisKartu.gugur;
    final warna = gugur ? WarnaSeluler.batal : warnaSisiCalon(t.sisi);
    const tinta = WarnaSeluler.dasar;
    final awal = t.harian.isEmpty ? null : t.harian.first;
    final kini = pasti ? null : t.sekarang;
    final rekam = kini ?? awal?.nilai;
    final buy = t.sisi == SisiTitik.buy;
    return [
      _blok(
        warna: warna,
        anak: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${gugur ? '✕ ' : ''}${namaSisi(t.sisi)}'
                  '${gugur ? ' gugur' : ''}',
                  style: HurufSeluler.judul(18, warna: tinta),
                ),
              ),
              Text(
                pasti ? 'pasti' : 'hari ke-${t.umur}',
                style: HurufSeluler.isi(
                  13,
                  berat: FontWeight.w700,
                  warna: tinta,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // MK2: tadi malam (atau kepastian) dan awal selalu bersamaan.
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: 16,
            runSpacing: 8,
            children: [
              if (pasti)
                _angka(
                  'Pasti',
                  t.tanggalPasti == null
                      ? teksKosong
                      : tanggalSingkat(t.tanggalPasti!),
                  teksUbahPasti(t.ubahSaatPasti),
                  tinta,
                )
              else
                _angka(
                  'Potensi tadi malam',
                  _persen(kini?.persen),
                  'rentang ${teksRentang(kini?.rentang)}',
                  tinta,
                  ukuran: 56,
                ),
              _angka(
                'Potensi awal',
                _persen(awal?.nilai.persen),
                awal == null
                    ? teksKosong
                    : '${tanggalSingkat(awal.tanggal)}, tetap',
                tinta,
              ),
            ],
          ),
          if (t.harian.isNotEmpty) ...[
            const SizedBox(height: 10),
            Semantics(
              label: 'Potensi per malam, rincian di daftar di bawah',
              child: SizedBox(
                height: 130,
                child: CustomPaint(painter: PelukisPotensi(t.harian, tinta)),
              ),
            ),
          ],
        ],
      ),
      if (gugur)
        _catatan(
          'Harga ${buy ? 'turun di bawah' : 'naik di atas'} '
          '${formatHargaKode(kode, t.harga)}'
          '${jamGugur == null ? '' : ' pukul $jamGugur'}. Tanda ini tidak '
          'kembali hari ini, walaupun harganya ${buy ? 'naik' : 'turun'} lagi.',
        ),
      if (jenis == JenisKartu.bawah50)
        _catatan('Harga di bawah Rp50, peluang belum bisa dihitung.'),
      if (jenis == JenisKartu.riwayatKurang)
        _catatan('Riwayat saham ini belum cukup, memakai gabungan.'),
      _catatan(_artiPotensi),
      // MK4: riwayat titik, bukan peluang hari ini.
      if (rekam != null)
        _catatan(
          'Dari ${rekam.titikSaham} titik ${namaSisi(t.sisi)} $kode, '
          '${rekam.titikBertahan} bertahan. Itu riwayat, bukan peluang hari '
          'ini. Gabungan semua saham ${_persen(rekam.gabungan)}.',
        ),
      const SizedBox(height: 14),
      ..._grafik(ref, t.tanggal, t.harga),
      if (t.harian.isNotEmpty) ...[
        const SizedBox(height: 10),
        KartuSeluler(
          isi: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (final h in t.harian.reversed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: MergeSemantics(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Hari ${h.umur}, ${tanggalSingkat(h.tanggal)}',
                            style: HurufSeluler.isi(13),
                          ),
                        ),
                        Text(
                          'tutup ${formatHargaKode(kode, h.tutup)} · '
                          '${_persen(h.nilai.persen)}',
                          style: HurufSeluler.isi(
                            13,
                            berat: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
      _catatan(
        'Titik ${buy ? 'terendah' : 'tertinggi'} '
        '${formatHargaKode(kode, t.harga)}, ${tanggalSingkat(t.tanggal)}.'
        '${pasti || gugur ? '' : ' Calon gugur bila harga ${buy ? 'turun di bawahnya' : 'naik di atasnya'}.'}',
      ),
    ];
  }

  List<Widget> _sementara(
    BuildContext context,
    WidgetRef ref,
    TandaSiang t,
  ) {
    final buy = t.sisi == SisiTitik.buy;
    final gugur = t.gugur;
    final warna = gugur ? WarnaSeluler.batal : warnaSisiCalon(t.sisi);
    final h = ref.watch(hargaSiangProvider(kode));
    final semalam = t.semalam;
    final cek = [
      ('StochRSI berbalik', t.cek.stoch),
      if (t.cek.candle != null) ('Candle penuh', t.cek.candle!),
      (buy ? 'MACD jenuh lalu pudar' : 'MACD memudar', t.cek.macd),
    ];
    return [
      _blok(
        warna: warna,
        garis: true,
        anak: [
          Text(
            gugur
                ? '✕ ${namaSisi(t.sisi)} gugur${t.jamGugur == null ? '' : ' ${t.jamGugur}'}'
                : '${namaSisi(t.sisi)} sementara',
            style: HurufSeluler.judul(18, warna: warna),
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            runSpacing: 8,
            children: [
              _angka(
                'Potensi tadi malam',
                _persen(semalam?.persen),
                semalam == null
                    ? 'keluar sekitar 20.00 WIB'
                    : 'rentang ${teksRentang(semalam.rentang)}',
                WarnaSeluler.teks,
              ),
              _angka(
                'Potensi awal',
                teksKosong,
                gugur ? 'tidak jadi dihitung' : 'keluar sekitar 20.00 WIB',
                WarnaSeluler.teks,
              ),
            ],
          ),
        ],
      ),
      _catatan(
        gugur
            ? 'Harga ${buy ? 'turun di bawah' : 'naik di atas'} '
                  '${formatHargaKode(kode, t.hargaTitik)}'
                  '${t.jamGugur == null ? '' : ' pukul ${t.jamGugur}'}. Tanda '
                  'ini tidak kembali hari ini, walaupun harganya '
                  '${buy ? 'naik' : 'turun'} lagi.'
            : 'Gugur bila harga ${buy ? 'turun di bawah' : 'naik di atas'} '
                  '${formatHargaKode(kode, t.hargaTitik)} sebelum bursa '
                  'tutup.',
      ),
      _catatan(
        'Jarak dari titik '
        '${t.jarak == null ? teksKosong : '${formatDesimal(t.jarak!, 2)} kali'} '
        'gerak wajar (Rp'
        '${t.atr == null ? teksKosong : formatHarga(t.atr!.roundToDouble())}).',
      ),
      _catatan(
        'Indikasi pendukung${h == null ? '' : ', harga ${jamWib(h.waktuHarga)}'}: '
        '${[for (final (n, v) in cek) '${v ? '✓' : '✕'} $n'].join(', ')}.',
      ),
      _catatan(
        'Dari ${t.titik} titik ${namaSisi(t.sisi)} $kode, ${t.bertahan} '
        'bertahan. Itu riwayat 10 hari bursa, bukan peluang hari ini.',
      ),
      _catatan(_artiPotensi),
      const SizedBox(height: 14),
      ..._grafik(ref, t.tanggalTitik, t.hargaTitik),
    ];
  }

  List<Widget> _terkuat(BuildContext context, WidgetRef ref, DateTime hari) {
    final h = ref.watch(terkuatProvider(kode));
    if (h == null) return const [KartuTunggu(tinggi: 200)];
    final d = susunTerkuat(h, null)
        .where((x) => x.sisi == sisi && kunciHari(x.tanggal) == hari)
        .firstOrNull;
    if (d == null) return _hilang(context);
    final buy = d.sisi == SisiTitik.buy;
    return [
      _blok(
        warna: warnaSisiCalon(d.sisi),
        anak: [
          Row(
            children: [
              TagSisiHp(d.sisi),
              const Spacer(),
              Text(
                tanggalSingkat(d.tanggal),
                style: HurufSeluler.isi(13, warna: WarnaSeluler.dasar),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _angka(
            'Potensi',
            teksKosong,
            'Saham terkuat tidak punya persen.',
            WarnaSeluler.dasar,
          ),
          const SizedBox(height: 8),
          _angka(
            'Tutup hari itu',
            formatHargaKode(kode, d.harga),
            'Sebab: ${d.sebab ?? teksKosong}',
            WarnaSeluler.dasar,
          ),
        ],
      ),
      if (buy)
        _catatan(
          d.patah == null
              ? 'BUY masih berjalan, belum tren patah.'
              : 'Berakhir ${tanggalSingkat(d.patah!)}: tren patah.',
        ),
      _catatan(
        'Indikator pendukung, bukan saran beli atau jual. Keuntungannya belum '
        'terbukti.',
      ),
      const SizedBox(height: 14),
      ..._grafik(ref, d.tanggal, d.harga),
    ];
  }

  /// MK6.
  List<Widget> _grafik(WidgetRef ref, DateTime tglTitik, double hargaTitik) {
    final lapis = ref.watch(dataChartSiangProvider(kode)).value;
    final bar = lapis?.data.bar ?? const [];
    final potong = bar.length > 61 ? bar.sublist(bar.length - 61) : bar;
    final tandai = potong.indexWhere(
      (b) => kunciHari(b.tradeDate) == kunciHari(tglTitik),
    );
    final potret = ref.watch(potretSiangProvider(kode)).value ?? const [];
    Widget kartu(String judul, String ket, Widget grafik) => KartuSeluler(
      isi: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              Text(judul, style: HurufSeluler.isi(15, berat: FontWeight.w800)),
              Text(
                ket,
                style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
              ),
            ],
          ),
          const SizedBox(height: 8),
          grafik,
        ],
      ),
    );
    return [
      kartu(
        'Letaknya di chart',
        lapis?.adaHariIni ?? false ? '60 hari + hari ini' : '60 hari',
        GrafikGarisHp(
          label: 'Harga penutupan 60 hari $kode dengan garis titik',
          acuan: hargaTitik,
          tandai: tandai < 0 ? null : tandai,
          titik: [
            for (final b in potong)
              (
                nilai: b.close!,
                teks:
                    '${tanggalSingkat(b.tradeDate)}  '
                    'B ${formatHargaKode(kode, b.open)}  '
                    'T ${formatHargaKode(kode, b.high)}  '
                    'R ${formatHargaKode(kode, b.low)}  '
                    'C ${formatHargaKode(kode, b.close)}',
              ),
          ],
        ),
      ),
      const SizedBox(height: 8),
      kartu(
        'Harga hari ini',
        'garis putus = titik',
        GrafikGarisHp(
          label: 'Harga hari ini $kode dibanding titik',
          acuan: hargaTitik,
          titik: [
            for (final p in potret)
              (
                nilai: p.harga,
                teks:
                    '${jamWib(p.waktuHarga)}  '
                    '${formatHargaKode(kode, p.harga)}',
              ),
          ],
        ),
      ),
    ];
  }
}

/// Harga terkini di kepala halaman: siang bila dipakai, selain itu penutupan.
class _Harga extends ConsumerWidget {
  const _Harga(this.kode);

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bar = ref.watch(dataChartSiangProvider(kode)).value?.data.bar;
    final b = bar == null || bar.isEmpty ? null : bar.last;
    final lalu = bar == null || bar.length < 2 ? null : bar[bar.length - 2];
    final persen = b == null || lalu == null
        ? null
        : (b.close! - lalu.close!) / lalu.close! * 100;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          formatHargaKode(kode, b?.close),
          style: HurufSeluler.judul(28),
        ),
        Text(
          persen == null ? teksKosong : formatPersen(persen, 2),
          style: HurufSeluler.isi(
            14,
            berat: FontWeight.w700,
            warna: persen == null || persen == 0
                ? WarnaSeluler.teks2
                : persen > 0
                ? WarnaSeluler.naik
                : WarnaSeluler.turun,
          ),
        ),
      ],
    );
  }
}
