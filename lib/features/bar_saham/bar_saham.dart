/// Bar saham 56 px di Detail, Analisa swing, Berita, dan Fundamental (DD30
/// sampai DD36, DD40, DD41). Satu komponen, dipasang sekali di shell.
///
/// Hanya menampilkan (DD32): angka harian dari `barisPemindaiProvider`,
/// analisa dari `swingTerbaruProvider` dan `statusAnalisaSwingProvider`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/buy_sell/teks_siang.dart';
import '../../core/berita/hari_bursa.dart';
import '../../core/format/format_angka.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/pemindai.dart';
import '../../core/saham/arti_label.dart' show keteranganSel;
import '../../core/saham/bar_saham.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../core/swing/teks_swing.dart' show teksBelumDievaluasi;
import '../../ui/komponen/penanda_jenuh.dart';
import '../../ui/komponen/zy_focusable.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../arti_label/data_arti_label.dart';
import '../detail/tab_detail.dart';
import '../ihsg/data_pemindai.dart' show barisPemindaiProvider;
import '../ihsg/panel_pemindai.dart' show teksPersenArah, warnaArah;
import '../shell/rute.dart';
import '../swing/data_swing.dart';
import '../swing/format_swing.dart' show sebabBatal, varianStatusSentuh;
import '../utama/data_utama.dart' show tanggalAcuanProvider;
import '../watchlist/data_universe.dart';
import 'data_bar_saham.dart';
import 'pemilih_saham.dart';

/// DD30. Halaman yang memakai bar saham.
const Set<String> rutBarSaham = {
  rutDetail,
  rutSwing,
  rutBerita,
  rutFundamental,
};

/// Ukuran bar saham (kanvas 02).
abstract final class UkuranBarSaham {
  /// Tinggi bar, termasuk garis bawah.
  static const double tinggi = 56;

  /// Lebar tombol kode.
  static const double lebarKode = 98.8;

  /// Lebar blok harga pada lebar penuh. Di bawahnya selebar isinya (USULAN).
  static const double lebarHarga = 236;

  /// Lebar artboard.
  static const double lebarPenuh = 1440;

  /// DD31. Bobot enam sel.
  static const List<double> bobot = [161.8, 202.3, 202.3, 161.8, 194.2, 153.8];

  /// Jarak dalam kiri dan kanan sel, ditambah garis kanan 1 px.
  static const double tepiSel = 25;
}

/// Redup untuk angka basi (DD102).
const double _redupBasi = 0.6;

/// Bar saham. [lokasi] = rute aktif, menentukan aksi tiap sel (DD35).
class BarSaham extends ConsumerStatefulWidget {
  /// Membuat bar saham.
  const BarSaham({required this.lokasi, super.key});

  /// Rute aktif.
  final String lokasi;

  @override
  ConsumerState<BarSaham> createState() => _BarSahamState();
}

class _BarSahamState extends ConsumerState<BarSaham> {
  final _pemilih = OverlayPortalController();
  final _tautan = LayerLink();
  final _fokusKode = FocusNode(debugLabel: 'kode saham');
  static const Object _grup = 'pemilih-saham';

  @override
  void initState() {
    super.initState();
    ref.listenManual(
      sahamTerpilihProvider,
      (_, _) => _pastikanSaham(),
      fireImmediately: true,
    );
    ref.listenManual(sahamHalamanProvider, (_, _) => _pastikanSaham());
  }

  @override
  void didUpdateWidget(BarSaham lama) {
    super.didUpdateWidget(lama);
    if (lama.lokasi != widget.lokasi) {
      if (_pemilih.isShowing) _pemilih.hide();
      _pastikanSaham();
    }
  }

  @override
  void dispose() {
    _fokusKode.dispose();
    super.dispose();
  }

  /// DD41. Halaman saham tidak pernah memakai IHSG: diganti saham terakhir atau
  /// pertama. Dijalankan setelah frame supaya tidak mengubah state saat
  /// membangun.
  void _pastikanSaham() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !isIndeks(ref.read(sahamTerpilihProvider))) return;
      // Perintah "IHSG" memilih dulu lalu pindah tab: jangan dibatalkan.
      final alamat = GoRouter.maybeOf(context)
          ?.routeInformationProvider
          .value
          .uri
          .path;
      if (alamat != null && !rutBarSaham.contains(alamat)) return;
      final s = ref.read(sahamHalamanProvider);
      if (s != null) ref.read(sahamTerpilihProvider.notifier).pilih(s);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _tutup() {
    if (!_pemilih.isShowing) return;
    _pemilih.hide();
    _fokusKode.requestFocus();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    // Semua ref.watch di sini, bukan di dalam LayoutBuilder (di luar build).
    final kode = ref.watch(sahamHalamanProvider);
    final daftar = ref.watch(barisPemindaiProvider);
    BarisPemindai? baris;
    if (kode != null) {
      for (final b in daftar.value ?? const <BarisPemindai>[]) {
        if (b.kode == kode) {
          baris = b;
          break;
        }
      }
    }
    final memuat = !daftar.hasValue && !daftar.hasError;
    final galat = !daftar.hasValue && daftar.hasError;
    final acuan = ref.watch(tanggalAcuanProvider);
    final tanggal = baris?.tanggal;
    final basi =
        tanggal != null &&
        acuan != null &&
        selisihHariBursa(tanggal, acuan) > 0;
    final harga = _Harga(
      kode: kode,
      baris: baris,
      memuat: memuat,
      basi: basi,
      tampil: kode == null ? null : ref.watch(hargaTampilProvider(kode)),
    );
    final data = _data(kode, baris, memuat: memuat, galat: galat, basi: basi);

    return CompositedTransformTarget(
      link: _tautan,
      child: OverlayPortal(
        controller: _pemilih,
        overlayChildBuilder: (context) => Positioned(
          width: UkuranPemilihSaham.lebar,
          child: CompositedTransformFollower(
            link: _tautan,
            showWhenUnlinked: false,
            targetAnchor: Alignment.bottomLeft,
            child: Align(
              alignment: Alignment.topLeft,
              child: TapRegion(
                groupId: _grup,
                // DD39: klik di luar menutup.
                onTapOutside: (_) {
                  _pemilih.hide();
                  setState(() {});
                },
                child: PanelPemilihSaham(
                  terpilih: kode,
                  // DD40: hanya saham terpilih yang berubah; halaman, sub tab,
                  // chip, dan rentang tetap.
                  onPilih: (k) {
                    ref.read(sahamTerpilihProvider.notifier).pilih(k);
                    _tutup();
                  },
                  onTutup: _tutup,
                ),
              ),
            ),
          ),
        ),
        child: Container(
          key: const Key('dd-saham-bar'),
          height: UkuranBarSaham.tinggi,
          decoration: const BoxDecoration(
            color: ZyColors.panel,
            border: Border(bottom: BorderSide(color: ZyColors.line)),
          ),
          child: LayoutBuilder(
            builder: (context, batas) => _isi(
              kode,
              harga,
              data,
              penuh: batas.maxWidth >= UkuranBarSaham.lebarPenuh,
            ),
          ),
        ),
      ),
    );
  }

  Widget _isi(
    String? kode,
    Widget harga,
    List<_DataSel> data, {
    required bool penuh,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TapRegion(
          groupId: _grup,
          child: _TombolKode(
            kode: kode,
            fokus: _fokusKode,
            onTap: () {
              _pemilih.toggle();
              setState(() {});
            },
          ),
        ),
        if (penuh)
          SizedBox(width: UkuranBarSaham.lebarHarga, child: harga)
        else
          harga,
        Expanded(
          child: LayoutBuilder(
            builder: (context, batas) => _sel(context, batas.maxWidth, data),
          ),
        ),
      ],
    );
  }

  /// Isi enam sel untuk [kode].
  List<_DataSel> _data(
    String? kode,
    BarisPemindai? baris, {
    required bool memuat,
    required bool galat,
    required bool basi,
  }) {
    final universeGagal = ref.watch(daftarUniverseProvider).hasError;
    // Universe gagal dibaca: tanda B tidak diketahui, bukan "bukan saham B".
    final adaB = universeGagal ? null : baris?.adaB;
    final kategori = baris?.kategoriTampil;
    final acuan = ref.watch(tanggalAcuanProvider);

    final diDetail = widget.lokasi == rutDetail;
    final tab = diDetail ? ref.watch(tabDetailProvider) : null;
    // DD35: di halaman lain sel membuka Arti label pada entrinya.
    final arti = ref.watch(artiLabelProvider.select((s) => s?.entri));
    VoidCallback keArti(String id) =>
        () => ref.read(artiLabelProvider.notifier).alihEntri(id);
    VoidCallback keTab(String id, TabDetail t) => !diDetail
        ? keArti(id)
        : () {
            ref.read(tabDetailProvider.notifier).pilih(t);
            // Setelah isi sub tab diukur, supaya guliran tidak terjepit di
            // tinggi halaman yang lama.
            final minta = ref.read(mintaTampilTabProvider.notifier).minta;
            WidgetsBinding.instance.addPostFrameCallback((_) => minta());
            WidgetsBinding.instance.ensureVisualUpdate();
          };

    /// Sel dari angka harian: memuat dan galat menimpa isinya.
    _DataSel harian(
      String id,
      String nama,
      String? tooltip,
      IsiSel isi, {
      bool aktif = false,
      bool wajib = false,
      VoidCallback? onTap,
    }) {
      final varian = isi.kondisi == null
          ? _warnaNada(isi.nada)
          : (latar: isi.kondisi!.latar, teks: isi.kondisi!.warna);
      String beri(String t) =>
          isi.kondisi == null ? t : '${isi.kondisi!.simbol} $t';
      final tag = isi.tag == null ? null : beri(isi.tag!);
      final siap = !memuat && !galat;
      return _DataSel(
        id: id,
        nama: nama,
        tooltip: siap ? tooltip : null,
        tag: siap ? tag : null,
        tagRingkas: siap ? [for (final t in isi.tagRingkas) beri(t)] : const [],
        latar: varian.latar,
        warna: varian.teks,
        keterangan: galat ? 'gagal dibaca' : (memuat ? null : isi.keterangan),
        pengganti: memuat ? '…' : teksKosong,
        redup: basi,
        aktif: aktif || arti == id,
        wajib: siap && wajib,
        onTap: onTap,
      );
    }

    final alasan = baris?.alasan;
    return [
      harian(
        'sinyal',
        'Sinyal',
        keteranganSel['sinyal'],
        selSinyal(baris?.sinyal),
        // DD35, DD65. Membuka tab Teknikal di panel kanan.
        onTap: diDetail
            ? () => ref.read(mintaTeknikalProvider.notifier).minta()
            : keArti('sinyal'),
      ),
      harian(
        'big',
        'Big player',
        keteranganSel['big'],
        selKelompok(kategori?.big, adaB: adaB),
        aktif: tab == TabDetail.broker,
        onTap: keTab('big', TabDetail.broker),
      ),
      harian(
        'ritel',
        'Ritel',
        keteranganSel['ritel'],
        selKelompok(kategori?.ritel, adaB: adaB),
        onTap: keTab('ritel', TabDetail.broker),
      ),
      harian(
        'jenuh',
        'Jenuh bawah',
        keteranganSel['jenuh'],
        selJenuh(baris?.jenuh, acuan: acuan),
        aktif: tab == TabDetail.jenuhBawah,
        onTap: keTab('jenuh', TabDetail.jenuhBawah),
      ),
      harian(
        'perhatian',
        'Perhatian',
        alasan == null
            ? null
            : alasan.isEmpty
            ? 'tidak ada alasan'
            : alasan.map(teksAlasanKalimat).join('\n'),
        selPerhatian(alasan),
        wajib: (alasan?.length ?? 0) > 1,
        // DD35: Perhatian selalu membuka Arti label.
        onTap: keArti('perhatian'),
      ),
      _swing(
        kode,
        aktif:
            widget.lokasi == rutSwing ||
            tab == TabDetail.analisa ||
            arti == 'swing',
        onTap: keTab('swing', TabDetail.analisa),
      ),
    ];
  }

  /// Sel Analisa swing: status dan tanggal analisa terbaru.
  _DataSel _swing(String? kode, {required bool aktif, VoidCallback? onTap}) {
    _DataSel sel({
      String? tag,
      ZyTagVarian varian = ZyTagVarian.kosong,
      String? keterangan,
      String pengganti = teksKosong,
    }) => _DataSel(
      id: 'swing',
      nama: 'Analisa swing',
      tag: tag,
      latar: varian.latar,
      warna: varian.warnaTeks,
      keterangan: keterangan,
      // Tanggal bagian dari isi sel (DD33), bukan sekadar catatan.
      wajib: tag != null,
      pengganti: pengganti,
      aktif: aktif,
      onTap: onTap,
    );

    if (kode == null) return sel();
    final terbaru = ref.watch(swingTerbaruProvider(kode));
    if (!terbaru.hasValue) {
      return terbaru.hasError
          ? sel(keterangan: 'gagal dibaca')
          : sel(pengganti: '…');
    }
    final a = terbaru.value;
    if (a == null) return sel();
    final tanggal = tanggalSingkat(a.tanggal);
    return switch (ref.watch(statusAnalisaSwingProvider(a.id))) {
      StatusSwingMemuat() => sel(
        tag: '… MEMUAT',
        varian: ZyTagVarian.info,
        keterangan: tanggal,
      ),
      StatusSwingGalat() => sel(
        tag: 'GAGAL DIBACA',
        varian: ZyTagVarian.gagal,
        keterangan: tanggal,
      ),
      StatusSwingBelum() => sel(tag: teksBelumDievaluasi, keterangan: tanggal),
      StatusSwingAda(:final status) => sel(
        tag:
            sebabBatal(status, levelBatal: a.levelBatal)?.tag ??
            status.status.tag,
        varian: varianStatusSentuh(status.status),
        keterangan: tanggal,
      ),
    };
  }

  /// DD31, DD36. Enam sel selebar [lebar].
  Widget _sel(BuildContext context, double lebar, List<_DataSel> data) {
    final dasar = DefaultTextStyle.of(context).style;
    final skala = MediaQuery.textScalerOf(context);
    double ukur(String teks, TextStyle gaya) {
      final p = TextPainter(
        text: TextSpan(text: teks, style: dasar.merge(gaya)),
        textDirection: TextDirection.ltr,
        textScaler: skala,
        maxLines: 1,
      )..layout();
      final l = p.width;
      p.dispose();
      return l;
    }

    double lebarTag(_DataSel s, String? tag) => tag == null
        ? ukur(s.pengganti, ZyText.labelStatus)
        : ukur(tag, ZyText.labelStatus) + 12;

    // Nama dan isi diukur dengan sisa 0,5 px agar tidak terpotong pembulatan.
    final susunan = susunSel(lebar, UkuranBarSaham.bobot, [
      for (final s in data)
        UkuranSel(
          nama: ukur(s.nama, ZyText.keterangan) + 0.5,
          tag: lebarTag(s, s.tag) + 0.5,
          ringkas: [for (final t in s.tagRingkas) lebarTag(s, t) + 0.5],
          catatan: s.keterangan == null
              ? 0
              : 6 + ukur(s.keterangan!, ZyText.keterangan),
          wajib: s.wajib,
        ),
    ], tepi: UkuranBarSaham.tepiSel);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < data.length; i++)
          SizedBox(
            width: susunan.lebar[i],
            child: _SelBar(
              data: data[i],
              tag: susunan.pilihan[i].tag == 0 || data[i].tagRingkas.isEmpty
                  ? data[i].tag
                  : data[i].tagRingkas[susunan.pilihan[i].tag - 1],
              keterangan: susunan.pilihan[i].catatan
                  ? data[i].keterangan
                  : null,
            ),
          ),
      ],
    );
  }
}

({Color latar, Color teks}) _warnaNada(NadaSel nada) => switch (nada) {
  NadaSel.naik => (latar: ZyColors.tagSegarBg, teks: ZyColors.up),
  NadaSel.turun => (latar: ZyColors.tagNegBg, teks: ZyColors.tagNegFg),
  NadaSel.peringatan => (latar: ZyColors.tagSebagianBg, teks: ZyColors.warn),
  NadaSel.netral => (latar: ZyColors.tagInfoBg, teks: ZyColors.tagInfoFg),
};

/// Data tampil satu sel.
class _DataSel {
  const _DataSel({
    required this.id,
    required this.nama,
    required this.latar,
    required this.warna,
    this.tooltip,
    this.tag,
    this.tagRingkas = const [],
    this.keterangan,
    this.pengganti = teksKosong,
    this.redup = false,
    this.aktif = false,
    this.wajib = false,
    this.onTap,
  });

  final String id;
  final String nama;
  final String? tooltip;
  final String? tag;
  final List<String> tagRingkas;
  final Color latar;
  final Color warna;
  final String? keterangan;

  /// Teks bila [tag] null: "-" (tidak ada data) atau "…" (memuat).
  final String pengganti;
  final bool redup;
  final bool aktif;

  /// Keterangannya bagian dari isi sel (DD33), dipertahankan selama muat.
  final bool wajib;

  /// Null = sel tanpa aksi (tanpa kursor tangan).
  final VoidCallback? onTap;
}

class _SelBar extends StatelessWidget {
  const _SelBar({required this.data, this.tag, this.keterangan});

  final _DataSel data;
  final String? tag;
  final String? keterangan;

  @override
  Widget build(BuildContext context) {
    final ucapan = [
      '${data.nama}: ${data.tag ?? data.pengganti}',
      ?data.keterangan,
    ].join(', ');
    Widget isi(bool hover) => Container(
      padding: const EdgeInsets.fromLTRB(12, 8.5, 12, 0),
      decoration: BoxDecoration(
        color: data.aktif || hover ? ZyColors.rowSel : null,
        border: const Border(right: BorderSide(color: ZyColors.rowLine)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            data.nama,
            maxLines: 1,
            softWrap: false,
            style: ZyText.keterangan,
          ),
          const SizedBox(height: 3),
          Opacity(
            opacity: data.redup ? _redupBasi : 1,
            child: SizedBox(
              height: 19,
              child: Row(
                children: [
                  if (tag == null)
                    Text(
                      data.pengganti,
                      style: ZyText.labelStatus.copyWith(color: ZyColors.dim),
                    )
                  else
                    Container(
                      key: Key('dd-saham-tag-${data.id}'),
                      height: 19,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                        color: data.latar,
                        borderRadius: BorderRadius.circular(ZyTag.sudut),
                      ),
                      child: Text(
                        tag!,
                        maxLines: 1,
                        softWrap: false,
                        style: ZyText.labelStatus.copyWith(color: data.warna),
                      ),
                    ),
                  if (keterangan != null) ...[
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        keterangan!,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: ZyText.keterangan,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final kunci = Key('dd-saham-${data.id}');
    final onTap = data.onTap;
    Widget sel = onTap == null
        ? Semantics(
            key: kunci,
            label: ucapan,
            selected: data.aktif ? true : null,
            excludeSemantics: true,
            child: isi(false),
          )
        : ZyFocusable(
            key: kunci,
            semanticLabel: ucapan,
            selected: data.aktif ? true : null,
            radius: 0,
            onTap: onTap,
            builder: (context, hover, fokus) => isi(hover),
          );
    final tooltip = data.tooltip;
    if (tooltip != null) sel = Tooltip(message: tooltip, child: sel);
    return sel;
  }
}

class _TombolKode extends StatelessWidget {
  const _TombolKode({
    required this.kode,
    required this.fokus,
    required this.onTap,
  });

  final String? kode;
  final FocusNode fokus;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: 'Ganti saham',
    child: ZyFocusable(
      key: const Key('dd-saham-kode'),
      focusNode: fokus,
      semanticLabel: 'Saham ${kode ?? teksKosong}, buka pemilih saham',
      radius: 0,
      onTap: onTap,
      builder: (context, hover, berfokus) => Container(
        width: UkuranBarSaham.lebarKode,
        height: UkuranBarSaham.tinggi - 1,
        padding: const EdgeInsets.fromLTRB(14, 0, 12, 0),
        decoration: const BoxDecoration(
          color: ZyColors.rowSel,
          border: Border(right: BorderSide(color: ZyColors.line)),
        ),
        child: Row(
          children: [
            Text(
              kode ?? teksKosong,
              key: const Key('dd-saham-teks-kode'),
              maxLines: 1,
              softWrap: false,
              style: ZyText.kodeBar,
            ),
            const SizedBox(width: 9),
            const CustomPaint(size: Size(10, 6), painter: _Panah()),
          ],
        ),
      ),
    ),
  );
}

/// Panah bawah 10×6 di samping kode.
class _Panah extends CustomPainter {
  const _Panah();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(1, 1)
        ..lineTo(size.width / 2, size.height - 1)
        ..lineTo(size.width - 1, 1),
      Paint()
        ..color = ZyColors.dim
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_Panah lama) => false;
}

/// Harga (LB2) dan ubah harian, dengan baris kedua berisi jam dan keadaan.
/// Data basi diredupkan dan ditandai.
class _Harga extends StatelessWidget {
  const _Harga({
    required this.kode,
    required this.baris,
    required this.memuat,
    required this.basi,
    required this.tampil,
  });

  final String? kode;
  final BarisPemindai? baris;
  final bool memuat;
  final bool basi;
  final HargaTampil? tampil;

  @override
  Widget build(BuildContext context) {
    final t = tampil;
    final siang = t?.siang ?? false;
    final nilai = siang ? t!.harga : baris?.tutup;
    final teks = !siang && memuat
        ? '…'
        : nilai == null
        ? teksKosong
        : formatHargaKode(kode!, nilai);
    final ubah = siang ? t!.ubah : baris?.ubahPct;
    final penutupanBasi = !siang && basi;
    final redup = penutupanBasi || (siang && t!.redup);
    // Aturan e dan f: basi ditandai teks, bukan hanya redup.
    final kedua = penutupanBasi
        ? '◔ Penutupan ${tanggalSingkat(baris!.tanggal!)}'
        : t?.baris;
    final warnaKedua = penutupanBasi
        ? ZyColors.warn
        : switch (t?.nada) {
            NadaBaris.peringatan => ZyColors.warn,
            NadaBaris.basi => ZyColors.tagNegFg,
            NadaBaris.biasa || null => ZyColors.dim,
          };
    return Container(
      key: const Key('dd-saham-harga'),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: ZyColors.line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Opacity(
            opacity: redup ? _redupBasi : 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  teks,
                  key: const Key('dd-saham-tutup'),
                  style: ZyText.hargaBar,
                ),
                // SG5: saat harga siang tampil, ubah yang tidak ada "-".
                if (ubah != null || (siang && nilai != null)) ...[
                  const SizedBox(width: 12),
                  Text(
                    ubah == null ? teksKosong : teksPersenArah(ubah),
                    key: const Key('dd-saham-ubah'),
                    style: ZyText.ubahBar.copyWith(color: warnaArah(ubah)),
                  ),
                ],
              ],
            ),
          ),
          if (kedua != null)
            Text(
              kedua,
              key: const Key('dd-saham-baris'),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              style: ZyText.keterangan.copyWith(color: warnaKedua),
            ),
        ],
      ),
    );
  }
}
