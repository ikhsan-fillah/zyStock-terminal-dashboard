/// Saham bergerak (LS8 sampai LS14, acuan 02). Daftar gerak saham Watchlist
/// hari ini, bukan sinyal.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_siang.dart';
import '../../core/buy_sell/calon.dart';
import '../../core/buy_sell/status_siang.dart';
import '../../core/buy_sell/tabel_peluang.dart' show SisiTitik;
import '../../core/buy_sell/teks_siang.dart';
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/saham_bergerak.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../data/models/harga_siang.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../buy_sell/data_calon.dart';
import '../detail/buy_sell/bingkai_kartu.dart' show TagKartu;
import '../detail/buy_sell/kartu_potensi.dart' show namaSisi, warnaSisi;
import '../shell/rute.dart';
import '../utama/data_utama.dart';
import 'buka_detail.dart';
import 'data_bergerak.dart';
import 'data_pemindai.dart';
import 'panel_pemindai.dart' show teksPersenArah, warnaArah;

/// LS13. Kalimat yang selalu terlihat.
const String kalimatBukanSinyal =
    'Daftar ini menunjukkan gerak, bukan sinyal beli atau jual.';

/// LS13. Hasil uji.
const String kalimatUjiGerak =
    'Pada uji, sesudah saham naik melewati batas alarm, harganya sampai tutup '
    'rata-rata turun 0,5% sampai 1%.';

/// LS12. Tanda paling banyak satu per saham.
typedef TandaGerak = ({SisiTitik sisi, bool sementara});

/// Bobot kolom (LS11).
const List<int> _bobot = [62, 110, 58, 80, 68, 68, 50, 130];

/// Halaman Saham bergerak.
class HalamanBergerak extends ConsumerWidget {
  /// Membuat halaman.
  const HalamanBergerak({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final siang = ref.watch(siangProvider);
    final batas = ref.watch(batasGerakProvider);
    final refDate = ref.watch(tanggalAcuanProvider);
    final kode = [
      for (final b in ref.watch(barisPemindaiProvider).value ?? const [])
        if (b.adaWatchlist) b.kode as String,
    ];
    final status = siang.status;
    final ada =
        status != FreshnessStatus.kosong &&
        status != FreshnessStatus.dimatikan;
    HasilGerak hitung(int b, [Map<String, List<PotretSiang>> p = const {}]) =>
        sahamBergerak(
          kode: kode,
          harga: siang.harga,
          hariIni: siang.hariIni,
          batas: b,
          potret: p,
        );
    // Potret hanya dimuat untuk saham yang tampil.
    final tampil = hitung(batas);
    final potret = {
      if (ada)
        for (final x in [
          ...tampil.naik.sekarang,
          ...tampil.naik.sempat,
          ...tampil.turun.sekarang,
          ...tampil.turun.sempat,
        ])
          x.kode:
              ref.watch(potretSiangProvider(x.kode)).value ??
              const <PotretSiang>[],
    };
    final hasil = hitung(batas, potret);
    final tanda = ada ? _tanda(ref, siang, refDate, kode) : const {};

    final terbaru = waktuHargaTerbaru(
      siang.harga.values.where((h) => h.kode != kodeIhsgYahoo),
      siang.hariIni,
    );
    final selesai =
        terbaru != null &&
        teksUmurHarga(terbaru, siang.sekarang) == 'sesi selesai';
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
        '${FreshnessStatus.basi.ikon} Harga ${jamWib(terbaru)} WIB, '
            '${teksUmurHarga(terbaru, siang.sekarang)}. Daftar ini mungkin '
            'sudah berubah.',
      FreshnessStatus.sebagian => _pesanSebagian(siang, kode),
      _ => null,
    };

    final kepala = Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: const BoxDecoration(
        color: ZyColors.panel,
        border: Border(bottom: BorderSide(color: ZyColors.line)),
      ),
      child: Row(
        children: [
          ZyFocusable(
            key: const Key('gerak-jejak'),
            radius: 2,
            semanticLabel: 'Kembali ke IHSG',
            onTap: () => context.go(rutIhsg),
            builder: (context, hover, fokus) => Text(
              'IHSG',
              style: ZyText.isiTabel.copyWith(
                color: ZyColors.accent,
                decoration: hover ? TextDecoration.underline : null,
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text('/', style: ZyText.keterangan),
          ),
          Text(
            'Saham bergerak',
            style: ZyText.judulPanelBesar.copyWith(fontSize: 17),
          ),
          const SizedBox(width: 12),
          Text(
            'Watchlist, ${kode.length} saham'
            '${selesai ? '. Sesi selesai' : ''}',
            style: ZyText.keterangan,
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Text(
              'Ubah dihitung dari penutupan kemarin. Watchlist diperbarui '
              'tiap 5 menit.',
              textAlign: TextAlign.right,
              style: ZyText.keterangan,
            ),
          ),
        ],
      ),
    );

    Widget kartuBatas(int b) {
      final h = hitung(b);
      final naik = ada ? formatInt(h.naik.sekarang.length) : teksKosong;
      final turun = ada ? formatInt(h.turun.sekarang.length) : teksKosong;
      final dipilih = b == batas;
      return Expanded(
        flex: 2,
        child: Padding(
          padding: const EdgeInsets.only(right: 6),
          child: ZyFocusable(
            key: Key('gerak-batas-$b'),
            radius: 3,
            selected: dipilih,
            semanticLabel: 'Batas $b persen: $naik naik, $turun turun',
            onTap: () => ref.read(batasGerakProvider.notifier).pilih(b),
            builder: (context, hover, fokus) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: dipilih || hover ? ZyColors.rowSel : ZyColors.panel,
                border: Border.all(
                  color: dipilih ? ZyColors.accent : ZyColors.line,
                ),
                borderRadius: BorderRadius.circular(3),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$b%',
                          style: ZyText.isiTabelAngka.copyWith(fontSize: 20),
                        ),
                        const Text(
                          'atau lebih',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ZyText.keterangan,
                        ),
                      ],
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '▲ $naik',
                        style: ZyText.isiTabelAngka.copyWith(color: ZyColors.up),
                      ),
                      Text(
                        '▼ $turun',
                        style: ZyText.isiTabelAngka.copyWith(
                          color: ZyColors.tagNegFg,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final bilah = SizedBox(
      height: 76,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final b in pilihanBatasGerak) kartuBatas(b),
          Expanded(
            flex: 5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: ZyColors.panel,
                border: Border.all(color: ZyColors.line),
                borderRadius: BorderRadius.circular(3),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kalimatBukanSinyal,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.isiTabel,
                  ),
                  SizedBox(height: 4),
                  Text(
                    kalimatUjiGerak,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.keterangan,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    Widget sisi(int arah, SisiGerak s) {
      final naik = arah > 0;
      final kata = naik ? 'naik' : 'turun';
      return _Kotak(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Text(
                  naik ? '▲ Naik' : '▼ Turun',
                  style: ZyText.judulPanelBesar.copyWith(
                    color: naik ? ZyColors.up : ZyColors.tagNegFg,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${s.sekarang.length} saham sekarang, '
                  '${s.sempat.length} sempat',
                  style: ZyText.keterangan,
                ),
              ],
            ),
          ),
          _Baris(
            tinggi: 30,
            sel: [
              for (final t in [
                'Kode',
                'Hari ini',
                'Harga',
                'Ubah',
                'Terjauh',
                'Lewat $batas%',
                'Jam',
                'Tanda',
              ])
                Text(t, style: ZyText.keterangan),
            ],
          ),
          if (s.sekarang.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                s.sempat.isEmpty
                    ? 'Hari ini belum ada yang $kata $batas% atau lebih.'
                    : 'Sekarang tidak ada yang $kata $batas% atau lebih.',
                style: ZyText.isiTabel,
              ),
            ),
          for (final x in s.sekarang)
            _BarisSaham(
              key: Key('gerak-$kata-${x.kode}'),
              saham: x,
              potret: potret[x.kode] ?? const [],
              tanda: tanda[x.kode],
            ),
          if (s.sempat.isNotEmpty) ...[
            Container(
              color: ZyColors.bg1,
              padding: const EdgeInsets.all(12),
              child: Text.rich(
                TextSpan(
                  text: 'Sempat $kata $batas%',
                  style: ZyText.judulPanel,
                  children: const [
                    TextSpan(
                      text: '   sudah kembali di bawah batas',
                      style: ZyText.keterangan,
                    ),
                  ],
                ),
              ),
            ),
            for (final x in s.sempat)
              _BarisSaham(
                key: Key('gerak-sempat-$kata-${x.kode}'),
                saham: x,
                potret: potret[x.kode] ?? const [],
                tanda: tanda[x.kode],
              ),
          ],
        ],
      );
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            context.go(rutIhsg),
      },
      child: Focus(
        autofocus: true,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              kepala,
              Padding(
                padding: const EdgeInsets.all(6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    bilah,
                    const SizedBox(height: 6),
                    if (pesan != null) ...[
                      _Kotak(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(
                              pesan,
                              key: const Key('gerak-pesan'),
                              style: ZyText.isiTabel,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    if (ada)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: sisi(1, hasil.naik)),
                          const SizedBox(width: 6),
                          Expanded(child: sisi(-1, hasil.turun)),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// LS14. "◐ 9 saham belum terambil lagi sejak 11.58 WIB"; null bila tidak ada.
  static String? _pesanSebagian(DataSiang siang, List<String> kode) {
    DateTime? sejak;
    var n = 0;
    for (final k in kode) {
      final h = siang.harga[k];
      final keadaan = keadaanSaham(
        kode: k,
        pilihan: true,
        harga: h,
        putaran: siang.putaran,
        status: siang.status,
        sekarang: siang.sekarang,
      );
      if (keadaan.jenis != JenisKeadaan.belumTerambil) continue;
      n++;
      if (sejak == null || h!.waktuHarga.isBefore(sejak)) {
        sejak = h!.waktuHarga;
      }
    }
    return sejak == null
        ? null
        : '${FreshnessStatus.sebagian.ikon} $n saham belum terambil lagi sejak '
              '${jamWib(sejak)} WIB';
  }

  /// LS12. Sementara didahulukan; tanpa itu hanya calon tadi malam yang gugur.
  static Map<String, TandaGerak> _tanda(
    WidgetRef ref,
    DataSiang siang,
    DateTime? refDate,
    List<String> kode,
  ) {
    final milik = kode.toSet();
    final hasil = <String, TandaGerak>{};
    for (final c in ref.watch(calonHarianProvider).value ?? const []) {
      if (!milik.contains(c.kode)) continue;
      final h = hargaDipakai(
        siang.harga[c.kode],
        refDate: refDate,
        hariIni: siang.hariIni,
        status: siang.status,
      );
      if (h == null) continue;
      if (keadaanTitik(c.sisi, c.hargaTitik, h, const []).gugur) {
        hasil[c.kode] = (sisi: c.sisi, sementara: false);
      }
    }
    final titik = ref.watch(titikSiangProvider).value;
    if (titik == null) return hasil;
    final sementara = barisSementara(
      titik: [
        for (final t in titik)
          if (milik.contains(t.kode)) t,
      ],
      refDate: refDate,
      harga: siang.harga,
      potret: {
        for (final t in titik)
          if (milik.contains(t.kode))
            t.kode:
                ref.watch(potretSiangProvider(t.kode)).value ??
                const <PotretSiang>[],
      },
      hariIni: siang.hariIni,
      status: siang.status,
    );
    for (final b in sementara ?? const <BarisSementara>[]) {
      if (b.gugur) continue;
      hasil[b.titik.kode] = (sisi: b.titik.sisi, sementara: true);
    }
    return hasil;
  }
}

class _Kotak extends StatelessWidget {
  const _Kotak({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: ZyColors.panel,
      border: Border.all(color: ZyColors.line),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

/// Delapan sel berbobot; isi mengecil bila sempit.
class _Baris extends StatelessWidget {
  const _Baris({required this.sel, this.tinggi = 32, this.latar});

  final List<Widget> sel;
  final double tinggi;
  final Color? latar;

  @override
  Widget build(BuildContext context) => Container(
    height: tinggi,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: latar,
      border: const Border(bottom: BorderSide(color: ZyColors.rowLine)),
    ),
    child: Row(
      children: [
        for (final (i, w) in sel.indexed)
          Expanded(
            flex: _bobot[i],
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Align(
                alignment: i >= 2 && i <= 6
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: FittedBox(fit: BoxFit.scaleDown, child: w),
              ),
            ),
          ),
      ],
    ),
  );
}

class _BarisSaham extends ConsumerWidget {
  const _BarisSaham({
    required this.saham,
    required this.potret,
    this.tanda,
    super.key,
  });

  final SahamGerak saham;
  final List<PotretSiang> potret;
  final TandaGerak? tanda;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final x = saham;
    final t = tanda;
    Widget angka(String teks, [Color? warna]) =>
        Text(teks, style: ZyText.isiTabelAngka.copyWith(color: warna));
    final teksTanda = t == null
        ? null
        : t.sementara
        ? '${t.sisi == SisiTitik.buy ? '▲' : '▼'} ${namaSisi(t.sisi)} sementara'
        : '✕ ${namaSisi(t.sisi)} gugur';
    return ZyFocusable(
      radius: 0,
      semanticLabel:
          '${labelKode(x.kode)}, ubah ${teksPersenArah(x.ubah)}'
          '${teksTanda == null ? '' : ', $teksTanda'}. Buka Detail saham',
      onTap: () => bukaDetailSaham(context, ref, x.kode),
      builder: (context, hover, fokus) => _Baris(
        latar: hover ? ZyColors.rowSel : null,
        sel: [
          Text(
            labelKode(x.kode),
            style: ZyText.isiTabelAngka.copyWith(fontWeight: FontWeight.w600),
          ),
          SizedBox(
            width: 120,
            height: 24,
            child: CustomPaint(painter: _Jalur(potret, x)),
          ),
          angka(formatHargaKode(x.kode, x.harga)),
          angka(teksPersenArah(x.ubah), warnaArah(x.ubah)),
          angka('${formatTanda(x.terjauh, 1)}%', ZyColors.dim),
          angka(x.lewat ?? teksKosong),
          angka(jamWib(x.waktuHarga), ZyColors.dim),
          if (t == null)
            const SizedBox.shrink()
          else
            TagKartu(
              teksTanda!,
              kecil: true,
              putus: t.sementara,
              warna: t.sementara ? warnaSisi(t.sisi) : ZyColors.textBright,
              latar: t.sementara ? Colors.transparent : ZyColors.tagInfoBg,
            ),
        ],
      ),
    );
  }
}

/// LS11. Jalur harga hari ini dengan garis tutup kemarin; terputus saat
/// istirahat.
class _Jalur extends CustomPainter {
  const _Jalur(this.potret, this.saham);

  final List<PotretSiang> potret;
  final SahamGerak saham;

  /// Menit WIB sejak 00.00.
  static int _menit(DateTime t) {
    final w = t.toUtc().add(const Duration(hours: 7));
    return w.hour * 60 + w.minute;
  }

  /// Sumbu datar 09.00 sampai 16.15 WIB.
  static const int _awal = 9 * 60;
  static const int _akhir = 16 * 60 + 15;

  @override
  void paint(Canvas canvas, Size size) {
    final dasar = saham.tutupKemarin;
    var bawah = dasar;
    var atas = dasar;
    for (final p in potret) {
      if (p.harga < bawah) bawah = p.harga;
      if (p.harga > atas) atas = p.harga;
    }
    final rentang = atas - bawah == 0 ? 1 : atas - bawah;
    double y(double h) => size.height - 1 - (h - bawah) / rentang * (size.height - 2);
    double x(DateTime t) =>
        ((_menit(t) - _awal) / (_akhir - _awal)).clamp(0.0, 1.0) * size.width;

    final garis = Paint()
      ..color = ZyColors.mute
      ..strokeWidth = 1;
    for (var i = 0.0; i < size.width; i += 5) {
      canvas.drawLine(Offset(i, y(dasar)), Offset(i + 2, y(dasar)), garis);
    }

    final jalur = Path();
    DateTime? sebelum;
    for (final p in potret) {
      final titik = Offset(x(p.waktuHarga), y(p.harga));
      if (sebelum == null ||
          p.waktuHarga.difference(sebelum).inMinutes > 30) {
        jalur.moveTo(titik.dx, titik.dy);
        jalur.lineTo(titik.dx + 1, titik.dy);
      } else {
        jalur.lineTo(titik.dx, titik.dy);
      }
      sebelum = p.waktuHarga;
    }
    canvas.drawPath(
      jalur,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = warnaArah(saham.ubah),
    );
  }

  @override
  bool shouldRepaint(_Jalur lama) =>
      lama.potret != potret || lama.saham != saham;
}
