/// Panel "Broker flow · net kumulatif" (D3, tab Broker di Detail). USULAN
/// sesuai `docs/fase2/implementasi-tab-broker-2026-11-25.md`.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/broker/flow/pilihan_flow.dart';
import '../../../core/broker/flow/seri_flow.dart';
import '../../../core/broker/flow/status_flow.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/status/freshness_status.dart';
import '../../../data/models/price_bar.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_change_text.dart';
import '../../../ui/komponen/zy_empty_state.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/komponen/zy_panel.dart';
import '../../../ui/komponen/zy_status_tag.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/komponen/zy_toggle_group.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../../../bersama/saham_terpilih.dart';
import '../../utama/data_utama.dart';
import '../../utama/ringkasan_harga.dart';
import '../broker/data_broker.dart';
import 'chart_broker_flow.dart';
import 'data_broker_flow.dart';
import 'popup_pilih_broker.dart';

/// Judul panel.
const String judulBrokerFlow = 'Broker flow · net kumulatif';

/// Peringatan keterbatasan klasifikasi (dokumen implementasi-tab-broker 4.3).
const String catatanKelompokFlow =
    'Big dan Ritel hanya dari broker terklasifikasi, jadi bukan net seluruh '
    'pasar.';

/// Keterangan bila ada hari yang barisnya kurang.
const String catatanBarisTertangkap = 'Hari tak penuh: baris tertangkap saja';

/// Panel Broker flow untuk saham terpilih. Pilihan garis kembali ke bawaan
/// saat rentang atau saham diganti.
class PanelBrokerFlow extends ConsumerStatefulWidget {
  /// Membuat panel.
  const PanelBrokerFlow({super.key});

  @override
  ConsumerState<PanelBrokerFlow> createState() => _PanelBrokerFlowState();
}

class _PanelBrokerFlowState extends ConsumerState<PanelBrokerFlow> {
  static const double _tinggiKontrol = 30;
  static const double _tinggiChip = 44;
  static const double _jarakChart = 6;

  int _hari = hariFlowTermuat;
  bool _harga = true;

  /// Pilihan buatan pengguna; null = bawaan.
  PilihanFlow? _pilihan;
  bool _popup = false;
  String? _pesan;

  void _keBawaan() {
    _pilihan = null;
    _pesan = null;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sahamTerpilihProvider, (_, _) {
      setState(() {
        _keBawaan();
        _popup = false;
      });
    });
    final kode = ref.watch(sahamTerpilihProvider);

    if (!ref.watch(brokerFlowAktifProvider)) {
      return _tanpaData(
        kode,
        const ZyStatusTag(FreshnessStatus.dimatikan),
        'Broker flow dimatikan',
        'Pengambilan data broker dimatikan, jadi tidak ada net kumulatif per '
            'broker untuk $kode. Ditulis -, bukan 0.',
      );
    }
    if (ref.watch(brokerCollectProvider(kode)) == false) {
      return _tanpaData(
        kode,
        const ZyStatusTag(FreshnessStatus.dimatikan, label: 'BUKAN WATCHLIST'),
        'Bukan watchlist broker',
        'Saham ini bukan watchlist broker, jadi tidak ada net kumulatif per '
            'broker. Ikutkan lewat tombol B di watchlist.',
      );
    }

    final data = ref.watch(seriFlowProvider(kode));
    return data.when(
      loading: () => const ZyPanel(
        judul: judulBrokerFlow,
        child: Text('Memuat…', style: ZyText.catatan),
      ),
      error: (_, _) => const ZyPanel(
        judul: judulBrokerFlow,
        child: ZyEmptyState(
          judul: 'Broker flow gagal dibaca',
          penjelasan: 'Panel lain tidak terpengaruh.',
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
      ),
      data: (isi) => _isi(kode, isi),
    );
  }

  Widget _isi(String kode, List<HariFlow>? isi) {
    final bar = ref.watch(barUtamaProvider(kode)).value ?? const <PriceBar>[];
    final grup = ref.watch(kelompokBrokerProvider).value ?? const {};
    final seri = isi == null
        ? null
        : susunSeriFlow(
            tanggalHarga: bar.map((b) => b.tradeDate),
            data: isi,
            grup: grup,
            jumlah: _hari,
          );
    final status = seri == null ? FreshnessStatus.kosong : statusFlow(seri);
    if (seri == null || status == FreshnessStatus.kosong) {
      return _tanpaData(
        kode,
        const ZyStatusTag(FreshnessStatus.kosong),
        'Belum ada data broker',
        'Belum ada data broker untuk $kode. Net kumulatif tidak digambar dan '
            'tidak ada angka pengisi; ditulis -, bukan 0.',
      );
    }

    final pilihan = _pilihan ?? PilihanFlow.bawaan(seri);
    return ZyPanel(
      judul: judulBrokerFlow,
      judulKustom: _Judul(
        kode: kode,
        keterangan: keteranganFlow(seri),
        harga: RingkasanHarga.dariBar(kode, bar),
      ),
      aksi: ZyStatusTag(status),
      padding: const EdgeInsets.fromLTRB(11, 4, 11, 8),
      child: SizedBox(
        height:
            _tinggiKontrol + _tinggiChip + _jarakChart + ChartBrokerFlow.tinggi,
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: _tinggiKontrol,
                  child: _kontrol(seri.hariTidakPenuh > 0),
                ),
                SizedBox(height: _tinggiChip, child: _barisChip(pilihan)),
                const SizedBox(height: _jarakChart),
                SizedBox(
                  height: ChartBrokerFlow.tinggi,
                  child: pilihan.garis.isEmpty
                      ? const Center(
                          child: Text(
                            'Pilih broker lewat +',
                            style: ZyText.catatan,
                          ),
                        )
                      : ChartBrokerFlow(
                          scene: SceneFlow.susun(
                            // Garis memenuhi lebar chart: mulai dari hari
                            // pertama yang ada datanya.
                            seri: seri.mulaiBerdata(),
                            pilihan: pilihan,
                            bar: bar,
                            tampilHarga: _harga,
                          ),
                        ),
                ),
              ],
            ),
            // Dokumen: tinggi 346. Area di bawah baris chip hanya 292, jadi
            // popup setinggi area chart dan daftarnya digulir (USULAN).
            if (_popup)
              Positioned(
                right: 0,
                bottom: 0,
                width: PopupPilihBroker.lebar,
                height: ChartBrokerFlow.tinggi,
                child: PopupPilihBroker(
                  seri: seri,
                  pilihan: pilihan,
                  pesan: _pesan,
                  onTutup: () => setState(() {
                    _popup = false;
                    _pesan = null;
                  }),
                  onAlih: (kunci) => setState(() {
                    final h = pilihan.alih(kunci);
                    _pilihan = h.pilihan;
                    _pesan = h.ditolak ? pesanGarisPenuh : null;
                  }),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _kontrol(bool adaTidakPenuh) {
    return Row(
      children: [
        const Text('Rentang', style: ZyText.catatan),
        const SizedBox(width: 6),
        ZyToggleGroup<int>(
          value: _hari,
          onChanged: (v) => setState(() {
            _hari = v;
            _keBawaan();
          }),
          items: const [ZyToggleItem(7, '7H'), ZyToggleItem(15, '15H')],
        ),
        const SizedBox(width: 14),
        const Text('Satuan', style: ZyText.catatan),
        const SizedBox(width: 6),
        const Text('Lot', style: ZyText.isiTabelAngka),
        const SizedBox(width: 8),
        Expanded(
          child: adaTidakPenuh
              ? const Text(
                  catatanBarisTertangkap,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: ZyText.catatan,
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(width: 8),
        ZyButton(label: 'Atur ulang', onPressed: () => setState(_keBawaan)),
        const SizedBox(width: 6),
        ZyButton(
          label: 'Harga',
          selected: _harga,
          onPressed: () => setState(() => _harga = !_harga),
        ),
      ],
    );
  }

  Widget _barisChip(PilihanFlow pilihan) {
    return Row(
      children: [
        for (final g in pilihan.garis) ...[
          Flexible(
            child: _Chip(
              garis: g,
              onHapus: () => setState(() {
                _pilihan = pilihan.hapus(g.kunci);
                _pesan = null;
              }),
            ),
          ),
          const SizedBox(width: 3),
        ],
        ZyFocusable(
          key: const ValueKey('tambah-broker-flow'),
          semanticLabel: 'Tambah atau ganti broker',
          selected: _popup,
          onTap: () => setState(() {
            _popup = !_popup;
            _pesan = null;
          }),
          builder: (context, hover, _) => Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: hover || _popup ? ZyColors.rowSel : ZyColors.bg0,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: _popup ? ZyColors.accent : ZyColors.lineControl,
              ),
            ),
            child: const Text('+', style: ZyText.isiTabelAngka),
          ),
        ),
      ],
    );
  }

  Widget _tanpaData(String kode, Widget tag, String judul, String penjelasan) {
    return ZyPanel(
      judul: judulBrokerFlow,
      aksi: tag,
      child: ZyEmptyState(judul: judul, penjelasan: penjelasan),
    );
  }
}

/// Judul header: judul panel, kode, cakupan, dan harga terakhir.
class _Judul extends StatelessWidget {
  const _Judul({
    required this.kode,
    required this.keterangan,
    required this.harga,
  });

  final String kode;
  final String keterangan;
  final RingkasanHarga? harga;

  @override
  Widget build(BuildContext context) {
    final ubah = harga?.perubahanTampil;
    return Row(
      children: [
        Text(
          judulBrokerFlow.toUpperCase(),
          maxLines: 1,
          softWrap: false,
          style: ZyText.panelJudul,
        ),
        const SizedBox(width: 8),
        Text(kode, style: ZyText.isiTabelAngka),
        const SizedBox(width: 8),
        Expanded(
          child: Tooltip(
            message: catatanKelompokFlow,
            child: Text(
              keterangan,
              key: const ValueKey('cakupan-flow'),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.clip,
              style: ZyText.catatan,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(formatHarga(harga?.tutup), style: ZyText.isiTabelAngka),
        const SizedBox(width: 4),
        ZyChangeText(
          arah: ZyArah.dari(ubah),
          besaran: ubah == null ? null : '${formatDesimal(ubah.abs(), 2)}%',
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.garis, required this.onHapus});

  final GarisFlow garis;
  final VoidCallback onHapus;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('chip-${garis.kunci}'),
      height: 26,
      padding: const EdgeInsets.only(left: 5),
      decoration: BoxDecoration(
        color: ZyColors.bg0,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: ZyColors.lineControl),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: warnaGaris(garis),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              garis.nama,
              maxLines: 1,
              softWrap: false,
              style: ZyText.isiTabelAngka.copyWith(fontSize: 11),
            ),
          ),
          ZyFocusable(
            semanticLabel: 'Hapus ${garis.nama} dari grafik',
            onTap: onHapus,
            builder: (context, hover, _) => Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              color: hover ? ZyColors.rowSel : null,
              child: Text(
                '×',
                style: ZyText.isiTabelAngka.copyWith(color: ZyColors.dim),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
