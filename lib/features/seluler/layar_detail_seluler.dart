/// Tab Detail (artboard 3): kepala saham, chart candle, strip analisa swing,
/// teknikal ringkas, "Lebih dalam" (Broker atau Teknikal saham, artboard 13),
/// dan sinyal ML. IHSG tidak punya
/// teknikal per saham, broker, dan prediksi (sama dengan desktop).
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../bersama/saham_terpilih.dart';
import '../../core/broker/keadaan_broker.dart';
import '../../core/config/app_config.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/seluler/detail_saham.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../core/status/freshness_status.dart';
import '../../data/repositories/providers.dart';
import '../../data/seluler/lapisan_cache.dart';
import '../../data/seluler/providers_seluler.dart' show lapisanCacheProvider;
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/broker/data_broker.dart';
import '../swing/data_swing.dart';
import '../utama/data_utama.dart';
import 'aksi_kepala.dart';
import 'data_detail.dart';
import 'data_ihsg_seluler.dart';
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
import 'panel_berita_saham_hp.dart';
import 'panel_big_ritel_hp.dart';
import 'panel_broker_summary_hp.dart';
import 'panel_flow_hp.dart';
import 'panel_ml_hp.dart';
import 'panel_net_harian_hp.dart';
import 'panel_teknikal_ringkas_hp.dart';
import 'panel_teknikal_saham_hp.dart';
import 'rute_seluler.dart';

/// Tab Detail.
class LayarDetailSeluler extends ConsumerStatefulWidget {
  /// Membuat tab. [bukaCari] membuka lembar Cari sekali (pintasan ikon app,
  /// `/detail?cari=1`).
  const LayarDetailSeluler({this.bukaCari = false, super.key});

  /// Apakah lembar Cari dibuka begitu layar tampil.
  final bool bukaCari;

  @override
  ConsumerState<LayarDetailSeluler> createState() => _LayarDetailState();
}

class _LayarDetailState extends ConsumerState<LayarDetailSeluler> {
  final _kunciLebihDalam = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.bukaCari) _bukaCariDariPintasan();
  }

  @override
  void didUpdateWidget(LayarDetailSeluler lama) {
    super.didUpdateWidget(lama);
    if (widget.bukaCari && !lama.bukaCari) _bukaCariDariPintasan();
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

  /// Dari kartu ringkas: pilih Teknikal saham lalu gulir ke sana.
  void _lihatTeknikal() {
    ref.read(bagianDetailProvider.notifier).pilih(BagianDetail.teknikal);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tujuan = _kunciLebihDalam.currentContext;
      if (!mounted || tujuan == null) return;
      Scrollable.ensureVisible(
        tujuan,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 250),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final kode = ref.watch(sahamTerpilihProvider);
    final contoh = ref.watch(appConfigProvider).mode == ModeData.sample;
    final hasil = ref.watch(dataDetailProvider(kode));
    final segar = ref.watch(kesegaranProvider(kode));
    final sekarang = ref.watch(waktuSekarangProvider);
    final swing = ref.watch(swingDetailProvider(kode));
    final swingGagal = ref.watch(swingTerbaruProvider(kode)).hasError;
    final bagian = ref.watch(bagianDetailProvider);
    final kesegaranDitutup = ref.watch(kesegaranDitutupProvider).contains(kode);
    void coba() =>
        segarkanSemua(ProviderScope.containerOf(context, listen: false));
    // Saham tidak ber-B: cukup satu kartu "dimatikan" di Broker summary.
    final brokerMati =
        !isIndeks(kode) &&
        ref.watch(infoBrokerProvider(kode)).value?.keadaan ==
            KeadaanBroker.bukanWatchlist;

    // Data saham lain tidak pernah ditampilkan di bawah kode yang baru.
    final nilai = hasil.value?.data.kode == kode ? hasil.value : null;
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

    return HalamanTab(
      pengendali: ref.watch(pengendaliGulirTabProvider(tabDetail)),
      judul: 'Detail',
      kepalaKhusus: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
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
          kode: kode,
          ringkasan: ringkasan,
          memuat: nilai == null && hasil.isLoading,
        ),
        if (ringkasan != null &&
            tampilKartuKesegaran(ringkasan, ditutup: kesegaranDitutup))
          KartuKesegaranDetail(kode: kode, ringkasan: ringkasan),
        if (nilai == null && hasil.hasError && !hasil.isLoading)
          KartuKeadaan(
            jenisGagal(hasil.error!) == JenisGagal.offline
                ? 'Tidak ada koneksi dan belum ada simpanan untuk saham ini.'
                : 'Data harga belum bisa dimuat.',
            onCoba: coba,
          )
        else if (nilai == null)
          const KartuTunggu(tinggi: 320)
        else if (nilai.data.kosong)
          const KartuKeadaan(
            'Belum ada data harga untuk saham ini.',
            judul: 'Belum ada data',
          )
        else
          KartuChart(
            hasil: nilai,
            label: labelChart(nilai.data),
            swing: swing,
            memuatLagi:
                hasil.isLoading &&
                jumlahBarDetail(ref.watch(jumlahBarDetailProvider), kode) !=
                    nilai.diminta,
            gagalMuatLagi: hasil.hasError && !hasil.isLoading,
            onCoba: () => ref.invalidate(dataDetailProvider(kode)),
            onPenuh: () => context.push(rutChartSeluler),
          ),
        if (swing != null)
          StripSwing(swing: swing, tutup: ringkasan?.tutup)
        else if (swingGagal)
          KartuKeadaan('Analisa swing gagal dibaca.', onCoba: coba),
        if (!isIndeks(kode)) ...[
          TeknikalRingkasHp(
            key: ValueKey('ringkas-$kode'),
            kode: kode,
            onLihat: _lihatTeknikal,
          ),
          _LebihDalam(key: _kunciLebihDalam),
          // Kunci per saham: keadaan panel tidak terbawa ke saham lain.
          if (bagian == BagianDetail.teknikal)
            TeknikalSahamHp(key: ValueKey('teknikal-$kode'), kode: kode)
          else ...[
            BrokerSummaryHp(key: ValueKey('summary-$kode'), kode: kode),
            if (!brokerMati) ...[
              KategoriBigRitelHp(key: ValueKey('kategori-$kode'), kode: kode),
              if (ref.watch(brokerCollectProvider(kode)) == true)
                BigVsRitelHp(key: ValueKey('big-$kode'), kode: kode),
              NetHarianHp(key: ValueKey('net-$kode'), kode: kode),
              BrokerFlowHp(key: ValueKey('flow-$kode'), kode: kode),
            ],
          ],
          BeritaSahamDetailHp(key: ValueKey('berita-$kode'), kode: kode),
          SinyalMlHp(key: ValueKey('ml-$kode'), kode: kode),
        ],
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
    super.key,
  });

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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          // Nama emiten belum ada sumbernya di data (PERLU DICEK).
          indeks ? 'Indeks Harga Saham Gabungan' : 'Nama emiten $teksKosong',
          style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Semantics(
            header: true,
            child: Text(labelKode(kode), style: HurufSeluler.judul(72)),
          ),
        ),
        Wrap(
          spacing: 14,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              formatHargaKode(kode, r?.tutup),
              style: HurufSeluler.judul(40),
            ),
            if (r != null)
              TeksPerubahan(
                persen: r.persen,
                selisih: r.selisih,
                digitSelisih: indeks ? 2 : 0,
                ukuran: 17,
              ),
          ],
        ),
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
              TagStatus(r?.status ?? FreshnessStatus.kosong),
              Text(
                tanggal == null
                    ? 'Tanggal data $teksKosong'
                    : 'Tutup ${tanggalBursaPanjang(tanggal)}',
                style: HurufSeluler.isi(13, warna: WarnaSeluler.teks2),
              ),
            ],
          ),
      ],
    );
  }
}

/// Strip analisa swing (kunyit); ketuk membuka Rincian.
class StripSwing extends ConsumerWidget {
  /// Membuat strip.
  const StripSwing({required this.swing, required this.tutup, super.key});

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
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: WarnaSeluler.kunyit,
          borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => bukaRincian(context, ref, a.ticker),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Analisa swing, ${a.tanggal.day} '
                      '${namaBulanSingkat(a.tanggal.month)}',
                      style: HurufSeluler.isi(
                        15,
                        berat: FontWeight.w700,
                        warna: WarnaSeluler.dasar,
                      ),
                    ),
                    Row(
                      children: [
                        if (ikon != null) ...[
                          IkonSeluler(
                            ikon,
                            ukuran: 24,
                            tebal: 2.8,
                            warna: WarnaSeluler.dasar,
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: Text(
                            judul,
                            style: HurufSeluler.judul(
                              24,
                              warna: WarnaSeluler.dasar,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      keterangan,
                      style: HurufSeluler.isi(
                        15,
                        berat: FontWeight.w600,
                        warna: WarnaSeluler.dasar,
                      ),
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
}
