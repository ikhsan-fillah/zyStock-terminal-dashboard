import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chart/garis_jenuh.dart';
import '../../../core/chart/rentang_chart.dart';
import '../../../core/chart/zoom_chart.dart' hide rentangBawaan;
import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/format/perubahan.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/status/freshness_status.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_change_text.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/komponen/zy_toggle_group.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../detail/jenuh_bawah/data_jenuh_bawah.dart';
import 'baris_detail.dart';
import 'data_chart_siang.dart';
import 'data_chart.dart';
import 'layer_crosshair.dart';
import 'level_tampil.dart';
import 'painter_chart.dart';
import 'painter_jenuh.dart';
import 'scene_chart.dart';

/// Tinggi tetap area gambar chart. Panel chart menggulir, jadi tinggi ini
/// tidak bergantung pada tinggi panel.
const double tinggiChart = 392;

/// Rentang bawaan: 120H, rentang terbesar dari kanvas (PUTUSAN, disetujui Ikhsan).
const RentangChart rentangBawaan = RentangChart.h120;

/// Chart harga harian satu saham: candlestick, MA20, MA50, volume, RSI, dan
/// MACD, digambar dengan CustomPainter (tanpa paket chart).
///
/// Menampilkan lima keadaan: memuat (kerangka), galat (pesan dan coba lagi),
/// kosong ("BELUM ADA RIWAYAT"), data (chart), dan data kurang dari yang
/// dibutuhkan indikator (garis tidak digambar, legenda "-", ada catatan).
class ChartHarga extends ConsumerWidget {
  /// Membuat chart untuk [kode] (saham atau `^JKSE`).
  const ChartHarga({
    required this.kode,
    this.tinggi = tinggiChart,
    this.denganBollinger = false,
    this.denganZoom = false,
    this.selisihLebarPenuh = 0,
    this.pengaturanZoom = zoomDetail,
    this.denganSrFibo = true,
    this.denganMacd = true,
    this.denganJenuh = false,
    this.denganSiang = false,
    this.lapisan,
    this.simpanTampilan = false,
    this.ringkas = false,
    this.detail,
    super.key,
  });

  /// DD52. Toolbar dan legenda satu baris (halaman IHSG).
  final bool ringkas;

  /// DD63, DD64. Toolbar dan baris nilai halaman Detail; null = bukan Detail.
  final BarisChartDetail? detail;

  /// JB14. Garis support dan penanda jenuh bawah. Hanya chart Detail.
  final bool denganJenuh;

  /// Widget di atas grafik menurut jendela yang tampil (tanda BUY SELL).
  final Widget Function(SceneChart)? lapisan;

  /// SG10. Bar hari ini dari harga siang. Hanya chart Detail.
  final bool denganSiang;

  /// Chip dan batas zoom (Detail: [zoomDetail]; IHSG: [zoomIhsg]).
  final PengaturanZoom pengaturanZoom;

  /// Tombol S/R dan Fibo tersedia (Detail). IHSG: tidak.
  final bool denganSrFibo;

  /// Tombol MACD tersedia (Detail dan Utama). IHSG: tidak (revisi 4f).
  final bool denganMacd;

  /// Lebar plot yang hilang karena panel samping terbuka (Detail, N4). Lebar
  /// plot penuh = lebar plot sekarang + selisih ini; 0 bila panel tertutup.
  final double selisihLebarPenuh;

  /// Kode saham atau `^JKSE`.
  final String kode;

  /// Tinggi area gambar (bawaan [tinggiChart]; Detail memakai yang lebih besar).
  final double tinggi;

  /// Apakah tombol dan pita Bollinger (20, 2) tersedia. Tidak ada di Utama
  /// (PUTUSAN: Utama memakai MACD); Detail menyalakannya.
  final bool denganBollinger;

  /// Mode Detail (N3): rentang chip 30H sampai 120H, zoom scroll, S/R, Fibo.
  final bool denganZoom;

  /// DD40. Chart mengikuti saham terpilih: rentang dan overlay dipertahankan.
  final bool simpanTampilan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nama = labelKode(kode);
    // Didengarkan saja agar tetap hidup selama memuat saham berikutnya.
    if (simpanTampilan) ref.listen(tampilanChartProvider, (_, _) {});
    // JB14. Gagal atau belum dihitung = tanpa garis, chart tetap tampil.
    final jenuh = denganJenuh
        ? ref.watch(hasilJenuhBawahProvider(kode)).value
        : null;
    final AsyncValue<DataChart> sumber;
    if (denganSiang) {
      final l = ref.watch(dataChartSiangProvider(kode));
      sumber = l.hasValue
          ? AsyncData(l.requireValue.data)
          : l.hasError
          ? AsyncError(l.error!, l.stackTrace!)
          : const AsyncLoading();
    } else {
      sumber = ref.watch(dataChartProvider(kode));
    }
    return sumber.when(
      skipLoadingOnReload: true,
      loading: () => _berbingkai(KerangkaChart(nama: nama, tinggi: tinggi)),
      error: (_, _) => _berbingkai(
        GalatChart(
          nama: nama,
          cobaLagi: () => ref.invalidate(dataChartProvider(kode)),
        ),
      ),
      data: (data) => data.kosong
          ? _berbingkai(
              ZyEmptyState(
                judul: 'BELUM ADA RIWAYAT · $nama',
                penjelasan:
                    'Belum ada bar harga dengan OHLC lengkap untuk '
                    '$nama. Aplikasi tidak menebak data yang belum ada.',
                status: FreshnessStatus.kosong,
              ),
            )
          : IsiChart(
              detail: detail,
              lapisan: lapisan,
              key: ValueKey(kode),
              ringkas: ringkas,
              data: data,
              tinggi: tinggi,
              denganBollinger: denganBollinger,
              denganZoom: denganZoom,
              selisihLebarPenuh: selisihLebarPenuh,
              pengaturanZoom: pengaturanZoom,
              denganSrFibo: denganSrFibo,
              denganMacd: denganMacd,
              jenuh: jenuh == null
                  ? null
                  : JenuhChart.susun(jenuh.hari, [
                      // Kondisi hanya dari bar yang sudah tutup.
                      for (final b in data.bar.take(data.jumlahTutup))
                        b.tradeDate,
                    ]),
              onLevelTampil: (level) =>
                  ref.read(levelTampilProvider.notifier).lapor(kode, level),
              awal: simpanTampilan ? ref.read(tampilanChartProvider) : null,
              onUbahTampilan: simpanTampilan
                  ? ref.read(tampilanChartProvider.notifier).simpan
                  : null,
            ),
    );
  }

  /// DD102. Keadaan tanpa chart tetap berbingkai sama di Detail: toolbar
  /// dengan tombol ujungnya dan baris nilai.
  Widget _berbingkai(Widget isi) {
    final d = detail;
    if (d == null) return isi;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ToolbarDetailChart(awal: d.awal, akhir: d.akhir),
        ?d.barisTanda,
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 10, 4),
          child: d.info,
        ),
        Padding(padding: const EdgeInsets.fromLTRB(12, 0, 12, 0), child: isi),
      ],
    );
  }
}

/// Pilihan tampilan chart: rentang dan tombol overlay.
typedef TampilanChart = ({
  RentangChart rentang,
  int rentangPenuh,
  KonfigChart konfig,
});

/// DD40. Pilihan tampilan chart saham terpilih, supaya ganti saham tidak
/// mengembalikannya ke awal. Dibuang saat halaman yang memakainya ditutup
/// (USULAN).
class TampilanChartNotifier extends Notifier<TampilanChart?> {
  @override
  TampilanChart? build() => null;

  /// Mencatat pilihan terakhir pengguna.
  void simpan(TampilanChart tampilan) => state = tampilan;
}

/// Pilihan tampilan chart saham terpilih (DD40).
final tampilanChartProvider =
    NotifierProvider.autoDispose<TampilanChartNotifier, TampilanChart?>(
      TampilanChartNotifier.new,
    );

/// Kerangka saat memuat: kotak setinggi chart.
class KerangkaChart extends StatelessWidget {
  /// Membuat kerangka untuk [nama].
  const KerangkaChart({
    required this.nama,
    this.tinggi = tinggiChart,
    super.key,
  });

  /// Nama tampilan saham.
  final String nama;

  /// Tinggi kerangka.
  final double tinggi;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Memuat chart $nama',
      excludeSemantics: true,
      child: Container(
        height: tinggi,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: ZyColors.bg0,
          border: Border.all(color: ZyColors.line),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text('Memuat chart…', style: ZyText.catatan),
      ),
    );
  }
}

/// Keadaan galat: pesan dan tombol coba lagi.
class GalatChart extends StatelessWidget {
  /// Membuat keadaan galat untuk [nama].
  const GalatChart({required this.nama, required this.cobaLagi, super.key});

  /// Nama tampilan saham.
  final String nama;

  /// Dipanggil saat pengguna menekan "Coba lagi".
  final VoidCallback cobaLagi;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ZyColors.bg0,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ZyTag(ZyTagVarian.gagal, label: 'CHART GAGAL DIMUAT'),
          const SizedBox(height: 6),
          Text(
            'Riwayat harga $nama tidak bisa dibaca.',
            textAlign: TextAlign.center,
            style: ZyText.judulIsi.copyWith(color: ZyColors.dim),
          ),
          const SizedBox(height: 4),
          Text(
            'Periksa koneksi, lalu coba lagi.',
            textAlign: TextAlign.center,
            style: ZyText.isiTabelRapat.copyWith(color: ZyColors.mute),
          ),
          const SizedBox(height: 8),
          ZyButton(label: 'Coba lagi', onPressed: cobaLagi),
        ],
      ),
    );
  }
}

/// Chart dengan toolbar, legenda, dan area gambar untuk [data] yang sudah
/// dihitung. Rentang dan indikator disimpan di sini; mengubahnya hanya
/// memotong jendela, tidak menghitung ulang indikator.
class IsiChart extends StatefulWidget {
  /// Membuat isi chart.
  const IsiChart({
    required this.data,
    this.tinggi = tinggiChart,
    this.denganBollinger = false,
    this.denganZoom = false,
    this.lebarPlotPenuh,
    this.selisihLebarPenuh = 0,
    this.pengaturanZoom = zoomDetail,
    this.denganSrFibo = true,
    this.denganMacd = true,
    this.lapisan,
    this.onLevelTampil,
    this.jenuh,
    this.awal,
    this.onUbahTampilan,
    this.ringkas = false,
    this.detail,
    super.key,
  });

  /// DD52. Toolbar dan legenda satu baris (halaman IHSG).
  final bool ringkas;

  /// DD63, DD64. Susunan halaman Detail; null = bukan Detail.
  final BarisChartDetail? detail;

  /// JB14. Garis dan penanda jenuh bawah; null = tidak ditampilkan.
  /// Widget di atas grafik.
  final Widget Function(SceneChart)? lapisan;

  final JenuhChart? jenuh;

  /// CH8: dipanggil setelah frame dengan level S/R jendela yang tampil, hanya
  /// pada chart yang punya S/R.
  final ValueChanged<LevelTampil>? onLevelTampil;

  /// Chip dan batas zoom.
  final PengaturanZoom pengaturanZoom;

  /// Tombol S/R dan Fibo (dan overlay S/R bawaan nyala) tersedia.
  final bool denganSrFibo;

  /// Tombol MACD tersedia.
  final bool denganMacd;

  /// Dipakai bila [lebarPlotPenuh] null: lebar plot penuh = lebar sekarang +
  /// selisih ini (lebar panel watchlist yang sedang terbuka).
  final double selisihLebarPenuh;

  /// Bar dan indikator.
  final DataChart data;

  /// Tinggi area gambar.
  final double tinggi;

  /// Apakah Bollinger tersedia (dan menyala sejak awal).
  final bool denganBollinger;

  /// Mode Detail (N3).
  final bool denganZoom;

  /// Lebar plot saat watchlist tertutup (acuan ukuran candle). Null = lebar
  /// saat ini, jadi jumlah candle terlihat sama dengan rentang. Watchlist
  /// Detail (N4) mengisinya supaya plot yang menyempit mengurangi hari terlihat.
  final double? lebarPlotPenuh;

  /// DD40. Pilihan tampilan yang dipakai saat dibuat; null = bawaan.
  final TampilanChart? awal;

  /// Dipanggil tiap kali rentang atau overlay berubah.
  final ValueChanged<TampilanChart>? onUbahTampilan;

  @override
  State<IsiChart> createState() => _IsiChartState();
}

class _IsiChartState extends State<IsiChart> {
  late RentangChart _rentang = widget.awal?.rentang ?? rentangBawaan;
  late int _rentangPenuh =
      widget.awal?.rentangPenuh ?? widget.pengaturanZoom.bawaan;
  late KonfigChart _konfig =
      widget.awal?.konfig ??
      KonfigChart(
        bollinger: widget.denganBollinger,
        sr:
            widget.denganZoom &&
            widget.denganSrFibo, // bawaan kanvas: S/R menyala, Fibo mati
        macd: widget.denganMacd, // tab IHSG tanpa MACD: areanya ikut hilang
      );
  final ValueNotifier<int?> _indeks = ValueNotifier<int?>(null);
  final ValueNotifier<Offset?> _posisi = ValueNotifier<Offset?>(null);

  @override
  void dispose() {
    _indeks.dispose();
    _posisi.dispose();
    super.dispose();
  }

  void _ubah({RentangChart? rentang, KonfigChart? konfig, int? rentangPenuh}) {
    _indeks.value = null;
    _posisi.value = null;
    setState(() {
      _rentang = rentang ?? _rentang;
      _rentangPenuh = rentangPenuh ?? _rentangPenuh;
      _konfig = konfig ?? _konfig;
    });
    widget.onUbahTampilan?.call((
      rentang: _rentang,
      rentangPenuh: _rentangPenuh,
      konfig: _konfig,
    ));
  }

  /// S/R dimatikan: tetap dihitung dari jendela yang sama.
  void _laporkanLevel(SceneChart s) {
    final lapor = widget.onLevelTampil;
    if (lapor == null || !widget.denganZoom || !widget.denganSrFibo) return;
    final akhir = math.min(s.awal + s.jumlah, s.data.jumlahTutup);
    if (akhir <= s.awal) return;
    final level = LevelTampil(
      jumlahBar: akhir - s.awal,
      tanggalAkhir: s.data.bar[akhir - 1].tradeDate,
      sr: s.sr ?? srJendelaChart(s.data, awal: s.awal, jumlah: s.jumlah),
      disembunyikan: !s.konfig.sr,
    );
    // Provider tidak boleh diubah saat membangun.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) lapor(level);
    });
  }

  void _hover(PointerEvent e, SceneChart s) {
    _posisi.value = e.localPosition;
    _indeks.value = s.petaX.indeksDariX(e.localPosition.dx);
  }

  void _keluar() {
    _indeks.value = null;
    _posisi.value = null;
  }

  /// DD64. Nilai dan legenda MA dipecah dua bila tidak muat sebaris pada
  /// [lebar] panel (termasuk jarak tepi 22 dan jarak tengah 10).
  bool _perluDuaBaris(BarisChartDetail detail, double lebar) {
    final skala = MediaQuery.textScalerOf(context);
    double ukur(String teks) {
      final p = TextPainter(
        text: TextSpan(text: teks, style: ZyText.angkaKecil),
        textDirection: TextDirection.ltr,
        textScaler: skala,
      )..layout();
      final w = p.width;
      p.dispose();
      return w;
    }

    final d = widget.data;
    final akhir = d.jumlah - 1;
    String harga(double? v) =>
        v == null ? teksKosong : formatHargaKode(d.kode, v);
    final legenda = [
      if (_konfig.ma20) 'MA20 ${harga(akhir < 0 ? null : d.ma20[akhir])}',
      if (_konfig.ma50) 'MA50 ${harga(akhir < 0 ? null : d.ma50[akhir])}',
      if (_konfig.bollinger)
        'BB ${harga(akhir < 0 ? null : d.bollingerAtas[akhir])}/'
            '${harga(akhir < 0 ? null : d.bollingerBawah[akhir])}',
      '000 hari bursa',
    ];
    final lebarLegenda =
        legenda.fold<double>(0, (a, t) => a + ukur(t)) +
        11 * (legenda.length - 1);
    return detail.lebarTambahan + ukur(detail.teksNilai) + lebarLegenda + 32 >
        lebar;
  }

  Widget _gambarBerjarak(Widget isi) => widget.detail == null
      ? isi
      : Padding(padding: const EdgeInsets.fromLTRB(12, 0, 2, 0), child: isi);

  /// DD63. Rentang, MA 20, MA 50, Bollinger, S/R, Fibo, Gap, Volume,
  /// Stoch RSI, MACD.
  Widget _toolbarDetail(BarisChartDetail detail) {
    final k = _konfig;
    final zoom = widget.pengaturanZoom;
    Widget chip(String label, bool nyala, KonfigChart Function() balik) =>
        ChipChart(
          label: label,
          nyala: nyala,
          rapat: true,
          ucap: '$label ${nyala ? 'tampil' : 'tersembunyi'}',
          onTap: () => _ubah(konfig: balik()),
        );
    return ToolbarDetailChart(
      awal: detail.awal,
      akhir: detail.akhir,
      rentang: [
        for (final r in zoom.chip)
          ChipChart(
            label: zoom.labelChip(r),
            angka: true,
            rapat: true,
            // Rentang hasil zoom: tidak ada chip menyala.
            nyala: _rentangPenuh == r,
            ucap: zoom.labelChip(r),
            onTap: () => _ubah(rentangPenuh: r),
          ),
      ],
      indikator: [
        chip('MA 20', k.ma20, () => k.salin(ma20: !k.ma20)),
        chip('MA 50', k.ma50, () => k.salin(ma50: !k.ma50)),
        if (widget.denganBollinger)
          chip(
            'Bollinger',
            k.bollinger,
            () => k.salin(bollinger: !k.bollinger),
          ),
        if (widget.denganSrFibo) ...[
          chip('S/R', k.sr, () => k.salin(sr: !k.sr)),
          chip('Fibo', k.fibo, () => k.salin(fibo: !k.fibo)),
          chip('Gap', k.gap, () => k.salin(gap: !k.gap)),
        ],
        chip('Volume', k.volume, () => k.salin(volume: !k.volume)),
        chip('Stoch RSI', k.rsi, () => k.salin(rsi: !k.rsi)),
        if (widget.denganMacd)
          chip('MACD', k.macd, () => k.salin(macd: !k.macd)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final detail = widget.detail;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (detail != null) ...[
          _toolbarDetail(detail),
          ?detail.barisTanda,
        ] else if (!widget.ringkas) ...[
          _Toolbar(
            rentang: _rentang,
            konfig: _konfig,
            denganBollinger: widget.denganBollinger,
            denganZoom: widget.denganZoom,
            pengaturanZoom: widget.pengaturanZoom,
            denganSrFibo: widget.denganSrFibo,
            denganMacd: widget.denganMacd,
            rentangPenuh: _rentangPenuh,
            onRentangPenuh: (r) => _ubah(rentangPenuh: r),
            onRentang: (r) => _ubah(rentang: r),
            onKonfig: (k) => _ubah(konfig: k),
          ),
          const SizedBox(height: 8),
        ],
        LayoutBuilder(
          builder: (context, batas) {
            // Detail: gambar berjarak 12 di kiri dan 2 di kanan panel.
            final lebar = detail == null ? batas.maxWidth : batas.maxWidth - 14;
            final dua =
                detail != null && _perluDuaBaris(detail, batas.maxWidth);
            final tinggi = widget.tinggi - (dua ? tambahBarisNilai : 0);
            final lebarPlot = lebar - lebarSumbuHarga;
            final scene = SceneChart.buat(
              data: data,
              rentang: _rentang,
              konfig: _konfig,
              ukuran: Size(lebar, tinggi),
              jenuh: widget.jenuh,
              jumlahBar: widget.denganZoom
                  ? candleTerlihat(
                      rentangPenuh: _rentangPenuh,
                      lebarPlot: lebarPlot,
                      pengaturan: widget.pengaturanZoom,
                      lebarPlotPenuh:
                          widget.lebarPlotPenuh ??
                          (lebarPlot + widget.selisihLebarPenuh),
                    )
                  : null,
            );
            _laporkanLevel(scene);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (detail != null)
                  _BarisNilai(
                    info: detail.info,
                    duaBaris: dua,
                    scene: scene,
                    indeks: _indeks,
                  )
                else if (widget.ringkas)
                  _BarisRingkas(
                    konfig: _konfig,
                    pengaturanZoom: widget.pengaturanZoom,
                    rentangPenuh: _rentangPenuh,
                    onRentangPenuh: (r) => _ubah(rentangPenuh: r),
                    onKonfig: (k) => _ubah(konfig: k),
                    scene: scene,
                    indeks: _indeks,
                  )
                else ...[
                  _Legenda(scene: scene, indeks: _indeks),
                  if (widget.denganZoom)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        teksHariTerlihat(scene.jumlah),
                        key: const ValueKey('teks-hari-terlihat'),
                        style: ZyText.catatan,
                      ),
                    ),
                ],
                if (detail == null) SizedBox(height: widget.ringkas ? 7 : 6),
                _gambarBerjarak(
                  _AreaGambar(
                    zoom: widget.denganZoom,
                    onZoom: (masuk) => _ubah(
                      rentangPenuh: widget.pengaturanZoom.zoom(
                        _rentangPenuh,
                        masuk: masuk,
                      ),
                    ),
                    lapisan: widget.lapisan?.call(scene),
                    scene: scene,
                    indeks: _indeks,
                    posisi: _posisi,
                    onHover: (e) => _hover(e, scene),
                    onKeluar: _keluar,
                  ),
                ),
                _gambarBerjarak(_CatatanKurang(scene: scene)),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.rentang,
    required this.konfig,
    required this.denganBollinger,
    required this.denganZoom,
    required this.pengaturanZoom,
    required this.denganSrFibo,
    required this.denganMacd,
    required this.rentangPenuh,
    required this.onRentangPenuh,
    required this.onRentang,
    required this.onKonfig,
  });

  final RentangChart rentang;
  final KonfigChart konfig;
  final bool denganBollinger;
  final bool denganZoom;
  final PengaturanZoom pengaturanZoom;
  final bool denganSrFibo;
  final bool denganMacd;
  final int rentangPenuh;
  final ValueChanged<int> onRentangPenuh;
  final ValueChanged<RentangChart> onRentang;
  final ValueChanged<KonfigChart> onKonfig;

  @override
  Widget build(BuildContext context) {
    Widget tombol(String label, bool nyala, KonfigChart Function() balik) =>
        ZyButton(
          label: label,
          kecil: true,
          selected: nyala,
          semanticLabel: '$label ${nyala ? 'tampil' : 'tersembunyi'}',
          onPressed: () => onKonfig(balik()),
        );

    return Wrap(
      spacing: 16,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (denganZoom)
          // Rentang custom (hasil zoom): tidak ada chip menyala (nilai -1).
          ZyToggleGroup<int>(
            kecil: true,
            value: pengaturanZoom.adalahPreset(rentangPenuh)
                ? rentangPenuh
                : -1,
            onChanged: onRentangPenuh,
            items: [
              for (final r in pengaturanZoom.chip)
                ZyToggleItem(r, pengaturanZoom.labelChip(r)),
            ],
          )
        else
          ZyToggleGroup<RentangChart>(
            kecil: true,
            value: rentang,
            onChanged: onRentang,
            items: [
              for (final r in RentangChart.values) ZyToggleItem(r, r.label),
            ],
          ),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            tombol('MA20', konfig.ma20, () => konfig.salin(ma20: !konfig.ma20)),
            tombol('MA50', konfig.ma50, () => konfig.salin(ma50: !konfig.ma50)),
            if (denganBollinger)
              tombol(
                'BB',
                konfig.bollinger,
                () => konfig.salin(bollinger: !konfig.bollinger),
              ),
            if (denganZoom && denganSrFibo) ...[
              tombol('S/R', konfig.sr, () => konfig.salin(sr: !konfig.sr)),
              tombol(
                'Fibo',
                konfig.fibo,
                () => konfig.salin(fibo: !konfig.fibo),
              ),
              tombol('Gap', konfig.gap, () => konfig.salin(gap: !konfig.gap)),
            ],
            tombol(
              'Vol',
              konfig.volume,
              () => konfig.salin(volume: !konfig.volume),
            ),
            tombol(
              'Stoch RSI',
              konfig.rsi,
              () => konfig.salin(rsi: !konfig.rsi),
            ),
            if (denganMacd)
              tombol(
                'MACD',
                konfig.macd,
                () => konfig.salin(macd: !konfig.macd),
              ),
          ],
        ),
      ],
    );
  }
}

/// DD52. Toolbar halaman IHSG: rentang, lalu MA20, MA50, Stoch RSI, Vol; di
/// kanan legenda MA dan jumlah hari. Nilai Stoch RSI hanya tampil saat kursor
/// di atas chart (nilai hari terakhirnya sudah ada di panel Teknikal IHSG).
class _BarisRingkas extends StatelessWidget {
  const _BarisRingkas({
    required this.konfig,
    required this.pengaturanZoom,
    required this.rentangPenuh,
    required this.onRentangPenuh,
    required this.onKonfig,
    required this.scene,
    required this.indeks,
  });

  final KonfigChart konfig;
  final PengaturanZoom pengaturanZoom;
  final int rentangPenuh;
  final ValueChanged<int> onRentangPenuh;
  final ValueChanged<KonfigChart> onKonfig;
  final SceneChart scene;
  final ValueListenable<int?> indeks;

  @override
  Widget build(BuildContext context) {
    Widget tombol(String label, bool nyala, KonfigChart Function() balik) =>
        Padding(
          padding: const EdgeInsets.only(left: 5),
          child: ChipChart(
            label: label,
            nyala: nyala,
            ucap: '$label ${nyala ? 'tampil' : 'tersembunyi'}',
            onTap: () => onKonfig(balik()),
          ),
        );
    final chip = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, r) in pengaturanZoom.chip.indexed)
          Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : 5),
            child: ChipChart(
              label: pengaturanZoom.labelChip(r),
              angka: true,
              // Rentang hasil zoom: tidak ada chip menyala.
              nyala: rentangPenuh == r,
              ucap: pengaturanZoom.labelChip(r),
              onTap: () => onRentangPenuh(r),
            ),
          ),
        const SizedBox(width: 9),
        const SizedBox(
          width: 1,
          height: 16,
          child: ColoredBox(color: ZyColors.lineControl),
        ),
        const SizedBox(width: 4),
        tombol('MA20', konfig.ma20, () => konfig.salin(ma20: !konfig.ma20)),
        tombol('MA50', konfig.ma50, () => konfig.salin(ma50: !konfig.ma50)),
        tombol('Stoch RSI', konfig.rsi, () => konfig.salin(rsi: !konfig.rsi)),
        tombol(
          'Vol',
          konfig.volume,
          () => konfig.salin(volume: !konfig.volume),
        ),
      ],
    );
    final legenda = ValueListenableBuilder<int?>(
      valueListenable: indeks,
      builder: (context, i, _) {
        final s = scene;
        final ada = s.jumlah > 0;
        final sorot = i != null && i < s.jumlah;
        final g = ada ? s.global(sorot ? i : s.jumlah - 1) : 0;
        final d = s.data;
        String harga(double? v) => v == null ? teksKosong : formatDesimal(v, 0);
        final gaya = ZyText.angkaKecil;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (konfig.ma20)
              Text(
                'MA20 ${ada ? harga(d.ma20[g]) : teksKosong}',
                style: gaya.copyWith(color: ZyColors.warn),
              ),
            if (konfig.ma50) ...[
              const SizedBox(width: 11),
              Text(
                'MA50 ${ada ? harga(d.ma50[g]) : teksKosong}',
                style: gaya.copyWith(color: ZyColors.accent),
              ),
            ],
            if (konfig.rsi && ada && sorot) ...[
              const SizedBox(width: 11),
              _teksStoch(
                formatDesimal(d.stochK[g], 1),
                formatDesimal(d.stochD[g], 1),
                gaya,
              ),
            ],
            const SizedBox(width: 11),
            Text(
              '${s.jumlah} hari bursa',
              key: const ValueKey('teks-hari-terlihat'),
              style: gaya,
            ),
          ],
        );
      },
    );
    return Row(
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: chip,
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(fit: BoxFit.scaleDown, child: legenda),
          ),
        ),
      ],
    );
  }
}

/// Nilai Stoch RSI: %K dan %D masing-masing berwarna garisnya (WI1).
Widget _teksStoch(String k, String d, TextStyle gaya) => Text.rich(
  TextSpan(
    children: [
      TextSpan(
        text: 'Stoch %K $k ',
        style: const TextStyle(color: ZyColors.stochK),
      ),
      TextSpan(
        text: '%D $d',
        style: const TextStyle(color: ZyColors.stochD),
      ),
    ],
  ),
  style: gaya,
);

/// DD64. Baris nilai halaman Detail: [info] (O H L C, volume, keterangan) di
/// kiri, legenda MA dan jumlah hari di kanan. Saat kursor di atas grafik, MA
/// mengikuti hari yang ditunjuk dan kiri berganti nilai Stoch RSI dan MACD
/// hari itu (O H L C-nya sudah ada di keterangan kursor).
class _BarisNilai extends StatelessWidget {
  const _BarisNilai({
    required this.info,
    required this.duaBaris,
    required this.scene,
    required this.indeks,
  });

  final Widget info;
  final bool duaBaris;
  final SceneChart scene;
  final ValueListenable<int?> indeks;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int?>(
    valueListenable: indeks,
    builder: (context, i, _) {
      final s = scene;
      final d = s.data;
      final ada = s.jumlah > 0;
      final sorot = ada && i != null && i < s.jumlah;
      final g = ada ? s.global(sorot ? i : s.jumlah - 1) : 0;
      String harga(double? v) =>
          !ada || v == null ? teksKosong : formatHargaKode(d.kode, v);
      String angka(double? v, int digit) =>
          v == null ? teksKosong : formatDesimal(v, digit);
      final gaya = ZyText.angkaKecil;

      final nilaiSorot = [
        if (sorot && s.konfig.rsi)
          _teksStoch(angka(d.stochK[g], 1), angka(d.stochD[g], 1), gaya),
        if (sorot && s.konfig.macd)
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'MACD ${angka(d.macdGaris[g], 2)} ',
                  style: const TextStyle(color: ZyColors.macdGaris),
                ),
                TextSpan(
                  text: 'Sinyal ${angka(d.macdSinyal[g], 2)} ',
                  style: const TextStyle(color: ZyColors.macdSinyal),
                ),
                TextSpan(text: 'Hist ${angka(d.macdHistogram[g], 2)}'),
              ],
            ),
            style: gaya.copyWith(color: ZyColors.accent),
          ),
      ];
      final kiri = nilaiSorot.isEmpty
          ? info
          : Wrap(spacing: 10, runSpacing: 12, children: nilaiSorot);

      final legenda = Wrap(
        spacing: 11,
        runSpacing: 12,
        children: [
          if (s.konfig.ma20)
            Text(
              'MA20 ${harga(ada ? d.ma20[g] : null)}',
              style: gaya.copyWith(color: ZyColors.warn),
            ),
          if (s.konfig.ma50)
            Text(
              'MA50 ${harga(ada ? d.ma50[g] : null)}',
              style: gaya.copyWith(color: ZyColors.accent),
            ),
          if (s.konfig.bollinger)
            Text(
              'BB ${harga(ada ? d.bollingerAtas[g] : null)}/'
              '${harga(ada ? d.bollingerBawah[g] : null)}',
              style: gaya.copyWith(color: ZyColors.accent),
            ),
          Text(
            '${s.jumlah} hari bursa',
            key: const ValueKey('teks-hari-terlihat'),
            style: gaya,
          ),
        ],
      );

      // Hanya item yang muat utuh yang tampil di baris tingginya.
      Widget sebaris(Widget w, double tinggi) => ClipRect(
        child: SizedBox(height: tinggi, child: w),
      );

      final isi = duaBaris
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                sebaris(kiri, 22),
                const SizedBox(height: 2),
                sebaris(legenda, 14),
              ],
            )
          : Row(
              children: [
                Expanded(child: sebaris(kiri, 22)),
                const SizedBox(width: 10),
                legenda,
              ],
            );
      return Container(
        key: const ValueKey('dd-baris-nilai'),
        height: tinggiBarisNilai + (duaBaris ? tambahBarisNilai : 0),
        padding: const EdgeInsets.fromLTRB(12, 1, 10, 1),
        child: isi,
      );
    },
  );
}

/// Legenda nilai di bawah toolbar: nilai bar yang ditunjuk, atau bar terakhir
/// jendela bila tidak ada hover. Indikator tanpa nilai ditulis "-".
class _Legenda extends StatelessWidget {
  const _Legenda({required this.scene, required this.indeks});

  final SceneChart scene;
  final ValueListenable<int?> indeks;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int?>(
      valueListenable: indeks,
      builder: (context, i, _) {
        final s = scene;
        if (s.jumlah == 0) return const SizedBox(height: 14);
        final lokal = (i != null && i < s.jumlah) ? i : s.jumlah - 1;
        final g = s.global(lokal);
        final d = s.data;
        String harga(double? v) =>
            v == null ? teksKosong : formatHargaKode(d.kode, v);
        String angka(double? v, int digit) =>
            v == null ? teksKosong : formatDesimal(v, digit);

        final item = <Widget>[
          if (s.konfig.ma20)
            _ItemLegenda(ZyColors.warn, 'MA20', harga(d.ma20[g])),
          if (s.konfig.ma50)
            _ItemLegenda(ZyColors.accent, 'MA50', harga(d.ma50[g])),
          if (s.konfig.bollinger)
            _ItemLegenda(
              ZyColors.accent,
              'BB 20,2',
              '${harga(d.bollingerAtas[g])} / ${harga(d.bollingerBawah[g])}',
            ),
          if (s.konfig.rsi)
            _ItemLegenda(
              ZyColors.stochK,
              'Stoch RSI 14',
              '%K ${angka(d.stochK[g], 1)}  %D ${angka(d.stochD[g], 1)}',
              bagian: [
                ('%K ${angka(d.stochK[g], 1)}  ', ZyColors.stochK),
                ('%D ${angka(d.stochD[g], 1)}', ZyColors.stochD),
              ],
            ),
          if (s.konfig.macd)
            _ItemLegenda(
              ZyColors.macdGaris,
              'MACD',
              '${angka(d.macdGaris[g], 2)}  '
                  'Sinyal ${angka(d.macdSinyal[g], 2)}  '
                  'Hist ${angka(d.macdHistogram[g], 2)}',
              bagian: [
                ('${angka(d.macdGaris[g], 2)}  ', ZyColors.macdGaris),
                ('Sinyal ${angka(d.macdSinyal[g], 2)}  ', ZyColors.macdSinyal),
                ('Hist ${angka(d.macdHistogram[g], 2)}', ZyColors.dim),
              ],
            ),
        ];
        return Semantics(
          container: true,
          label: 'Legenda indikator',
          excludeSemantics: true,
          child: Wrap(
            spacing: 14,
            runSpacing: 2,
            children: item.isEmpty ? [const SizedBox(height: 14)] : item,
          ),
        );
      },
    );
  }
}

final TextStyle _gayaLegenda = ZyText.isiTabelAngka.copyWith(
  fontSize: 11,
  color: ZyColors.dim,
);

class _ItemLegenda extends StatelessWidget {
  const _ItemLegenda(this.warna, this.nama, this.nilai, {this.bagian});

  final Color warna;
  final String nama;
  final String nilai;

  /// Potongan [nilai] yang warnanya mengikuti garis masing-masing.
  final List<(String, Color)>? bagian;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 10, height: 2, color: warna),
        const SizedBox(width: 5),
        // Satu warna: Text biasa. Stoch dan MACD: tiap garis berwarna sendiri.
        if (bagian case final b?)
          Text.rich(
            TextSpan(
              text: '$nama ',
              children: [
                for (final (teks, w) in b)
                  TextSpan(
                    text: teks,
                    style: TextStyle(color: w),
                  ),
              ],
            ),
            maxLines: 1,
            softWrap: false,
            style: _gayaLegenda,
          )
        else
          Text(
            '$nama $nilai',
            maxLines: 1,
            softWrap: false,
            style: _gayaLegenda,
          ),
      ],
    );
  }
}

/// Area gambar: lapisan statis (tidak digambar ulang saat mouse bergerak) dan
/// lapisan crosshair di RepaintBoundary tersendiri.
class _AreaGambar extends StatelessWidget {
  const _AreaGambar({
    required this.scene,
    required this.indeks,
    required this.posisi,
    required this.onHover,
    required this.onKeluar,
    required this.zoom,
    required this.onZoom,
    this.lapisan,
  });

  /// Di atas crosshair; kursor di atas tandanya menyembunyikan crosshair.
  final Widget? lapisan;

  final bool zoom;
  final ValueChanged<bool> onZoom;
  final SceneChart scene;
  final ValueListenable<int?> indeks;
  final ValueListenable<Offset?> posisi;
  final void Function(PointerHoverEvent) onHover;
  final VoidCallback onKeluar;

  String get _ringkasan {
    final s = scene;
    final d = s.data;
    final nama = labelKode(d.kode);
    if (s.jumlah == 0) return 'Chart harga $nama kosong';
    final g = s.global(s.jumlah - 1);
    final persen = bulatkanUntukTampil(d.perubahanPersen(g), 2);
    final arah = ZyArah.dari(persen);
    final ubah = persen == null
        ? ''
        : ', ${arah.kata} ${formatDesimal(persen.abs(), 2)} persen';
    return 'Chart harga $nama, ${s.jumlah} hari bursa terakhir, '
        'penutupan ${formatHargaKode(d.kode, d.bar[g].close)}$ubah'
        '$_ringkasanJenuh';
  }

  /// JB10, JB14. Kata untuk garis dan simbol jenuh bawah di kanvas.
  String get _ringkasanJenuh {
    final s = scene;
    final j = s.jenuh;
    if (j == null) return '';
    final kini = j.kondisi[s.data.jumlahTutup - 1];
    final garis = j.garis.isNotEmpty && j.garis.last.berlaku
        ? ', garis support '
              '${formatHargaKode(s.data.kode, j.garis.last.support)}'
        : '';
    final tanda = [
      for (final t in j.tanda)
        if (t.indeks >= s.awal && t.indeks < s.awal + s.jumlah)
          '${t.kondisi.kata} ${formatTanggal(s.data.bar[t.indeks].tradeDate)}',
    ];
    return [
      if (kini != null) '. Jenuh bawah: ${kini.kata}$garis',
      if (tanda.isNotEmpty) '. Penanda jenuh bawah: ${tanda.join(', ')}',
    ].join();
  }

  @override
  Widget build(BuildContext context) {
    final ukuran = scene.ukuran;
    final gambar = _gambar(ukuran);
    final atas = lapisan;
    // Scroll di atas chart = zoom (naik: masuk, turun: keluar).
    return Listener(
      onPointerSignal: !zoom
          ? null
          : (e) {
              if (e is PointerScrollEvent && e.scrollDelta.dy != 0) {
                GestureBinding.instance.pointerSignalResolver.register(
                  e,
                  (_) => onZoom(e.scrollDelta.dy < 0),
                );
              }
            },
      child: atas == null
          ? gambar
          : SizedBox(
              width: ukuran.width,
              height: ukuran.height,
              child: Stack(
                children: [
                  gambar,
                  Positioned.fill(child: atas),
                ],
              ),
            ),
    );
  }

  Widget _gambar(Size ukuran) {
    return Semantics(
      container: true,
      label: _ringkasan,
      excludeSemantics: true,
      child: MouseRegion(
        key: const ValueKey('area-gambar-chart'),
        cursor: SystemMouseCursors.precise,
        onHover: onHover,
        onExit: (_) => onKeluar(),
        child: SizedBox(
          width: ukuran.width,
          height: ukuran.height,
          child: Stack(
            children: [
              RepaintBoundary(
                child: Stack(
                  children: [
                    for (final painter in <CustomPainter>[
                      PainterHarga(scene),
                      PainterOverlaySr(scene),
                      PainterJenuh(scene),
                      PainterVolume(scene),
                      PainterRsi(scene),
                      PainterMacd(scene),
                      PainterSumbuTanggal(scene),
                    ])
                      Positioned.fill(child: CustomPaint(painter: painter)),
                  ],
                ),
              ),
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: PainterCrosshair(
                      scene: scene,
                      indeks: indeks,
                      posisi: posisi,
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

/// Catatan bila ada indikator menyala yang belum punya nilai karena riwayat
/// terlalu pendek. Garisnya tidak digambar dan legenda menulis "-".
class _CatatanKurang extends StatelessWidget {
  const _CatatanKurang({required this.scene});

  final SceneChart scene;

  /// Nama indikator menyala yang belum bisa dihitung di bar terakhir.
  static List<String> belumCukup(SceneChart s) {
    final d = s.data;
    final akhir = d.jumlah - 1;
    if (akhir < 0) return const [];
    return [
      if (s.konfig.ma20 && d.ma20[akhir] == null) 'MA20',
      if (s.konfig.ma50 && d.ma50[akhir] == null) 'MA50',
      if (s.konfig.bollinger && d.bollingerAtas[akhir] == null) 'BB',
      if (s.konfig.rsi && (d.stochK[akhir] == null || d.stochD[akhir] == null))
        'Stoch RSI',
      if (s.konfig.macd && d.macdSinyal[akhir] == null) 'MACD',
    ];
  }

  @override
  Widget build(BuildContext context) {
    final kurang = belumCukup(scene);
    if (kurang.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        'Riwayat ${scene.data.jumlah} bar belum cukup untuk '
        '${kurang.join(', ')}. Garisnya tidak digambar dan nilainya ditulis "-".',
        style: ZyText.catatan,
      ),
    );
  }
}
