/// Tanda BUY SELL di atas chart Detail (BS5, BS6, BS6a, IN6, LB4, ST8, ST9).
/// Kartu dibuka sebagai dialog tanpa latar gelap.
library;

import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bersama/data_siang.dart';
import '../../../bersama/saham_terpilih.dart';
import '../../../core/buy_sell/indikator_buy_sell.dart' show kunciHari;
import '../../../core/buy_sell/letak_tanda.dart';
import '../../../core/buy_sell/saham_terkuat.dart';
import '../../../core/buy_sell/siang.dart';
import '../../../core/buy_sell/titik_balik.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../../data/models/price_bar.dart';
import '../../utama/chart/scene_chart.dart';
import 'bingkai_kartu.dart';
import 'data_buy_sell.dart';
import 'kartu_potensi.dart';
import 'kartu_sementara.dart';
import 'kartu_terkuat.dart';

/// BS6a (U). Tekan lebih lama dari ini = melihat rentang, bukan membuka kartu.
const Duration lamaTekanTahan = Duration(milliseconds: 300);

/// BS6. Tinggi area tekan paling kecil.
const double tinggiAreaTekan = 44;

enum JenisTanda { pasti, calon, sementara, gugur }

/// Satu tanda yang digambar.
class DataTanda {
  const DataTanda({
    required this.jenis,
    required this.sisi,
    required this.tanggal,
    required this.harga,
    this.titik,
    this.terkuat = false,
    this.sebab,
    this.patah,
    this.tanggalCandle,
  });

  /// Tanda Saham terkuat (tanpa persen).
  final bool terkuat;

  /// Sebab BUY atau SELL Saham terkuat.
  final String? sebab;

  /// Hari tren patah yang mengakhiri BUY itu (ST8).
  final DateTime? patah;

  final JenisTanda jenis;
  final SisiTitik sisi;
  final DateTime tanggal;
  final double harga;

  /// LS-a. Tanggal candle tempat tanda digambar bila bukan candle titiknya.
  /// [tanggal] dan [harga] tetap milik titik: dipakai mencari kartu, kunci
  /// widget, dan daftar "Tanda sebelumnya" (LS-c).
  final DateTime? tanggalCandle;

  /// Tanggal candle untuk letak, jangkar, dan neon.
  DateTime get tanggalGambar => tanggalCandle ?? tanggal;

  /// Null untuk tanda baru hari ini.
  final TitikBalik? titik;

  String get teks {
    final s = namaSisi(sisi);
    final p = titik?.sekarang?.persen;
    return switch (jenis) {
      JenisTanda.pasti || JenisTanda.sementara => s,
      JenisTanda.calon => p == null ? s : '$s $p%',
      JenisTanda.gugur => '✕ $s',
    };
  }

  /// Label pembaca layar (LB4, IN6).
  String ucapan(String kode) {
    final s = namaSisi(sisi);
    final di = 'di ${formatHargaKode(kode, harga)}, ${tanggalSingkat(tanggal)}';
    return switch (jenis) {
      // LS-f. Tanda baru hari ini; harga dan tanggalnya milik titik.
      JenisTanda.sementara when !terkuat =>
        '$s sementara, muncul hari ini. Titik '
            '${formatHargaKode(kode, harga)}, ${tanggalSingkat(tanggal)}. '
            'Belum punya persen. Buka kartu.',
      JenisTanda.sementara =>
        '$s sementara $di. Belum punya persen. Buka kartu.',
      _ when terkuat => '$s $di. $sebab. Buka kartu.',
      JenisTanda.gugur => '$s gugur $di. Buka kartu.',
      JenisTanda.calon => '$teks $di. Buka kartu.',
      JenisTanda.pasti => '$s $di. ${ketPasti(kode)} Buka kartu.',
    };
  }

  /// IN6.
  String ketPasti(String kode) {
    final t = titik;
    final kapan = t?.tanggalPasti;
    return kapan == null
        ? 'Tanda pasti.'
        : 'Pasti ${tanggalSingkat(kapan)}, ${teksUbahPasti(t!.ubahSaatPasti)}.';
  }
}

/// Menggabungkan titik balik penutupan dengan tanda sementara. Yang sementara
/// menimpa titik di tanggal dan sisi yang sama bila baru atau gugur. Tanda baru
/// (LS-a) digambar di candle [hariIni]; calon lama tetap di titiknya (LS-d).
List<DataTanda> susunTanda(
  List<TitikBalik> titik,
  List<TandaSiang> sementara, {
  DateTime? hariIni,
}) {
  String kunci(SisiTitik s, DateTime t) => '${s.name}${kunciHari(t)}';
  final timpa = {
    for (final t in sementara)
      if (t.baru || t.gugur) kunci(t.sisi, t.tanggalTitik): t,
  };
  return [
    for (final t in titik)
      if (!timpa.containsKey(kunci(t.sisi, t.tanggal)))
        DataTanda(
          jenis: t.pasti ? JenisTanda.pasti : JenisTanda.calon,
          sisi: t.sisi,
          tanggal: t.tanggal,
          harga: t.harga,
          titik: t,
        ),
    for (final t in timpa.values)
      DataTanda(
        jenis: t.gugur ? JenisTanda.gugur : JenisTanda.sementara,
        sisi: t.sisi,
        tanggal: t.tanggalTitik,
        harga: t.hargaTitik,
        tanggalCandle: t.baru ? hariIni : null,
        titik: t.baru
            ? null
            : titik
                  .where(
                    (x) =>
                        x.sisi == t.sisi &&
                        kunciHari(x.tanggal) == kunciHari(t.tanggalTitik),
                  )
                  .firstOrNull,
      ),
  ];
}

class LapisanTanda extends ConsumerWidget {
  const LapisanTanda({required this.kode, required this.scene, super.key});

  final String kode;
  final SceneChart scene;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pilihan = ref.watch(pilihanTandaProvider);
    final s = scene;
    if (s.jumlah > 0) {
      final jendela = (
        kode: kode,
        awal: s.data.bar[s.global(0)].tradeDate,
        akhir: s.data.bar[s.global(s.jumlah - 1)].tradeDate,
      );
      final pelapor = ref.read(jendelaChartProvider.notifier);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) pelapor.lapor(jendela);
      });
    }
    if (pilihan == PilihanTanda.mati || s.jumlah == 0) {
      return const SizedBox.shrink();
    }
    // Kolom tiap tanggal di jendela.
    final indeks = {
      for (var i = 0; i < s.jumlah; i++)
        kunciHari(s.data.bar[s.global(i)].tradeDate): i,
    };
    var tanda = const <DataTanda>[];
    var label = const <({DateTime tanggal, LabelTerkuat label})>[];
    CustomPainter bidang;
    if (pilihan == PilihanTanda.titikBalik) {
      final titik = ref.watch(titikBalikProvider(kode))?.titik;
      if (titik == null) return const SizedBox.shrink();
      tanda = susunTanda(
        titik,
        ref.watch(tandaSementaraProvider(kode)),
        hariIni: s.data.adaHariIni ? s.data.bar.last.tradeDate : null,
      );
      bidang = _Bidang(s, tanda);
    } else {
      final hasil = ref.watch(terkuatProvider(kode));
      if (hasil == null) return const SizedBox.shrink();
      tanda = susunTerkuat(
        hasil,
        ref.watch(sellSementaraProvider(kode)) ? s.data.bar.last : null,
      );
      final nyala = ref.watch(labelNyalaProvider);
      label = [
        for (final l in LabelTerkuat.values)
          if (nyala.contains(l))
            for (var i = 0; i < hasil.bar.length; i++)
              if (hasil.mulai[l]![i] &&
                  indeks.containsKey(kunciHari(hasil.bar[i].tradeDate)))
                (tanggal: hasil.bar[i].tradeDate, label: l),
      ];
      bidang = _BidangTerkuat(s, hasil);
    }
    final tampil = [
      for (final t in tanda)
        if (indeks.containsKey(kunciHari(t.tanggalGambar))) t,
    ];
    // ST9. Lebih dari 130 candle: kode, bukan nama.
    final pendek = s.jumlah > 130;
    String teksLabel(LabelTerkuat l) => pendek ? l.kode : l.nama;
    double lebarTeks(String teks) {
      final p = TextPainter(
        text: TextSpan(text: teks, style: ZyText.labelStatus),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final w = p.width;
      p.dispose();
      return w;
    }

    final area = s.tata.harga;
    JangkarTanda jangkar(DateTime tanggal, bool diAtas, String teks) {
      final i = indeks[kunciHari(tanggal)]!;
      final b = s.data.bar[s.global(i)];
      return (
        x: s.petaX.xTengah(i),
        y: s.petaHarga.y(diAtas ? b.high! : b.low!),
        diAtas: diAtas,
        lebar: lebarTeks(teks) + 14,
      );
    }

    final letak = letakTanda(
      [
        for (final t in tampil)
          jangkar(t.tanggalGambar, t.sisi == SisiTitik.sell, t.teks),
        for (final l in label)
          jangkar(l.tanggal, labelAtas(l.label), teksLabel(l.label)),
      ],
      lebarArea: s.lebarPlot,
      atasArea: area.atas,
      bawahArea: area.bawah,
      candle: [
        for (var i = 0; i < s.jumlah; i++)
          (
            kiri: s.petaX.xTengah(i) - s.petaX.lebarBadan / 2,
            atas: s.petaHarga.y(s.data.bar[s.global(i)].high!),
            lebar: s.petaX.lebarBadan,
            tinggi:
                s.petaHarga.y(s.data.bar[s.global(i)].low!) -
                s.petaHarga.y(s.data.bar[s.global(i)].high!),
          ),
      ],
    );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // BS5, ST8. Bidang tipis.
        Positioned.fill(
          child: IgnorePointer(child: CustomPaint(painter: bidang)),
        ),
        // Cahaya di candle yang ditandai, di bawah kotak tanda.
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              key: const Key('bs-neon'),
              painter: _Neon(s, [
                for (final t in tampil)
                  // LS-b. Neon ikut ke candle tempat tandanya.
                  if (t.jenis != JenisTanda.gugur)
                    (
                      i: indeks[kunciHari(t.tanggalGambar)]!,
                      sisi: t.sisi,
                      sementara: t.jenis == JenisTanda.sementara,
                    ),
              ]),
            ),
          ),
        ),
        for (final (i, l) in label.indexed)
          Positioned(
            left: letak[tampil.length + i].kiri,
            top: letak[tampil.length + i].atas,
            width: letak[tampil.length + i].lebar,
            height: tinggiKotakTanda,
            child: Semantics(
              key: Key('bs-label-${l.label.kode}-${kunciHari(l.tanggal)}'),
              label: '${l.label.nama}, ${tanggalSingkat(l.tanggal)}',
              excludeSemantics: true,
              child: _KotakLabel(teksLabel(l.label), labelAtas(l.label)),
            ),
          ),
        for (final (i, t) in tampil.indexed)
          Positioned(
            left: letak[i].kiri,
            top: letak[i].atas - (tinggiAreaTekan - letak[i].tinggi) / 2,
            width: letak[i].lebar,
            height: tinggiAreaTekan,
            child: _Tombol(
              key: Key('bs-tanda-${t.sisi.name}-${kunciHari(t.tanggal)}'),
              kode: kode,
              tanda: t,
              rentangDiAtas: letak[i].atas > area.atas + 24,
              geser:
                  (letak[i].kiri + letak[i].lebar / 2 - s.lebarPlot / 2) /
                  (s.lebarPlot / 2),
            ),
          ),
      ],
    );
  }
}

/// ST9. P, KT, dan JS di atas candle; lainnya di bawah.
bool labelAtas(LabelTerkuat l) =>
    l == LabelTerkuat.p || l == LabelTerkuat.kt || l == LabelTerkuat.js;

const Map<SebabBuy, String> namaSebabBuy = {
  SebabBuy.volume: 'Volume bangun',
  SebabBuy.tembus: 'Menembus',
  SebabBuy.lanjut: 'Lanjut',
};

/// Tanda Saham terkuat. [hariIni] diisi bila ada SELL sementara (HS13b); BUY
/// tidak punya versi sementara.
List<DataTanda> susunTerkuat(HasilSahamTerkuat h, PriceBar? hariIni) => [
  for (final b in h.buy)
    DataTanda(
      jenis: JenisTanda.pasti,
      sisi: SisiTitik.buy,
      tanggal: h.bar[b.indeks].tradeDate,
      harga: h.bar[b.indeks].close!,
      terkuat: true,
      sebab: namaSebabBuy[b.sebab],
      patah: h.trenPatah
          .where((i) => i > b.indeks)
          .map((i) => h.bar[i].tradeDate)
          .firstOrNull,
    ),
  for (final i in h.sell)
    DataTanda(
      jenis: JenisTanda.pasti,
      sisi: SisiTitik.sell,
      tanggal: h.bar[i].tradeDate,
      harga: h.bar[i].close!,
      terkuat: true,
      sebab: 'StochRSI turun',
    ),
  if (hariIni != null)
    DataTanda(
      jenis: JenisTanda.sementara,
      sisi: SisiTitik.sell,
      tanggal: hariIni.tradeDate,
      harga: hariIni.close!,
      terkuat: true,
    ),
];

class _KotakLabel extends StatelessWidget {
  const _KotakLabel(this.teks, this.atas);

  final String teks;
  final bool atas;

  @override
  Widget build(BuildContext context) {
    final warna = atas ? ZyColors.warn : ZyColors.accent;
    return CustomPaint(
      foregroundPainter: GarisKotak(warna),
      child: ColoredBox(
        color: ZyColors.bg1,
        child: Center(
          child: Text(
            teks,
            maxLines: 1,
            softWrap: false,
            style: ZyText.labelStatus.copyWith(color: warna),
          ),
        ),
      ),
    );
  }
}

/// ST8. Bidang dari BUY sampai tren patah (atau bar terakhir bila berjalan).
class _BidangTerkuat extends CustomPainter {
  const _BidangTerkuat(this.s, this.h);

  final SceneChart s;
  final HasilSahamTerkuat h;

  @override
  void paint(Canvas canvas, Size size) {
    final indeks = {
      for (var i = 0; i < s.data.jumlah; i++)
        kunciHari(s.data.bar[i].tradeDate): i,
    };
    double x(int i) {
      final g = indeks[kunciHari(h.bar[i].tradeDate)] ?? 0;
      return ((g - s.awal) * s.petaX.slot + s.petaX.slot / 2).clamp(
        0.0,
        s.lebarPlot,
      );
    }

    final area = s.tata.harga;
    final cat = Paint()..color = ZyColors.accent.withValues(alpha: 0.06);
    for (final b in h.buy) {
      final akhir =
          h.trenPatah.where((i) => i > b.indeks).firstOrNull ??
          h.bar.length - 1;
      canvas.drawRect(
        Rect.fromLTRB(x(b.indeks), area.atas, x(akhir), area.bawah),
        cat,
      );
    }
  }

  @override
  bool shouldRepaint(_BidangTerkuat lama) => lama.s != s || lama.h != h;
}

/// Cahaya neon mengelilingi candle yang ditandai, sewarna sisinya, supaya
/// jelas tanda itu milik candle mana. Tanda sementara hanya bercahaya, tanpa
/// garis tegas. USULAN.
class _Neon extends CustomPainter {
  const _Neon(this.s, this.candle);

  final SceneChart s;
  final List<({int i, SisiTitik sisi, bool sementara})> candle;

  @override
  void paint(Canvas canvas, Size size) {
    final setengah = s.petaX.lebarBadan / 2 + 3;
    for (final c in candle) {
      final b = s.data.bar[s.global(c.i)];
      final x = s.petaX.xTengah(c.i);
      final kotak = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          x - setengah,
          s.petaHarga.y(b.high!) - 3,
          x + setengah,
          s.petaHarga.y(b.low!) + 3,
        ),
        const Radius.circular(3),
      );
      final warna = warnaSisi(c.sisi);
      canvas.drawRRect(
        kotak,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = warna
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      if (c.sementara) continue;
      canvas.drawRRect(
        kotak,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = warna,
      );
    }
  }

  @override
  bool shouldRepaint(_Neon lama) => lama.s != s || lama.candle != candle;
}

class _Bidang extends CustomPainter {
  const _Bidang(this.s, this.tanda);

  final SceneChart s;
  final List<DataTanda> tanda;

  @override
  void paint(Canvas canvas, Size size) {
    final urut = [
      for (final t in tanda)
        if (t.jenis == JenisTanda.pasti || t.jenis == JenisTanda.calon) t,
    ]..sort((a, b) => a.tanggal.compareTo(b.tanggal));
    final indeks = {
      for (var i = 0; i < s.data.jumlah; i++)
        kunciHari(s.data.bar[i].tradeDate): i,
    };
    final area = s.tata.harga;
    double x(int global) =>
        ((global - s.awal) * s.petaX.slot + s.petaX.slot / 2).clamp(
          0.0,
          s.lebarPlot,
        );
    int? buy;
    final cat = Paint()..color = ZyColors.up.withValues(alpha: 0.04);
    for (final t in urut) {
      final i = indeks[kunciHari(t.tanggal)];
      if (i == null) continue;
      if (t.sisi == SisiTitik.buy) {
        buy ??= i;
      } else if (buy != null) {
        canvas.drawRect(
          Rect.fromLTRB(x(buy), area.atas, x(i), area.bawah),
          cat,
        );
        buy = null;
      }
    }
  }

  @override
  bool shouldRepaint(_Bidang lama) => lama.s != s || lama.tanda != tanda;
}

/// Satu tanda: tekan dan tahan untuk rentang (calon), tekan singkat atau
/// Enter untuk kartu.
class _Tombol extends ConsumerStatefulWidget {
  const _Tombol({
    required this.kode,
    required this.tanda,
    required this.rentangDiAtas,
    required this.geser,
    super.key,
  });

  final String kode;
  final DataTanda tanda;
  final bool rentangDiAtas;

  /// −1 (tepi kiri plot) sampai 1 (tepi kanan): rentang dibuka ke arah dalam.
  final double geser;

  @override
  ConsumerState<_Tombol> createState() => _TombolState();
}

class _TombolState extends ConsumerState<_Tombol> {
  final _rentang = OverlayPortalController();
  final _tautan = LayerLink();
  Timer? _tahan;
  bool _ditekan = false;
  bool _lama = false;
  bool _fokus = false;
  bool _terbuka = false;

  DataTanda get t => widget.tanda;

  bool get _adaRentang =>
      t.jenis == JenisTanda.calon && t.titik?.sekarang?.rentang != null;

  void _tekan() {
    if (_ditekan) return;
    _ditekan = true;
    _lama = false;
    _tahan = Timer(lamaTekanTahan, () => _lama = true);
    if (_adaRentang) _rentang.show();
  }

  /// [buka] false = batal (kursor keluar).
  void _lepas({required bool buka}) {
    if (!_ditekan) return;
    _ditekan = false;
    _tahan?.cancel();
    if (_rentang.isShowing) _rentang.hide();
    // Tekan tahan hanya melihat rentang; tanda tanpa rentang tetap membuka.
    if (buka && (!_lama || !_adaRentang)) _buka();
  }

  Future<void> _buka() async {
    setState(() => _terbuka = true);
    await bukaKartuTanda(context, kode: widget.kode, tanda: t);
    if (mounted) setState(() => _terbuka = false);
  }

  @override
  void dispose() {
    _tahan?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final warna = t.jenis == JenisTanda.gugur
        ? ZyColors.mute
        : warnaSisi(t.sisi);
    final penuh = t.jenis == JenisTanda.pasti;
    final putus = t.jenis == JenisTanda.sementara && !_terbuka;
    final latar = switch (t.jenis) {
      JenisTanda.pasti => warna,
      JenisTanda.calon =>
        t.sisi == SisiTitik.buy ? ZyColors.tagSegarBg : ZyColors.tagNegBg,
      JenisTanda.sementara => Colors.transparent,
      JenisTanda.gugur => ZyColors.tagInfoBg,
    };
    Widget kotak = Container(
      height: tinggiKotakTanda,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: latar,
        borderRadius: BorderRadius.circular(2),
        boxShadow: _terbuka || _fokus
            ? [BoxShadow(color: warna, blurRadius: 6)]
            : null,
      ),
      child: Text(
        t.teks,
        maxLines: 1,
        softWrap: false,
        style: ZyText.labelStatus.copyWith(color: penuh ? ZyColors.bg0 : warna),
      ),
    );
    if (!penuh) {
      kotak = CustomPaint(
        foregroundPainter: GarisKotak(warna, putus: putus),
        child: kotak,
      );
    }
    final rentang = t.titik?.sekarang?.rentang;
    Widget hasil = Semantics(
      button: true,
      label: t.ucapan(widget.kode),
      excludeSemantics: true,
      onTap: _buka,
      child: Focus(
        onFocusChange: (f) {
          setState(() => _fokus = f);
          if (!f) _lepas(buka: false);
        },
        onKeyEvent: (node, e) {
          if (e.logicalKey == LogicalKeyboardKey.enter) {
            if (e is KeyDownEvent) _buka();
            return KeyEventResult.handled;
          }
          if (e.logicalKey != LogicalKeyboardKey.space) {
            return KeyEventResult.ignored;
          }
          if (e is KeyDownEvent) _tekan();
          if (e is KeyUpEvent) _lepas(buka: true);
          return KeyEventResult.handled;
        },
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onExit: (_) => _lepas(buka: false),
          // Tanpa klaim ini halaman yang bisa digulir langsung menang begitu
          // tombol ditekan, lalu mematikan sentuhan ke isinya: klik batal.
          child: RawGestureDetector(
            gestures: {
              EagerGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
                    EagerGestureRecognizer.new,
                    (_) {},
                  ),
            },
            behavior: HitTestBehavior.opaque,
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) => _tekan(),
              onPointerUp: (_) => _lepas(buka: true),
              onPointerCancel: (_) => _lepas(buka: false),
              child: Center(
                child: SizedBox(width: double.infinity, child: kotak),
              ),
            ),
          ),
        ),
      ),
    );
    if (penuh) {
      hasil = Tooltip(
        excludeFromSemantics: true,
        message:
            '${namaSisi(t.sisi)} ${formatHargaKode(widget.kode, t.harga)}. '
            '${t.terkuat ? '${t.sebab}.' : t.ketPasti(widget.kode)}',
        child: hasil,
      );
    }
    return OverlayPortal(
      controller: _rentang,
      overlayChildBuilder: (context) => Positioned(
        width: 150,
        child: CompositedTransformFollower(
          link: _tautan,
          showWhenUnlinked: false,
          // Rentang dibuka ke arah dalam supaya tidak keluar area chart.
          targetAnchor: Alignment(
            widget.geser > 0.5 ? 1 : (widget.geser < -0.5 ? -1 : 0),
            widget.rentangDiAtas ? -0.4 : 0.4,
          ),
          followerAnchor: Alignment(
            widget.geser > 0.5 ? 1 : (widget.geser < -0.5 ? -1 : 0),
            widget.rentangDiAtas ? 1 : -1,
          ),
          child: Align(
            alignment: Alignment(
              widget.geser > 0.5 ? 1 : (widget.geser < -0.5 ? -1 : 0),
              widget.rentangDiAtas ? 1 : -1,
            ),
            child: IgnorePointer(
              child: Container(
                key: const Key('bs-rentang'),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: ZyColors.bg1,
                  border: Border.all(color: warna),
                  borderRadius: BorderRadius.circular(2),
                ),
                child: Text(
                  '${namaSisi(t.sisi)} ${teksRentang(rentang)}',
                  style: ZyText.labelStatus.copyWith(color: warna),
                ),
              ),
            ),
          ),
        ),
      ),
      child: CompositedTransformTarget(link: _tautan, child: hasil),
    );
  }
}

/// Membuka kartu untuk [tanda]. Isinya mengikuti data terbaru; ganti saham
/// menutupnya.
Future<void> bukaKartuTanda(
  BuildContext context, {
  required String kode,
  required DataTanda tanda,
}) => showDialog<void>(
  context: context,
  barrierColor: Colors.transparent,
  builder: (context) => Consumer(
    builder: (context, ref, _) {
      void tutup() => Navigator.of(context).maybePop();
      ref.listen(sahamTerpilihProvider, (_, baru) {
        if (baru != kode) tutup();
      });
      if (tanda.terkuat) {
        final harga = ref.watch(hargaSiangProvider(kode));
        return _diKanan(
          tanda.jenis == JenisTanda.sementara && harga != null
              ? KartuSementara(
                  kode: kode,
                  tanda: null,
                  harga: harga,
                  potret: const [],
                  onTutup: tutup,
                )
              : KartuTerkuat(kode: kode, tanda: tanda, onTutup: tutup),
        );
      }
      final sementara = ref
          .watch(tandaSementaraProvider(kode))
          .where(
            (t) =>
                t.sisi == tanda.sisi &&
                kunciHari(t.tanggalTitik) == kunciHari(tanda.tanggal),
          )
          .firstOrNull;
      final titik = ref
          .watch(titikBalikProvider(kode))
          ?.titik
          ?.where(
            (t) =>
                t.sisi == tanda.sisi &&
                kunciHari(t.tanggal) == kunciHari(tanda.tanggal),
          )
          .firstOrNull;
      final harga = ref.watch(hargaSiangProvider(kode));
      final Widget kartu;
      if (sementara != null &&
          harga != null &&
          (sementara.baru || sementara.gugur)) {
        kartu = KartuSementara(
          kode: kode,
          tanda: sementara,
          harga: harga,
          potret: ref.watch(potretSiangProvider(kode)).value ?? const [],
          onTutup: tutup,
        );
      } else if (titik != null) {
        kartu = KartuPotensi(kode: kode, titik: titik, onTutup: tutup);
      } else {
        kartu = BingkaiKartu(
          onTutup: tutup,
          judul: [Text(kode, style: ZyText.kodeBar.copyWith(fontSize: 15))],
          bagian: const [
            BagianKartu(
              anak: [
                Text(
                  'Tanda ini sudah tidak ada pada data terbaru.',
                  style: ZyText.isiTabel,
                ),
              ],
            ),
          ],
        );
      }
      return _diKanan(kartu);
    },
  ),
);

Widget _diKanan(Widget kartu) => Align(
  alignment: Alignment.topRight,
  child: Padding(
    padding: const EdgeInsets.fromLTRB(16, 96, 16, 16),
    child: kartu,
  ),
);
