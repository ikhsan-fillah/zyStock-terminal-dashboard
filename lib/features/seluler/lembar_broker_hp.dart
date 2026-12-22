/// Lembar "Tambah broker" (artboard 20). Isi dan urutannya dari `daftarPopup`
/// desktop: Big dan Ritel, lalu net beli terbesar, lalu net jual terbesar.
/// Pilihan baru berlaku setelah "Terapkan".
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/flow/daftar_popup.dart';
import '../../core/broker/flow/pilihan_flow.dart';
import '../../core/broker/flow/seri_flow.dart';
import '../../core/format/format_angka.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_flow_hp.dart';

/// Keterangan filter Asing (PUTUSAN 25 Nov 2026, sama dengan desktop).
const String catatanAsingFlow =
    'Filter Asing belum bisa dipakai: daftar broker asing belum ditetapkan.';

/// Membuka lembar; mengembalikan pilihan baru, atau null bila ditutup.
Future<PilihanFlow?> bukaLembarBroker(
  BuildContext context, {
  required SeriBrokerFlow seri,
  required PilihanFlow pilihan,
}) => showModalBottomSheet<PilihanFlow>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: WarnaSeluler.permukaan,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(BentukSeluler.radiusHero),
    ),
  ),
  builder: (_) => FractionallySizedBox(
    heightFactor: 0.92,
    child: LembarBroker(seri: seri, awal: pilihan),
  ),
);

/// Isi lembar.
class LembarBroker extends ConsumerStatefulWidget {
  /// Membuat lembar.
  const LembarBroker({required this.seri, required this.awal, super.key});

  /// Seri rentang yang sedang tampil.
  final SeriBrokerFlow seri;

  /// Pilihan saat lembar dibuka.
  final PilihanFlow awal;

  @override
  ConsumerState<LembarBroker> createState() => _LembarState();
}

class _LembarState extends ConsumerState<LembarBroker> {
  late PilihanFlow _pilihan = widget.awal;
  FilterFlow _filter = FilterFlow.semua;
  String _cari = '';
  String? _pesan;

  void _alih(String kunci) => setState(() {
    final h = _pilihan.alih(kunci);
    _pilihan = h.pilihan;
    _pesan = h.ditolak ? pesanGarisPenuh : null;
  });

  @override
  Widget build(BuildContext context) {
    final nama = ref.watch(namaBrokerProvider).value ?? const {};
    final daftar = daftarPopup(
      widget.seri,
      cari: _cari,
      filter: _filter,
      nama: nama,
    );
    final baris = [
      ...daftar.kelompok,
      ...daftar.akumulasi,
      ...daftar.distribusi,
    ];
    final broker = _pilihan.garis.where((g) => g.kode != null).length;
    final media = MediaQuery.of(context);
    // Papan ketik terbuka: hanya kolom cari, filter, dan hasil yang tampil.
    final mengetik = media.viewInsets.bottom > 0;
    // Teks besar: empat filter tidak muat sebaris.
    final besar = media.textScaler.scale(15) > 22;
    Widget segmen(List<FilterFlow> pilihan) => SegmenSeluler<FilterFlow>(
      pilihan: pilihan,
      nilai: _filter,
      latar: WarnaSeluler.permukaan2,
      label: (f) => f.label,
      semantik: (f) => 'Saring ${f.label}',
      tersedia: (f) => f.tersedia,
      onPilih: (f) => setState(() => _filter = f),
    );
    final redup = HurufSeluler.isi(13, warna: WarnaSeluler.teks3);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        BentukSeluler.tepi,
        12,
        BentukSeluler.tepi,
        BentukSeluler.tepi + media.viewInsets.bottom + media.padding.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Kepala ikut digulir bersama daftar supaya muat pada teks besar.
          Expanded(
            child: CustomScrollView(
              slivers: [
                SliverList.list(
                  children: [
                    if (mengetik)
                      const SizedBox.shrink()
                    else
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    'Tambah broker',
                                    style: HurufSeluler.judul(
                                      24,
                                      berat: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${_pilihan.garis.length} dari $maksGaris '
                                  'garis terpakai',
                                  style: redup,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Tutup',
                            onPressed: () => Navigator.of(context).pop(),
                            style: IconButton.styleFrom(
                              backgroundColor: WarnaSeluler.permukaan2,
                              minimumSize: const Size.square(48),
                            ),
                            icon: const IkonSeluler(JenisIkon.silang),
                          ),
                        ],
                      ),
                    const SizedBox(height: 14),
                    TextField(
                      onChanged: (v) => setState(() => _cari = v),
                      textInputAction: TextInputAction.search,
                      style: HurufSeluler.isi(15),
                      decoration: InputDecoration(
                        hintText: 'Cari kode atau nama',
                        hintStyle: HurufSeluler.isi(
                          15,
                          warna: WarnaSeluler.teks3,
                        ),
                        prefixIcon: const Padding(
                          padding: EdgeInsets.all(14),
                          child: IkonSeluler(
                            JenisIkon.cari,
                            ukuran: 20,
                            warna: WarnaSeluler.teks3,
                          ),
                        ),
                        filled: true,
                        fillColor: WarnaSeluler.permukaan2,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (besar) ...[
                      segmen(const [FilterFlow.semua, FilterFlow.big]),
                      const SizedBox(height: 6),
                      segmen(const [FilterFlow.ritel, FilterFlow.asing]),
                    ] else
                      segmen(FilterFlow.values),
                    const SizedBox(height: 6),
                    if (!mengetik) Text(catatanAsingFlow, style: redup),
                    const SizedBox(height: 10),
                  ],
                ),
                if (baris.isEmpty)
                  SliverToBoxAdapter(
                    child: Text(
                      'Tidak ada broker yang cocok dengan pencarian.',
                      style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
                    ),
                  )
                else
                  SliverList.separated(
                    itemCount: baris.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (_, i) => _Baris(
                      baris: baris[i],
                      nama: nama[baris[i].label],
                      terpilih: _pilihan.memuat(baris[i].kunci),
                      onTekan: () => _alih(baris[i].kunci),
                    ),
                  ),
              ],
            ),
          ),
          if (_pesan != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _pesan!,
                  textAlign: TextAlign.center,
                  style: HurufSeluler.isi(13, warna: WarnaSeluler.kunyit),
                ),
              ),
            ),
          if (!mengetik) const SizedBox(height: 12),
          if (!mengetik)
            FilledButton(
              onPressed: () => Navigator.of(context).pop(_pilihan),
              style: FilledButton.styleFrom(
                backgroundColor: WarnaSeluler.lavender,
                foregroundColor: WarnaSeluler.dasar,
                minimumSize: const Size.fromHeight(56),
                shape: const StadiumBorder(),
              ),
              child: Text(
                'Terapkan $broker broker',
                style: HurufSeluler.isi(
                  16,
                  berat: FontWeight.w800,
                  warna: WarnaSeluler.dasar,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Baris extends StatelessWidget {
  const _Baris({
    required this.baris,
    required this.nama,
    required this.terpilih,
    required this.onTekan,
  });

  final BarisPopup baris;
  final String? nama;
  final bool terpilih;
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) {
    final kelompok = baris.tag == 'GRUP';
    final tag = switch (baris.tag) {
      'BIG' => 'Big',
      'RITEL' => 'Ritel',
      'GRUP' => 'Grup',
      _ => 'Belum dikelompokkan',
    };
    final latar = switch (baris.tag) {
      'BIG' => WarnaSeluler.lavender,
      'RITEL' => WarnaSeluler.kunyit,
      _ => WarnaSeluler.permukaan2,
    };
    final terang = baris.tag == 'BIG' || baris.tag == 'RITEL';
    final net = baris.net;
    final teksNet = net == null
        ? teksKosong
        : '${net > 0 ? '+' : ''}${formatInt(net.round())} lot';
    return Semantics(
      container: true,
      checked: terpilih,
      label:
          '${baris.label}'
          '${kelompok || nama == null ? '' : ', $nama'}, $tag, '
          'net $teksNet',
      excludeSemantics: true,
      onTap: onTekan,
      child: Material(
        color: WarnaSeluler.dasar,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTekan,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Text(
                            baris.label,
                            style: HurufSeluler.judul(
                              20,
                              berat: FontWeight.w700,
                            ),
                          ),
                          TagSeluler(
                            tag,
                            latar: latar,
                            warna: terang
                                ? WarnaSeluler.dasar
                                : WarnaSeluler.teks2,
                          ),
                        ],
                      ),
                      if (!kelompok && nama != null)
                        Text(
                          nama!,
                          style: HurufSeluler.isi(
                            14,
                            warna: WarnaSeluler.teks2,
                          ),
                        ),
                      Text(
                        'net $teksNet',
                        style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: terpilih ? WarnaSeluler.lavender : null,
                    border: terpilih
                        ? null
                        : Border.all(color: WarnaSeluler.permukaan3, width: 2),
                  ),
                  child: terpilih
                      ? const IkonSeluler(
                          JenisIkon.centang,
                          tebal: 2.8,
                          warna: WarnaSeluler.dasar,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
