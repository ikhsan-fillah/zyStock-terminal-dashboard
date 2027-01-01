/// Tab Detail (artboard 3): kepala saham, chart candle, strip analisa swing,
/// teknikal ringkas, "Lebih dalam" (Broker atau Teknikal saham, artboard 13),
/// dan sinyal ML. IHSG tidak punya
/// teknikal per saham, broker, dan prediksi (sama dengan desktop).
library;

import 'dart:async';

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:motor/motor.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../bersama/saham_terpilih.dart';
import '../../core/idx/tick_size.dart';
import '../../core/broker/keadaan_broker.dart';
import '../../core/config/app_config.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/detail_navigasi.dart';
import '../../core/seluler/detail_saham.dart';
import '../../core/seluler/gerak.dart';
import '../../core/seluler/judul_menyusut.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../core/status/freshness_status.dart';
import '../../data/repositories/providers.dart';
import '../../data/seluler/lapisan_cache.dart';
import '../../data/seluler/providers_seluler.dart' show lapisanCacheProvider;
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/gerak_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/broker/data_broker.dart';
import '../swing/data_swing.dart';
import '../utama/data_utama.dart';
import 'aksi_kepala.dart';
import '../utama/chart/data_chart.dart';
import '../fundamental/data_fundamental.dart' show fundamentalAktifProvider;
import 'data_detail.dart';
import 'panel_fundamental_hp.dart';
import 'panel_indikator_siang_hp.dart';
import 'grafik_candle.dart';
import 'data_jenuh_hp.dart';
import 'data_ihsg_seluler.dart';
import 'gerak_getar.dart';
import 'judul_menyusut_hp.dart';
import '../../core/seluler/analisa_otomatis.dart' show baruDariLaptop;
import 'data_laptop_hp.dart';
import 'data_permintaan_hp.dart';
import 'data_tab_ihsg.dart' show kodeWatchlistSayaProvider;
import 'data_teknikal_hp.dart';
import 'halaman_tab.dart';
import 'gulir_tab.dart';
import 'kartu_chart.dart';
import 'kartu_kesegaran_detail.dart';
import 'komponen_analisa_hp.dart';
import 'komponen_ihsg.dart';
import 'kontrol_cache.dart';
import 'layar_chart_penuh.dart';
import 'lembar_cari.dart';
import 'navigasi_detail.dart';
import 'panel_berita_saham_hp.dart';
import 'panel_big_ritel_hp.dart';
import 'panel_broker_summary_hp.dart';
import 'panel_flow_hp.dart';
import 'panel_minta_analisa_hp.dart';
import 'panel_ml_hp.dart';
import 'panel_jenuh_hp.dart';
import 'panel_net_harian_hp.dart';
import 'panel_teknikal_ringkas_hp.dart';
import 'panel_teknikal_saham_hp.dart';
import 'rute_seluler.dart';
import 'mekar_seluler.dart';

/// Tab Detail.
class LayarDetailSeluler extends ConsumerStatefulWidget {
  /// Membuat tab. [bukaCari] membuka lembar Cari sekali (pintasan ikon app,
  /// `/detail?cari=1`). [bukaAnalisa] menggulir ke bagian minta analisa
  /// (menu busur, `/detail?analisa=1`).
  const LayarDetailSeluler({
    this.bukaCari = false,
    this.bukaAnalisa = false,
    super.key,
  });

  /// Apakah digulir ke bagian minta analisa begitu layar tampil.
  final bool bukaAnalisa;

  /// Apakah lembar Cari dibuka begitu layar tampil.
  final bool bukaCari;

  @override
  ConsumerState<LayarDetailSeluler> createState() => _LayarDetailState();
}

class _LayarDetailState extends ConsumerState<LayarDetailSeluler> {
  final _kunciLebihDalam = GlobalKey();

  // UX3: kunci tiap bagian untuk chip lompat. Bagian Broker memakai kepala
  // "Lebih dalam" yang sudah ada.
  late final Map<BagianLompat, GlobalKey> _kunciBagian = {
    for (final b in BagianLompat.values)
      b: b == BagianLompat.broker ? _kunciLebihDalam : GlobalKey(),
  };
  final _kunciKepala = GlobalKey();
  final _kunciBaris = GlobalKey();
  final _kunciBilah = GlobalKey();
  final _kunciMinta = GlobalKey();

  /// Chip yang menyala, mengikuti bagian yang terlihat.
  final _aktif = ValueNotifier<BagianLompat>(BagianLompat.chart);

  /// Kepala kecil atau baris chip menempel sedang tampil.
  final _bilahTampil = ValueNotifier<bool>(false);

  /// Opasitas kepala kecil (JS1), baris chip menempel, dan posisi awal judul.
  final _opasitas = ValueNotifier<double>(0);
  final _chipLekat = ValueNotifier<bool>(false);
  final _awalY = ValueNotifier<double>(judulAwalY);

  /// Geser kepala saat menarik ke saham lain (KM8).
  final _geserX = ValueNotifier<double>(0);
  final _kunciHalaman = GlobalKey();
  final _kunciTempatJudul = GlobalKey();
  final _kunciKepalaKecil = GlobalKey();

  /// Versi diam (GD6), dibaca saat membangun.
  bool _diam = false;

  /// Jarak pil "Kembali ke atas": di bawah bilah menempel (DK7).
  final _atasPil = ValueNotifier<double>(48);

  late final ScrollController _pengendali;
  List<BagianLompat> _tersedia = const [];
  bool _hitungDijadwalkan = false;
  int _tokenLompat = 0;

  /// Selama lompatan berjalan chip tujuan tetap menyala; posisi tengah jalan
  /// belum menggambarkan bagian yang dituju.
  bool _sedangLompat = false;

  @override
  void initState() {
    super.initState();
    _pengendali = ref.read(pengendaliGulirTabProvider(tabDetail));
    _pengendali.addListener(_jadwalkanHitung);
    if (widget.bukaCari) _bukaCariDariPintasan();
    if (widget.bukaAnalisa) _bukaAnalisaDariPintasan();
  }

  @override
  void dispose() {
    _pengendali.removeListener(_jadwalkanHitung);
    _aktif.dispose();
    _bilahTampil.dispose();
    _opasitas.dispose();
    _chipLekat.dispose();
    _awalY.dispose();
    _geserX.dispose();
    _atasPil.dispose();
    super.dispose();
  }

  /// Pengukuran posisi bagian dilakukan sesudah frame, saat tata letak sudah
  /// final, dan digabung supaya satu frame paling banyak satu pengukuran.
  void _jadwalkanHitung() {
    if (_hitungDijadwalkan) return;
    _hitungDijadwalkan = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _hitungDijadwalkan = false;
      if (mounted) _hitungPosisiGulir();
    });
  }

  double _tinggiBilah() => _kunciBilah.currentContext?.size?.height ?? 120;

  double _tinggiKepalaKecil() =>
      _kunciKepalaKecil.currentContext?.size?.height ?? 68;

  /// Posisi judul besar, kepala kecil, dan baris chip menurut gulir sekarang.
  void _hitungKepala() {
    final gulir = _pengendali.position.pixels;
    final atas = MediaQuery.paddingOf(context).top;
    final tempat = _kunciTempatJudul.currentContext?.findRenderObject();
    final halaman = _kunciHalaman.currentContext?.findRenderObject();
    if (gulir < jarakSusut &&
        tempat is RenderBox &&
        tempat.attached &&
        halaman != null) {
      _awalY.value =
          tempat.localToGlobal(Offset.zero, ancestor: halaman).dy -
          atas +
          gulir;
    }
    _opasitas.value = judulMenyusut(gulir, diam: _diam).opasitasKepala;

    var lekat = false;
    if (_tersedia.isNotEmpty) {
      final chip = _kunciBaris.currentContext?.findRenderObject();
      lekat = chip is RenderBox && chip.attached && chip.hasSize
          ? chip.localToGlobal(Offset.zero).dy <= atas + _tinggiKepalaKecil()
          // Tidak terbangun lagi: sudah digulir jauh melewatinya.
          : gulir > 0;
    }
    _chipLekat.value = lekat;
    _bilahTampil.value = lekat || _opasitas.value > 0;
    _atasPil.value = _bilahTampil.value
        ? (lekat ? _tinggiBilah() : _tinggiKepalaKecil()) + 8
        : 48;
  }

  void _hitungPosisiGulir() {
    if (!_pengendali.hasClients) return;
    _hitungKepala();
    if (_sedangLompat) return;
    final atas = <BagianLompat, double>{};
    for (final b in _tersedia) {
      final ro = _kunciBagian[b]!.currentContext?.findRenderObject();
      if (ro is RenderBox && ro.attached) {
        atas[b] = ro.localToGlobal(Offset.zero).dy;
      }
    }
    final batas = MediaQuery.paddingOf(context).top + _tinggiBilah() + 24;
    final pos = _pengendali.position;
    _aktif.value = bagianAktif(
      atas,
      batas,
      _tersedia,
      diDasar: pos.pixels >= pos.maxScrollExtent - 8,
    );
  }

  /// Offset gulir yang menaruh bagian [tujuan] tepat di bawah bilah menempel,
  /// atau null bila bagian itu belum terbangun.
  double? _offsetTujuan(BagianLompat tujuan) =>
      _offsetKunci(_kunciBagian[tujuan]!);

  double? _offsetKunci(GlobalKey kunci) {
    final ro = kunci.currentContext?.findRenderObject();
    final vp = ro == null ? null : RenderAbstractViewport.maybeOf(ro);
    if (ro == null || vp == null || !_pengendali.hasClients) return null;
    final p = _pengendali.position;
    return (vp.getOffsetToReveal(ro, 0).offset - _tinggiBilah() - 8).clamp(
      p.minScrollExtent,
      p.maxScrollExtent,
    );
  }

  /// Ketuk chip: gulir ke bagiannya, tepat di bawah bilah menempel. Daftar
  /// dibangun malas, jadi bagian yang jauh digulir bertahap sampai terbangun,
  /// lalu posisinya dikoreksi sampai stabil (panjang bagian yang belum
  /// terbangun hanya perkiraan sampai ia benar-benar ditata).
  Future<void> _lompat(BagianLompat tujuan) async {
    final token = ++_tokenLompat;
    final c = _pengendali;
    if (!c.hasClients) return;
    if (tujuan == BagianLompat.broker) {
      ref.read(bagianDetailProvider.notifier).pilih(BagianDetail.broker);
    }
    final asal = _aktif.value;
    // HJ2: bagiannya baru terbangun sesudah dipilih.
    if (tujuan == BagianLompat.jenuh &&
        ref.read(bagianDetailProvider) != BagianDetail.jenuh) {
      ref.read(bagianDetailProvider.notifier).pilih(BagianDetail.jenuh);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || token != _tokenLompat) return;
    }
    _aktif.value = tujuan;
    _sedangLompat = true;
    bool batal() => !mounted || token != _tokenLompat || !c.hasClients;
    try {
      var sasaran = _offsetTujuan(tujuan);
      for (var i = 0; sasaran == null && i < 80; i++) {
        final p = c.position;
        final arah = tujuan.index < asal.index ? -1 : 1;
        final baru = (c.offset + arah * p.viewportDimension * 0.7).clamp(
          p.minScrollExtent,
          p.maxScrollExtent,
        );
        if (baru == c.offset) return;
        c.jumpTo(baru);
        await WidgetsBinding.instance.endOfFrame;
        if (batal()) return;
        sasaran = _offsetTujuan(tujuan);
      }
      if (sasaran == null || !mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        c.jumpTo(sasaran);
      } else {
        await c.animateTo(
          sasaran,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
      // Bagian di atasnya bisa berubah tinggi sesudah lompat (riwayat panjang,
      // fundamental), sehingga tujuannya terdorong keluar: dicari lagi.
      for (var k = 0; k < 20; k++) {
        await WidgetsBinding.instance.endOfFrame;
        if (batal()) return;
        final p = c.position;
        final arah = tujuan.index < asal.index ? -1 : 1;
        final lagi =
            (_offsetTujuan(tujuan) ??
                    c.offset + arah * p.viewportDimension * 0.7)
                .clamp(p.minScrollExtent, p.maxScrollExtent);
        if ((lagi - c.offset).abs() < 1) break;
        c.jumpTo(lagi);
      }
    } finally {
      if (token == _tokenLompat) {
        _sedangLompat = false;
        if (mounted) _jadwalkanHitung();
      }
    }
  }

  @override
  void didUpdateWidget(LayarDetailSeluler lama) {
    super.didUpdateWidget(lama);
    if (widget.bukaCari && !lama.bukaCari) _bukaCariDariPintasan();
    if (widget.bukaAnalisa && !lama.bukaAnalisa) _bukaAnalisaDariPintasan();
  }

  /// Pintasan "Cari saham": buka lembar Cari, lalu bersihkan `?cari=1` dari
  /// alamat supaya memakai pintasan itu lagi (alamat sama) tetap membukanya.
  void _bukaCariDariPintasan() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.go(rutDetailSeluler);
      unawaited(bukaLembarCari(context));
    });
  }

  /// BS3 "Minta analisa": bersihkan `?analisa=1`, lalu gulir ke bagiannya.
  void _bukaAnalisaDariPintasan() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      context.go(rutDetailSeluler);
      final token = ++_tokenLompat;
      // Daftarnya dibangun malas: digulir bertahap sampai panelnya ada.
      for (var i = 0; i < 20; i++) {
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted || token != _tokenLompat || !_pengendali.hasClients) {
          return;
        }
        final p = _pengendali.position;
        final sasaran =
            _offsetKunci(_kunciMinta) ??
            (p.pixels + p.viewportDimension * 0.7).clamp(
              p.minScrollExtent,
              p.maxScrollExtent,
            );
        if ((sasaran - p.pixels).abs() < 1) return;
        _pengendali.jumpTo(sasaran);
      }
    });
  }

  /// Dari kartu ringkas: pilih Teknikal saham lalu gulir ke sana, tepat di
  /// bawah bilah menempel (bukan di baliknya).
  void _lihatTeknikal() {
    ref.read(bagianDetailProvider.notifier).pilih(BagianDetail.teknikal);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      // Daftarnya dibangun malas: digulir bertahap sampai bagiannya ada.
      var sasaran = _offsetKunci(_kunciLebihDalam);
      for (var i = 0; sasaran == null && i < 20; i++) {
        if (!mounted || !_pengendali.hasClients) return;
        final p = _pengendali.position;
        _pengendali.jumpTo(
          (p.pixels + p.viewportDimension * 0.7).clamp(
            p.minScrollExtent,
            p.maxScrollExtent,
          ),
        );
        await WidgetsBinding.instance.endOfFrame;
        sasaran = _offsetKunci(_kunciLebihDalam);
      }
      if (sasaran == null || !mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _pengendali.jumpTo(sasaran);
      } else {
        unawaited(
          _pengendali.animateTo(
            sasaran,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final kode = ref.watch(sahamTerpilihProvider);
    final contoh = ref.watch(appConfigProvider).mode == ModeData.sample;
    final hasil = ref.watch(dataDetailProvider(kode));
    // MC4: chart dan susur memakai riwayat panjang begitu siap.
    final panjang = ref.watch(dataChartHpProvider(kode)).value;
    final segar = ref.watch(kesegaranProvider(kode));
    final sekarang = ref.watch(waktuSekarangProvider);
    final swing = ref.watch(swingDetailProvider(kode));
    final swingGagal = ref.watch(swingTerbaruProvider(kode)).hasError;
    final bagian = ref.watch(bagianDetailProvider);
    final jenuh = ref.watch(ringkasJenuhHpProvider(kode));
    final kesegaranDitutup = ref.watch(kesegaranDitutupProvider).contains(kode);
    void coba() =>
        segarkanSemua(ProviderScope.containerOf(context, listen: false));
    // Saham tidak ber-B: cukup satu kartu "dimatikan" di Broker summary.
    final brokerMati =
        !isIndeks(kode) &&
        ref.watch(infoBrokerProvider(kode)).value?.keadaan ==
            KeadaanBroker.bukanWatchlist;

    final daftarWl = ref.watch(kodeWatchlistSayaProvider).value ?? const [];
    final posisi = isIndeks(kode) ? null : posisiWatchlist(daftarWl, kode);
    void geser({required bool berikut}) {
      final k = tetanggaWatchlist(daftarWl, kode, berikut: berikut);
      if (k != null) ref.read(sahamTerpilihProvider.notifier).pilih(k);
    }

    // Data saham lain tidak pernah ditampilkan di bawah kode yang baru.
    final nilai = hasil.value?.data.kode == kode ? hasil.value : null;
    final nilaiChart = panjang?.data.kode == kode ? panjang : nilai;
    final ringkasan = nilai == null
        ? null
        : ringkasIhsg(
            nilai.data.bar,
            segar.value,
            sekarang,
            refDateTerpercaya: refDateServerTerpercaya(
              ref.watch(lapisanCacheProvider),
              sekarang,
              kode,
            ),
          );

    // Data sudah segar: tutupan lama dilupakan, jadi kartu muncul lagi bila
    // nanti basi (REV10).
    if (kesegaranDitutup && ringkasan?.status == FreshnessStatus.segar) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(kesegaranDitutupProvider.notifier).lupakan(kode);
        }
      });
    }

    final tersedia = bagianTersedia(
      indeks: isIndeks(kode),
      adaAnalisa: swing != null || swingGagal,
      fundamental: ref.watch(fundamentalAktifProvider),
    );
    _tersedia = tersedia;
    // Spanduk offline menggeser tempat judul besar; ukur ulang saat berubah.
    ref.watch(keadaanCacheProvider);
    _jadwalkanHitung();

    final Widget chartIsi = nilai == null && hasil.hasError && !hasil.isLoading
        ? KartuKeadaan(
            jenisGagal(hasil.error!) == JenisGagal.offline
                ? 'Tidak ada koneksi dan belum ada simpanan untuk saham ini.'
                : 'Data harga belum bisa dimuat.',
            onCoba: coba,
          )
        : nilai == null
        ? const KartuTunggu(tinggi: 320)
        : nilai.data.kosong
        ? const KartuKeadaan(
            'Belum ada data harga untuk saham ini.',
            judul: 'Belum ada data',
          )
        : KartuChart(
            hasil: nilaiChart!,
            label: labelChart(nilaiChart.data),
            swing: swing,
            jenuh: jenuh,
            memuatLagi:
                hasil.isLoading &&
                jumlahBarDetail(ref.watch(jumlahBarDetailProvider), kode) !=
                    nilaiChart.diminta &&
                identical(nilaiChart.data, nilai.data),
            gagalMuatLagi: hasil.hasError && !hasil.isLoading,
            onCoba: () => ref.invalidate(dataDetailProvider(kode)),
            onPenuh: () => context.push(rutChartSeluler),
          );

    // KM5: tombol kembali hanya bila Detail dibuka lewat kartu.
    final lewatKartu = ref.watch(mekarProvider.select((s) => s != null));
    void mundur() => ref.read(mekarProvider.notifier).mundur();

    final halaman = HalamanTab(
      pengendali: _pengendali,
      atasPil: _atasPil,
      judul: 'Detail',
      kepalaKhusus: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (lewatKartu) ...[
                TombolBulat(
                  ikon: JenisIkon.kembali,
                  label: 'Kembali',
                  onTekan: mundur,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: _TombolGanti(onTekan: () => bukaLembarCari(context)),
              ),
              const SizedBox(width: 8),
              const TombolRingkasan(),
              const SizedBox(width: 8),
              const TombolPengaturan(),
            ],
          ),
          if (contoh)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: TagSeluler('Data contoh'),
            ),
        ],
      ),
      bagian: [
        KepalaSaham(
          key: _kunciKepala,
          kode: kode,
          kunciTempatJudul: _kunciTempatJudul,
          ringkasan: ringkasan,
          memuat: nilai == null && hasil.isLoading,
          posisi: posisi,
          // Geser antar saham hanya untuk Watchlist saya yang berisi lebih dari
          // satu saham.
          onGeser: posisi != null && posisi.total > 1 ? geser : null,
          geserX: _geserX,
          data: nilaiChart?.data,
          sebelum: tetanggaWatchlist(daftarWl, kode, berikut: false),
          berikut: tetanggaWatchlist(daftarWl, kode, berikut: true),
        ),
        if (jenuh?.kondisi case final k?)
          PilJenuhHp(
            key: const ValueKey('jenuh-pil'),
            kondisi: k,
            teks: jenuh!.teks,
            onTekan: () => _lompat(BagianLompat.jenuh),
          ),
        if (tersedia.isNotEmpty)
          ValueListenableBuilder<BagianLompat>(
            key: _kunciBaris,
            valueListenable: _aktif,
            builder: (_, aktif, _) => BarisChipLompat(
              bagian: tersedia,
              aktif: aktif,
              onPilih: _lompat,
            ),
          ),
        if (ringkasan != null &&
            tampilKartuKesegaran(ringkasan, ditutup: kesegaranDitutup))
          KartuKesegaranDetail(kode: kode, ringkasan: ringkasan),
        KeyedSubtree(key: _kunciBagian[BagianLompat.chart], child: chartIsi),
        if (swing != null || swingGagal)
          KeyedSubtree(
            key: _kunciBagian[BagianLompat.analisa],
            child: swing != null
                ? StripSwing(
                    swing: swing,
                    tutup: ringkasan?.tutup,
                    baru:
                        (swing.analisa.id != null &&
                            ref.watch(permintaanAnalisaRepositoryProvider) !=
                                null &&
                            swing.analisa.id == idAnalisaBaru(ref, kode)) ||
                        (ref.watch(permintaanLaptopRepositoryProvider) !=
                                null &&
                            baruDariLaptop(
                              ref.watch(permintaanLaptopProvider).value ??
                                  const [],
                              kode,
                              swing.analisa.ruleVersion,
                              ref.watch(waktuSekarangProvider),
                            )),
                  )
                : KartuKeadaan('Analisa swing gagal dibaca.', onCoba: coba),
          ),
        // AL1: analisa di server dan di laptop satu panel.
        if (!isIndeks(kode) &&
            (ref.watch(permintaanAnalisaRepositoryProvider) != null ||
                ref.watch(permintaanLaptopRepositoryProvider) != null))
          KeyedSubtree(
            key: _kunciMinta,
            child: PanelMintaAnalisaHp(
              key: ValueKey('minta-$kode'),
              kode: kode,
              swing: swing,
            ),
          ),
        if (!isIndeks(kode)) ...[
          KeyedSubtree(
            key: _kunciBagian[BagianLompat.teknikal],
            child: TeknikalRingkasHp(
              key: ValueKey('ringkas-$kode'),
              kode: kode,
              onLihat: _lihatTeknikal,
            ),
          ),
          // ME2: hanya siang hari.
          PanelIndikatorSiangHp(key: ValueKey('indikator-$kode'), kode: kode),
          if (ref.watch(fundamentalAktifProvider))
            KeyedSubtree(
              key: _kunciBagian[BagianLompat.fundamental],
              child: PanelFundamentalHp(
                key: ValueKey('fundamental-$kode'),
                kode: kode,
              ),
            ),
          _LebihDalam(key: _kunciLebihDalam),
          // Kunci per saham: keadaan panel tidak terbawa ke saham lain.
          if (bagian == BagianDetail.teknikal)
            TeknikalSahamHp(key: ValueKey('teknikal-$kode'), kode: kode)
          else if (bagian == BagianDetail.jenuh)
            // HJ3: hanya dibangun saat dipilih, jadi 1.300 bar tidak selalu
            // diunduh (USULAN).
            KeyedSubtree(
              key: _kunciBagian[BagianLompat.jenuh],
              child: JenuhBawahHp(key: ValueKey('jenuh-$kode'), kode: kode),
            )
          else ...[
            BrokerSummaryHp(key: ValueKey('summary-$kode'), kode: kode),
            if (!brokerMati) ...[
              KategoriBigRitelHp(key: ValueKey('kategori-$kode'), kode: kode),
              if (ref.watch(brokerCollectProvider(kode)) == true)
                BigVsRitelHp(key: ValueKey('big-$kode'), kode: kode),
              // HB1: Broker flow sebelum Net per hari.
              BrokerFlowHp(key: ValueKey('flow-$kode'), kode: kode),
              NetHarianHp(key: ValueKey('net-$kode'), kode: kode),
            ],
          ],
          KeyedSubtree(
            key: _kunciBagian[BagianLompat.berita],
            child: BeritaSahamDetailHp(
              key: ValueKey('berita-$kode'),
              kode: kode,
            ),
          ),
          KeyedSubtree(
            key: _kunciBagian[BagianLompat.ml],
            child: SinyalMlHp(key: ValueKey('ml-$kode'), kode: kode),
          ),
        ],
      ],
    );

    // Kepala kecil dan judul tidak membangun ulang halaman saat digulir.
    // Offstage tetap menata anaknya, jadi tingginya bisa diukur untuk
    // menghitung tujuan lompat.
    _diam = !gerakPenuh(context, ref);
    final atas = MediaQuery.paddingOf(context).top;
    return Stack(
      key: _kunciHalaman,
      children: [
        halaman,
        Positioned(
          top: atas,
          left: 0,
          right: 0,
          child: ListenableBuilder(
            listenable: Listenable.merge([
              _bilahTampil,
              _opasitas,
              _chipLekat,
              _aktif,
            ]),
            builder: (context, _) => Offstage(
              offstage: !_bilahTampil.value,
              child: KeyedSubtree(
                key: _kunciBilah,
                child: BilahDetailMenempel(
                  kode: kode,
                  ringkasan: ringkasan,
                  posisi: posisi,
                  bagian: tersedia,
                  aktif: _aktif.value,
                  onPilih: _lompat,
                  lebarJudul: ukurJudul(context, kode).lebar * judulSkalaAkhir,
                  onCari: () => bukaLembarCari(context),
                  onKembali: lewatKartu ? mundur : null,
                  opasitas: _opasitas.value,
                  tampilChip: _chipLekat.value,
                  kunciKepala: _kunciKepalaKecil,
                  onGeser: posisi != null && posisi.total > 1 ? geser : null,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: atas,
          left: MediaQuery.paddingOf(context).left,
          child: JudulMenyusut(
            kode: kode,
            pengendali: _pengendali,
            awalY: _awalY,
            diam: _diam,
            geser: _geserX,
          ),
        ),
      ],
    );
  }
}

/// "Lebih dalam": pilih satu (K11).
class _LebihDalam extends ConsumerWidget {
  const _LebihDalam({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const JudulBroker('Lebih dalam', kanan: TagSeluler('pilih satu')),
      const SizedBox(height: 12),
      // HU2: pada teks besar tiga segmen tidak muat, jadi chip yang turun
      // baris.
      if (teksBesar(context))
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final b in BagianDetail.values)
              ChipPil(
                label: b.label,
                semantik: b.label,
                terpilih: b == ref.watch(bagianDetailProvider),
                onTekan: () => ref.read(bagianDetailProvider.notifier).pilih(b),
              ),
          ],
        )
      else
        SegmenSeluler<BagianDetail>(
          pilihan: BagianDetail.values,
          nilai: ref.watch(bagianDetailProvider),
          label: (b) => b.label,
          onPilih: ref.read(bagianDetailProvider.notifier).pilih,
        ),
    ],
  );
}

/// Pil "Ganti saham".
class _TombolGanti extends StatelessWidget {
  const _TombolGanti({required this.onTekan});

  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: 'Ganti saham',
    excludeSemantics: true,
    onTap: onTekan,
    child: Material(
      color: WarnaSeluler.permukaan,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTekan,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: BentukSeluler.sentuhMinimum,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const IkonSeluler(
                  JenisIkon.cari,
                  ukuran: 20,
                  warna: WarnaSeluler.teks2,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Ganti saham',
                    style: HurufSeluler.isi(
                      15,
                      berat: FontWeight.w700,
                      warna: WarnaSeluler.teks2,
                    ),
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

/// Nama, kode, harga, perubahan, status, dan tanggal data.
class KepalaSaham extends StatelessWidget {
  /// Membuat kepala. [ringkasan] null = data belum ada.
  const KepalaSaham({
    required this.kode,
    required this.ringkasan,
    this.memuat = false,
    this.posisi,
    this.onGeser,
    this.kunciTempatJudul,
    this.geserX,
    this.data,
    this.sebelum,
    this.berikut,
    super.key,
  });

  /// Tempat judul besar di alur halaman, diukur untuk `JudulMenyusut`.
  final Key? kunciTempatJudul;

  /// Posisi di Watchlist saya (titik "i/N"); null = bukan watchlist.
  final PosisiWatchlist? posisi;

  /// Pindah saham lewat geser di area kepala: true = berikut. Null = tanpa
  /// geser. Geser di atas canvas chart tidak dipasang: chart memakai geser
  /// horizontalnya sendiri (digeser dan dicubit) dan akan bentrok.
  final void Function({required bool berikut})? onGeser;

  /// Simpangan geser yang juga dipakai judul besar.
  final ValueNotifier<double>? geserX;

  /// Bar saham, untuk harga bar yang disusuri (SC2).
  final DataChart? data;

  /// Tetangga di Watchlist saya; null di ujung daftar.
  final String? sebelum, berikut;

  /// Kode saham atau IHSG.
  final String kode;

  /// Angka dan status.
  final RingkasanIhsg? ringkasan;

  /// Masih dimuat.
  final bool memuat;

  @override
  Widget build(BuildContext context) {
    final r = ringkasan;
    final indeks = isIndeks(kode);
    final tanggal = r?.tanggal;
    final p = posisi;
    final g = onGeser;
    final isi = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // JS5: nama emiten belum ada sumbernya, jadi tidak ditulis. Barisnya
        // tetap ada supaya judul tidak terlalu dekat tepi atas.
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 28),
          child: Row(
            children: [
              Expanded(
                child: indeks
                    ? Text(
                        'Indeks Harga Saham Gabungan',
                        style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
                      )
                    : const SizedBox.shrink(),
              ),
              if (p != null) ...[
                const SizedBox(width: 8),
                TitikPosisi(p, onGeser: g),
              ],
            ],
          ),
        ),
        // Kodenya digambar `JudulMenyusut` di atas halaman.
        SizedBox(
          key: kunciTempatJudul,
          height: ukurJudul(context, kode).tinggi,
        ),
        const SizedBox(height: 8),
        _HargaKepala(kode: kode, ringkasan: r, data: data),
        KeteranganSiang(kode: kode),
        const SizedBox(height: 8),
        if (memuat)
          Text(
            'Memuat…',
            style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2),
          )
        else
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusKepala(
                kode: kode,
                penutupan: r?.status ?? FreshnessStatus.kosong,
              ),
              _TanggalKepala(tanggal: tanggal, data: data),
            ],
          ),
      ],
    );
    final x = geserX;
    if (g == null || x == null) return isi;
    return _GeserSaham(
      geserX: x,
      sebelum: sebelum,
      berikut: berikut,
      onGeser: g,
      child: isi,
    );
  }
}

/// SC2 dan SC3. Harga besar dan perubahannya. Hanya bagian ini yang dibangun
/// ulang tiap bar susur. Saat dilepas, harga berjalan kembali ke bar terakhir.
class _HargaKepala extends ConsumerStatefulWidget {
  const _HargaKepala({
    required this.kode,
    required this.ringkasan,
    required this.data,
  });

  final String kode;
  final RingkasanIhsg? ringkasan;
  final DataChart? data;

  @override
  ConsumerState<_HargaKepala> createState() => _HargaKepalaState();
}

class _HargaKepalaState extends ConsumerState<_HargaKepala>
    with SingleTickerProviderStateMixin {
  late final SingleMotionController _angka;

  @override
  void initState() {
    super.initState();
    _angka = SingleMotionController(
      motion: PegasSeluler.angka,
      vsync: this,
      initialValue: 0,
    )..addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _angka.dispose();
    super.dispose();
  }

  /// Indeks bar susur yang ada di data, atau null.
  int? _sah(int? i) {
    final d = widget.data;
    return d != null && i != null && i >= 0 && i < d.jumlah ? i : null;
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.ringkasan;
    final indeks = isIndeks(widget.kode);
    ref.listen(susurDetailProvider, (lama, baru) {
      final dari = _sah(lama), tujuan = r?.tutup;
      if (baru != null) {
        _angka.stop();
      } else if (dari != null && tujuan != null && gerakPenuh(context, ref)) {
        _angka.value = widget.data!.bar[dari].close!;
        _angka.animateTo(tujuan);
      }
    });
    final i = _sah(ref.watch(susurDetailProvider));
    final d = widget.data;
    // ME1: siang hari memakai harga siang; susur tetap menampilkan bar.
    final siang = ref.watch(hargaKepalaProvider(widget.kode));

    double? tutup = r?.tutup, selisih = r?.selisih, persen = r?.persen;
    if (i != null) {
      tutup = d!.bar[i].close;
      selisih = i == 0 ? null : tutup! - d.bar[i - 1].close!;
      persen = d.perubahanPersen(i); // bar pertama: "-"
    } else if (siang != null) {
      final dasar = r?.tutup;
      tutup = siang.harga;
      persen = siang.ubah;
      selisih = tutup == null || dasar == null ? null : tutup - dasar;
    } else if (_angka.isAnimating) {
      // SC3: angka yang berjalan tetap kelipatan tick saham itu.
      tutup = indeks
          ? _angka.value
          : bulatkanKeTick(_angka.value)?.toDouble() ?? tutup;
    }

    return Wrap(
      spacing: 14,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          formatHargaKode(widget.kode, tutup),
          key: const Key('harga-detail'),
          style: HurufSeluler.judul(40),
        ),
        if (r != null)
          TeksPerubahan(
            persen: persen,
            selisih: selisih,
            digitSelisih: indeks ? 2 : 0,
            ukuran: 17,
          ),
      ],
    );
  }
}

/// SC2. "Tutup (tanggal)" mengikuti bar yang disusuri.
class _TanggalKepala extends ConsumerWidget {
  const _TanggalKepala({required this.tanggal, required this.data});

  final DateTime? tanggal;
  final DataChart? data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final i = ref.watch(susurDetailProvider);
    final d = data;
    final t = d != null && i != null && i >= 0 && i < d.jumlah
        ? d.bar[i].tradeDate
        : tanggal;
    return Text(
      t == null
          ? 'Tanggal data $teksKosong'
          : 'Tutup ${tanggalBursaPanjang(t)}',
      style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2),
    );
  }
}

/// KM8. Kepala saham mengikuti jari; di ujung daftar tertahan karet.
class _GeserSaham extends ConsumerStatefulWidget {
  const _GeserSaham({
    required this.geserX,
    required this.sebelum,
    required this.berikut,
    required this.onGeser,
    required this.child,
  });

  final ValueNotifier<double> geserX;
  final String? sebelum;
  final String? berikut;
  final void Function({required bool berikut}) onGeser;
  final Widget child;

  @override
  ConsumerState<_GeserSaham> createState() => _GeserSahamState();
}

class _GeserSahamState extends ConsumerState<_GeserSaham>
    with SingleTickerProviderStateMixin {
  late final SingleMotionController _balik;

  /// Simpangan jari, sebelum karet.
  double _jari = 0;

  /// Sentuhan dibatalkan sistem: bukan dilepas.
  bool _batal = false;

  /// Kode tujuan bila dilepas sekarang.
  String? _tujuan;

  @override
  void initState() {
    super.initState();
    _balik = SingleMotionController(
      motion: PegasSeluler.kembali,
      vsync: this,
      initialValue: 0,
    )..addListener(() => widget.geserX.value = _balik.value);
  }

  @override
  void dispose() {
    _balik.dispose();
    super.dispose();
  }

  String? _tetangga(double dx) => dx < 0 ? widget.berikut : widget.sebelum;

  void _ikuti(double dx) {
    _jari += dx;
    final ada = _tetangga(_jari) != null;
    if (gerakPenuh(context, ref)) {
      // Ujung daftar: karet (USULAN m = 48).
      widget.geserX.value = ada ? _jari : karet(_jari, 48);
    }
    final tujuan = ada && _jari.abs() > ambangGeserSaham
        ? _tetangga(_jari)
        : null;
    if (tujuan != _tujuan) setState(() => _tujuan = tujuan);
  }

  void _lepas(double? kecepatan) {
    final arah = _batal ? null : arahGeser(_jari, kecepatan);
    _jari = 0;
    if (_tujuan != null) setState(() => _tujuan = null);
    if (arah != null && (arah ? widget.berikut : widget.sebelum) != null) {
      widget.geserX.value = 0;
      widget.onGeser(berikut: arah);
      return;
    }
    if (widget.geserX.value != 0) {
      _balik.value = widget.geserX.value;
      _balik.animateTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tujuan = _tujuan;
    // Translucent: ketukan dan gulir vertikal tetap lewat ke bawahnya.
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _batal = false,
      onPointerCancel: (_) => _batal = true,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        dragStartBehavior: DragStartBehavior.down,
        onHorizontalDragStart: (_) {
          _balik.stop();
          _jari = 0;
        },
        onHorizontalDragUpdate: (d) => _ikuti(d.delta.dx),
        onHorizontalDragEnd: (d) => _lepas(d.primaryVelocity),
        onHorizontalDragCancel: () => _lepas(0),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ValueListenableBuilder(
              valueListenable: widget.geserX,
              builder: (context, x, child) =>
                  Transform.translate(offset: Offset(x, 0), child: child),
              child: SizedBox(width: double.infinity, child: widget.child),
            ),
            if (tujuan != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Center(
                  child: TagSeluler(
                    'Lepas untuk pindah ke $tujuan',
                    latar: WarnaSeluler.lavender,
                    warna: WarnaSeluler.dasar,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Kartu analisa swing yang netral (TT5); ketuk membuka Rincian.
class StripSwing extends ConsumerWidget {
  /// Membuat strip.
  const StripSwing({
    required this.swing,
    required this.tutup,
    this.baru = false,
    super.key,
  });

  /// Hasil permintaan analisa yang baru selesai.
  final bool baru;

  /// Analisa dan statusnya.
  final SwingDetail swing;

  /// Harga tutup untuk jarak ke level.
  final double? tutup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = swing.analisa;
    final pantau = pantauDetail(swing, tutup);
    final judul = switch (swing.status) {
      StatusSwingMemuat() =>
        '${judulStripSwing(a.arah, null).split(',').first}'
            ', memuat status',
      StatusSwingGalat() =>
        '${judulStripSwing(a.arah, null).split(',').first}'
            ', status gagal dibaca',
      _ => judulStripSwing(a.arah, pantau.status),
    };
    final keterangan = switch (swing.status) {
      StatusSwingAda() => keteranganStripSwing(pantau),
      _ => teksKosong,
    };
    final ikon = ikonArah(a.arah);
    final perlu = pantau.perluKeputusan;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: WarnaSeluler.permukaan,
          borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => bukaRincian(context, ref, a.ticker),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 18, 18),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Analisa swing, ${a.tanggal.day} '
                              '${namaBulanSingkat(a.tanggal.month)}',
                              style: HurufSeluler.isi(
                                15,
                                berat: FontWeight.w700,
                              ),
                            ),
                            if (baru)
                              const TagSeluler(
                                'Baru',
                                latar: WarnaSeluler.lavender,
                                warna: WarnaSeluler.dasar,
                              ),
                            // TT4: kunyit hanya bila perlu keputusan.
                            if (perlu)
                              const TagSeluler(
                                'Perlu keputusan',
                                latar: WarnaSeluler.kunyit,
                                warna: WarnaSeluler.dasar,
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            if (ikon != null) ...[
                              IkonSeluler(
                                ikon,
                                ukuran: 24,
                                tebal: 2.6,
                                warna: WarnaSeluler.teks,
                              ),
                              const SizedBox(width: 8),
                            ],
                            Expanded(
                              child: Text(judul, style: HurufSeluler.judul(24)),
                            ),
                          ],
                        ),
                        // Kalimat yang hanya mengulang tagnya tidak ditulis.
                        if (!(perlu && keterangan == 'Perlu keputusan')) ...[
                          const SizedBox(height: 4),
                          Text(
                            keterangan,
                            style: HurufSeluler.isi(15, berat: FontWeight.w600),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  const ExcludeSemantics(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: WarnaSeluler.permukaan2,
                        shape: BoxShape.circle,
                      ),
                      child: SizedBox.square(
                        dimension: 48,
                        child: Center(
                          child: IkonSeluler(
                            JenisIkon.buka,
                            ukuran: 22,
                            warna: WarnaSeluler.lavender,
                          ),
                        ),
                      ),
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
