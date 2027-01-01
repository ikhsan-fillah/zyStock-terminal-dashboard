/// Peta panas layar lengkap (UX2d): hero lavender dengan hitungan naik, datar,
/// turun; cari kode; chip filter; urutan; grid empat kolom sama besar (bukan
/// treemap) yang dibangun malas. Ketuk membuka Detail; tekan lama membuka
/// Intip (UX4a).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format/format_angka.dart';
import '../../core/seluler/waktu_wib.dart' show jamWib;
import '../../core/seluler/peta_panas.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart' show tanggalSingkat;
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/kotak_peta_panas.dart';
import '../../ui/tema_seluler/warna_peta_panas.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../orbit/orbit_state.dart' show orbitSnapshotProvider;
import '../../data/models/catatan_maju.dart' show LingkupDaftar;
import 'data_daftar_saham.dart';
import 'data_peta_panas.dart';
import 'panel_pasar_siang.dart' show PesanSiang;
import 'kontrol_cache.dart';
import 'lembar_intip.dart';
import 'komponen_ihsg.dart';
import 'panel_peta_panas_ihsg.dart';
import 'panel_saring_ihsg.dart' show bukaDetail;
import 'rute_seluler.dart';
import 'mekar_seluler.dart';

/// Layar lengkap.
class LayarPetaPanas extends ConsumerStatefulWidget {
  /// Membuat layar.
  const LayarPetaPanas({super.key});

  @override
  ConsumerState<LayarPetaPanas> createState() => _LayarPetaPanasState();
}

class _LayarPetaPanasState extends ConsumerState<LayarPetaPanas> {
  FilterPeta _filter = FilterPeta.semua;
  UrutPeta _urut = UrutPeta.naikKeTurun;
  String _cari = '';
  // MP3: bawaan Semua, tidak mengikuti pilihan Daftar saham.
  LingkupDaftar _daftar = LingkupDaftar.semua;
  TingkatPetaPanas? _tingkat;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataPetaPanasProvider);
    final d = data.value;
    final media = MediaQuery.of(context);
    final tepi = BentukSeluler.tepi;

    final kartu = d == null
        ? (data.hasError && !data.isLoading
              ? KartuKeadaan(
                  'Peta panas gagal dimuat.',
                  onCoba: () => ref.invalidate(orbitSnapshotProvider),
                )
              : const KartuTunggu())
        : kartuKeadaanPeta(d.status);
    final anggota = _daftar == LingkupDaftar.semua
        ? null
        : ref.watch(kodeDaftarProvider(_daftar)).value?.toSet() ??
              const <String>{};
    final semua = d == null || kartu != null
        ? const <KotakPeta>[]
        : [
            for (final k in d.kotak)
              if (anggota == null || anggota.contains(k.kode)) k,
          ];
    final tampil = [
      for (final k in saringPeta(
        semua,
        filter: _filter,
        cari: _cari,
        urut: _urut,
      ))
        if (_tingkat == null || tingkatPetaPanas(k.persen) == _tingkat) k,
    ];
    final janggal = [
      for (final k in semua)
        if (k.janggal) k.kode,
    ];
    final belum = semua.where((k) => k.belumTerambil).length;
    final redup = d?.status == FreshnessStatus.basi;

    final atas = <Widget>[
      _Kepala(d),
      if (d != null && kartu == null)
        _Hero(
          semua,
          tingkat: _tingkat,
          onPilih: (t) =>
              setState(() => _tingkat = _tingkat == t ? null : t),
        ),
      ?kartu,
      if (d != null && kartu == null) ...[
        if (belum > 0)
          PesanSiang(
            '◐ $belum dari ${semua.length} saham belum terambil lagi. '
            'Ubinnya memakai harga sebelumnya dan diredupkan.',
          ),
        if (janggal.isNotEmpty)
          PesanSiang(
            'Harga ${janggal.join(', ')} janggal, menunggu penutupan. '
            'Ubinnya netral dan tidak ikut dihitung.',
          ),
        _KolomCari(onUbah: (t) => setState(() => _cari = t)),
        SegmenSeluler<LingkupDaftar>(
          pilihan: urutanDaftar,
          nilai: _daftar,
          label: (l) {
            final n = ref.watch(kodeDaftarProvider(l)).value?.length;
            return n == null ? namaDaftar(l) : '${namaDaftar(l)} $n';
          },
          // MP3: ganti daftar melepas saringan batang.
          onPilih: (l) => setState(() {
            _daftar = l;
            _tingkat = null;
          }),
        ),
        _BarisFilter(
          nilai: _filter,
          onPilih: (f) => setState(() => _filter = f),
        ),
        SegmenSeluler<UrutPeta>(
          pilihan: UrutPeta.values,
          nilai: _urut,
          label: (u) => u.label,
          onPilih: (u) => setState(() => _urut = u),
        ),
        const LegendaPetaPanas(),
        if (tampil.isEmpty) _Kosong(_cari, _daftar),
      ],
    ];

    final kolom = kolomPetaPanas(context);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: WarnaSeluler.dasar,
        backgroundColor: WarnaSeluler.lavender,
        onRefresh: () =>
            segarkanSemua(ProviderScope.containerOf(context, listen: false)),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(tepi, 4, tepi, 12),
              sliver: SliverList.separated(
                itemCount: atas.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (_, i) => atas[i],
              ),
            ),
            if (tampil.isNotEmpty)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  tepi,
                  0,
                  tepi,
                  media.padding.bottom + tepi,
                ),
                // Dibangun malas: hanya kotak yang terlihat.
                sliver: SliverOpacity(
                  opacity: redup ? 0.6 : 1,
                  sliver: SliverGrid.builder(
                    itemCount: tampil.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: kolom,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 6,
                      mainAxisExtent: tinggiKotakPeta(context),
                    ),
                    itemBuilder: (_, i) => SumberMekar(
                      kode: tampil[i].kode,
                      child: KotakPetaPanas(
                        tampil[i],
                        tinggi: tinggiKotakPeta(context),
                        onTekan: () => bukaDetail(context, ref, tampil[i].kode),
                        onTekanLama: (t) =>
                            tampilkanIntip(context, tampil[i].kode, titik: t),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Kepala extends StatelessWidget {
  const _Kepala(this.data);

  final DataPetaPanas? data;

  @override
  Widget build(BuildContext context) {
    final d = data;
    final tanggal = d?.tanggal;
    final status = d?.status;
    final jam = d?.jam;
    final keterangan = d == null || (jam == null && tanggal == null)
        ? '-'
        : jam != null
        ? 'Ubah hari ini, harga ${jamWib(jam)} WIB'
        : '${d.kotak.length} saham, ${tanggalSingkat(tanggal!)}';
    return Row(
      children: [
        TombolBulat(
          ikon: JenisIkon.kembali,
          label: 'Kembali',
          onTekan: () =>
              context.canPop() ? context.pop() : context.go(rutIhsgSeluler),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Peta panas',
                  style: HurufSeluler.isi(17, berat: FontWeight.w800),
                ),
              ),
              Text(
                keterangan,
                style: HurufSeluler.isi(
                  13,
                  berat: FontWeight.w600,
                  warna: WarnaSeluler.teks3,
                ),
              ),
            ],
          ),
        ),
        if (status != null) ...[const SizedBox(width: 8), TagStatus(status)],
      ],
    );
  }
}

/// MP2, MP5. Arah yang lebih banyak, lalu sembilan batang.
class _Hero extends StatelessWidget {
  const _Hero(this.kotak, {required this.tingkat, required this.onPilih});

  final List<KotakPeta> kotak;
  final TingkatPetaPanas? tingkat;
  final ValueChanged<TingkatPetaPanas> onPilih;

  @override
  Widget build(BuildContext context) {
    final r = ringkasPeta(kotak);
    // MP5: sama banyak memakai "naik".
    final lebihTurun = r.turun > r.naik;
    final janggal = kotak.where((k) => k.janggal).length;
    final belum = r.tanpaData - janggal;
    final rinci = [
      lebihTurun ? '${r.naik} naik' : '${r.turun} turun',
      '${r.datar} tetap',
      if (belum > 0) '$belum belum ada',
      if (janggal > 0) '$janggal janggal',
    ].join(', ');
    final gaya = HurufSeluler.isi(
      15,
      berat: FontWeight.w800,
      warna: WarnaSeluler.dasar,
    );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: WarnaSeluler.lavender,
        borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  formatInt(lebihTurun ? r.turun : r.naik),
                  style: HurufSeluler.judul(72, warna: WarnaSeluler.dasar),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lebihTurun ? 'saham turun' : 'saham naik',
                      style: gaya,
                    ),
                    Text(rinci, style: gaya),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          BatangPeta(
            hitungTingkat(kotak),
            tinta: WarnaSeluler.dasar,
            pilih: tingkat,
            onPilih: onPilih,
          ),
        ],
      ),
    );
  }
}

class _KolomCari extends StatelessWidget {
  const _KolomCari({required this.onUbah});

  final ValueChanged<String> onUbah;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: BentukSeluler.sentuhMinimum),
    child: TextField(
      onChanged: onUbah,
      textCapitalization: TextCapitalization.characters,
      autocorrect: false,
      enableSuggestions: false,
      style: HurufSeluler.isi(16, berat: FontWeight.w600),
      cursorColor: WarnaSeluler.lavender,
      decoration: InputDecoration(
        hintText: 'Cari kode saham',
        hintStyle: HurufSeluler.isi(16, warna: WarnaSeluler.teks3),
        prefixIcon: const Padding(
          padding: EdgeInsets.all(14),
          child: IkonSeluler(
            JenisIkon.cari,
            ukuran: 20,
            warna: WarnaSeluler.teks3,
          ),
        ),
        filled: true,
        fillColor: WarnaSeluler.permukaan,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(BentukSeluler.radiusDalam),
          borderSide: BorderSide.none,
        ),
      ),
    ),
  );
}

class _BarisFilter extends StatelessWidget {
  const _BarisFilter({required this.nilai, required this.onPilih});

  final FilterPeta nilai;
  final ValueChanged<FilterPeta> onPilih;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      children: [
        for (final f in FilterPeta.values)
          if (f != FilterPeta.watchlist) ...[
          if (f.index > 0) const SizedBox(width: 8),
          if (f.aktif)
            ChipPil(
              label: f.label,
              terpilih: f == nilai,
              onTekan: () => onPilih(f),
            )
          else
            // Sektor: tabel sektor belum terisi, jadi chip tidak bisa dipilih
            // dan alasannya ditulis, bukan disembunyikan.
            Semantics(
              label: '${f.label}, menunggu data sektor, belum bisa dipilih',
              excludeSemantics: true,
              child: Opacity(
                opacity: 0.55,
                child: Container(
                  constraints: const BoxConstraints(
                    minHeight: BentukSeluler.sentuhMinimum,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.center,
                  decoration: const ShapeDecoration(
                    color: WarnaSeluler.permukaan,
                    shape: StadiumBorder(),
                  ),
                  child: Text(
                    '${f.label}, menunggu data sektor',
                    style: HurufSeluler.isi(
                      14,
                      berat: FontWeight.w700,
                      warna: WarnaSeluler.teks3,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ],
    ),
  );
}

class _Kosong extends StatelessWidget {
  const _Kosong(this.cari, this.daftar);

  final String cari;
  final LingkupDaftar daftar;

  @override
  Widget build(BuildContext context) => KartuKeadaan(
    cari.trim().isNotEmpty
        ? 'Tidak ada kode yang diawali "${cari.trim().toUpperCase()}" pada '
              'saringan ini.'
        : daftar == LingkupDaftar.watchlist
        ? 'Watchlist saya masih kosong.'
        : 'Tidak ada saham pada saringan ini.',
    judul: 'Tidak ada saham',
  );
}
