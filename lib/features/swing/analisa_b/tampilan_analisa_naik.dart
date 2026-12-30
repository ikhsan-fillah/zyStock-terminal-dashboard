/// Tampilan "analisa saham naik tinggi" (17 Des 2026) dan "Keputusan Claude"
/// (23 Des 2026): tombol di header panel
/// Analisa dan lapisan dialog di atas kolom tengah halaman Analisa swing,
/// digerakkan oleh [KeadaanAnalisaNaik] (bukan rute).
///
/// Hasil analisa SKENARIO untuk riset pribadi, bukan saran investasi. Peringkat
/// kandidat memakai sinyal Orbit (aturan awal 4o, belum di-backtest) dan bukan
/// penilaian mutu.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/pemindai/kandidat_naik.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../data_swing.dart';
import 'analisa_b_notifier.dart';
import 'analisa_naik_notifier.dart';
import 'format_analisa_b.dart';
import 'hasil_tahan_b.dart';
import 'keadaan_analisa_b.dart';
import 'keadaan_analisa_naik.dart';
import 'kunci_batch_analisa_b.dart';

/// DD75, DD76. Bagian di kolom kiri Analisa swing: kotak "n analisa perlu
/// keputusan" dengan "Keputusan Claude (n)" (hanya bila n lebih dari 0), lalu
/// "Analisa naik tinggi". Alur dan dialognya tidak berubah.
class KartuAnalisaNaik extends ConsumerWidget {
  /// Membuat bagian.
  const KartuAnalisaNaik({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dasar = ref.watch(swingStatusDasarProvider);
    final n = {for (final a in ref.watch(antreanSwingProvider)) a.ticker}
        .length;
    Widget baris(String teks, Color warna) => Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Text(teks, style: ZyText.isiTabelRapat.copyWith(color: warna)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Status yang belum terbaca atau gagal dibaca tidak disamakan dengan
        // "tidak ada yang perlu keputusan" (aturan d).
        if (dasar.hasError)
          baris('Status swing gagal dibaca', ZyColors.tagNegFg)
        else if (!dasar.hasValue)
          baris('Perlu keputusan: $teksKosong', ZyColors.dim)
        else if (n > 0)
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: const BoxDecoration(
              color: ZyColors.bg1,
              border: Border(
                top: BorderSide(color: ZyColors.line),
                bottom: BorderSide(color: ZyColors.line),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  liveRegion: true,
                  label: 'Perlu keputusan: ${formatInt(n)} saham',
                  excludeSemantics: true,
                  child: SizedBox(
                    height: 23,
                    child: Row(
                      children: [
                        Text(
                          formatInt(n),
                          style: ZyText.isiTabelAngka.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: ZyColors.warn,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'analisa perlu keputusan',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ZyText.isiTabel.copyWith(fontSize: 12.5),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const TombolKeputusanClaude(),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: ZyColors.line)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const TombolAnalisaNaik(),
              const SizedBox(height: 6),
              Text(
                'Menawarkan 5 saham dengan Big akum atau sinyal naik.',
                style: ZyText.catatan.copyWith(fontSize: 11.5, height: 1.45),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tombol "Keputusan Claude" dengan jumlah saham yang perlu keputusan. Mati
/// bila tidak ada (atau statusnya belum terbaca) dan selama ada analisa lain
/// yang berjalan (G4).
class TombolKeputusanClaude extends ConsumerWidget {
  /// Membuat tombol.
  const TombolKeputusanClaude({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = {for (final a in ref.watch(antreanSwingProvider)) a.ticker}
        .length;
    final sibuk =
        ref.watch(analisaBProvider) is! AnalisaBSiap ||
        ref.watch(kunciBatchAnalisaBProvider);
    return ZyButton(
      label: n == 0 ? 'Keputusan Claude' : 'Keputusan Claude (${formatInt(n)})',
      varian: ZyButtonVarian.claude,
      penuh: true,
      tinggi: 28,
      semanticLabel: sibuk
          ? 'Keputusan Claude mati: ada analisa lain yang berjalan'
          : n == 0
          ? 'Keputusan Claude mati: tidak ada saham yang perlu keputusan'
          : 'Keputusan Claude: tampilkan ${formatInt(n)} saham yang perlu '
                'keputusan, lalu pilih mana yang dibuatkan analisa baru',
      onPressed: sibuk || n == 0
          ? null
          : () => ref
                .read(analisaNaikProvider.notifier)
                .mulai(mode: ModePutaran.keputusan),
    );
  }
}

/// Tombol "Analisa naik tinggi". Mati selama ada analisa lain yang berjalan
/// (G4) atau putaran sedang berjalan.
class TombolAnalisaNaik extends ConsumerWidget {
  /// Membuat tombol.
  const TombolAnalisaNaik({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tunggal = ref.watch(analisaBProvider) is! AnalisaBSiap;
    final batch = ref.watch(kunciBatchAnalisaBProvider);
    final mati = tunggal || batch;
    return ZyButton(
      label: 'Analisa naik tinggi',
      varian: ZyButtonVarian.garisClaude,
      penuh: true,
      tinggi: 28,
      semanticLabel: mati
          ? 'Analisa naik tinggi mati: ada analisa lain yang berjalan'
          : 'Analisa naik tinggi: tampilkan lima saham Big akum atau sinyal '
                'naik, lalu pilih mana yang dianalisa dengan Claude',
      onPressed: mati ? null : ref.read(analisaNaikProvider.notifier).mulai,
    );
  }
}

/// Menaruh dialog di atas [child] selama putaran tidak siap.
class LapisanAnalisaNaik extends ConsumerWidget {
  /// Membuat lapisan.
  const LapisanAnalisaNaik({required this.child, super.key});

  /// Isi di bawah dialog.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keadaan = ref.watch(analisaNaikProvider);
    final tampil = keadaan is! NaikSiap;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(excluding: tampil, child: child),
        if (tampil)
          ColoredBox(
            color: ZyColors.bg0.withValues(alpha: 0.82),
            child: Align(
              alignment: Alignment.topCenter,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(10, 24, 10, 10),
                child: _Dialog(keadaan: keadaan),
              ),
            ),
          ),
      ],
    );
  }
}

class _Dialog extends ConsumerWidget {
  const _Dialog({required this.keadaan});

  final KeadaanAnalisaNaik keadaan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.read(analisaNaikProvider.notifier);
    final (judul, isi, tombol) = switch (keadaan) {
      NaikSiap() => ('', const <Widget>[], const <Widget>[]),
      NaikMemuat(:final mode) => (
        mode == ModePutaran.keputusan
            ? 'Membaca daftar…'
            : 'Menyaring kandidat…',
        [
          Text(
            mode == ModePutaran.keputusan
                ? 'Membaca saham yang perlu keputusan, serta sisa batas simpan '
                      'hari ini.'
                : 'Membaca saham yang Big akum. atau bersinyal NAIK, serta sisa '
                      'batas simpan hari ini.',
            style: ZyText.catatan,
          ),
        ],
        [ZyButton(label: 'Batal', onPressed: n.batal)],
      ),
      final NaikPilih s => (
        'Pilih yang dianalisa',
        [_IsiPilih(keadaan: s)],
        [
          ZyButton(
            label: s.dipilih.length >= s.batasPilih
                ? 'Lepas semua'
                : s.batasPilih < s.item.length
                ? 'Pilih ${formatInt(s.batasPilih)} teratas'
                : 'Pilih semua',
            onPressed: n.alihSemua,
          ),
          ZyButton(label: 'Tutup tanpa menganalisa', onPressed: n.tutup),
          ZyButton(
            label: s.dipilih.isEmpty
                ? 'Analisa yang dipilih'
                : 'Analisa ${formatInt(s.dipilih.length)} terpilih',
            varian: ZyButtonVarian.claude,
            onPressed: s.dipilih.isEmpty ? null : n.analisaTerpilih,
          ),
        ],
      ),
      final NaikTidakJalan s => (
        _judulTidakJalan(s),
        [_IsiTidakJalan(keadaan: s)],
        [ZyButton(label: 'Tutup', onPressed: n.tutup)],
      ),
      final NaikBerjalan s => (
        s.membatalkan
            ? 'Membatalkan…'
            : 'Menganalisa ${formatInt((s.selesai + 1).clamp(1, s.item.length))} '
                  'dari ${formatInt(s.item.length)}',
        [_IsiBerjalan(keadaan: s)],
        [
          ZyButton(
            label: s.membatalkan ? 'Membatalkan…' : 'Batalkan semua',
            onPressed: s.membatalkan ? null : n.batal,
          ),
        ],
      ),
      final NaikHasil s => (
        switch (s.fase) {
          FaseNaik.memilih => 'Pilih yang disimpan',
          FaseNaik.menyimpan => 'Menyimpan…',
          FaseNaik.selesai => 'Selesai',
        },
        [_IsiHasil(keadaan: s)],
        _tombolHasil(s, n),
      ),
    };
    return CallbackShortcuts(
      bindings: {
        if (keadaan is NaikTidakJalan ||
            keadaan is NaikPilih ||
            (keadaan is NaikHasil &&
                (keadaan as NaikHasil).fase == FaseNaik.selesai))
          const SingleActivator(LogicalKeyboardKey.escape): n.tutup,
      },
      child: Focus(
        autofocus: true,
        child: Semantics(
          container: true,
          scopesRoute: true,
          namesRoute: true,
          explicitChildNodes: true,
          label: keadaan.mode == ModePutaran.keputusan
              ? 'Keputusan Claude'
              : 'Analisa saham naik tinggi',
          child: Container(
            constraints: const BoxConstraints(maxWidth: 700),
            decoration: BoxDecoration(
              color: ZyColors.panel,
              border: Border.all(color: ZyColors.ml),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Text(
                    '${keadaan.mode.judul} · $judul',
                    style: ZyText.isiTabel.copyWith(
                      color: ZyColors.textBright,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: isi,
                  ),
                ),
                const Divider(height: 1, thickness: 1, color: ZyColors.line),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: tombol,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _judulTidakJalan(NaikTidakJalan s) => switch (s.alasan) {
    AlasanNaikTidakJalan.tidakAdaKandidat =>
      s.mode == ModePutaran.keputusan
          ? 'Tidak ada saham'
          : 'Tidak ada kandidat',
    AlasanNaikTidakJalan.kuotaPenuh => 'Batas harian penuh',
    AlasanNaikTidakJalan.dataGagal => 'Data tidak terbaca',
    AlasanNaikTidakJalan.adaAnalisaLain => 'Ada analisa lain',
  };

  static List<Widget> _tombolHasil(NaikHasil s, AnalisaNaikNotifier n) =>
      switch (s.fase) {
        FaseNaik.memilih => [
          ZyButton(label: 'Tutup tanpa menyimpan (0)', onPressed: n.tutup),
          ZyButton(
            label: s.dipilih.isEmpty
                ? 'Simpan yang dipilih'
                : 'Simpan ${formatInt(s.dipilih.length)} terpilih',
            varian: ZyButtonVarian.claude,
            onPressed: s.dipilih.isEmpty ? null : n.simpanTerpilih,
          ),
        ],
        FaseNaik.menyimpan => [
          const ZyButton(label: 'Menyimpan…', onPressed: null),
        ],
        FaseNaik.selesai => [ZyButton(label: 'Selesai', onPressed: n.tutup)],
      };
}

const String _catatanKandidat =
    'Kandidat: saham Big akum. atau bersinyal Orbit NAIK; yang memenuhi '
    'keduanya di atas, lalu NAIK saja, lalu Big akum. saja. '
    'Sinyal Orbit memakai aturan awal yang belum di-backtest. Hasil analisa '
    'adalah skenario untuk riset pribadi, bukan saran investasi.';

const String _catatanKeputusan =
    'Yang disimpan menggantikan rencana lama, jadi sahamnya keluar dari daftar '
    'perlu keputusan. Yang 3 hari bursa berturut-turut tidak dianalisa keluar '
    'sendiri dari daftar itu; riwayatnya tetap ada. Hasil analisa '
    'adalah skenario untuk riset pribadi, bukan saran investasi.';

String _catatan(ModePutaran mode) =>
    mode == ModePutaran.keputusan ? _catatanKeputusan : _catatanKandidat;

class _IsiTidakJalan extends StatelessWidget {
  const _IsiTidakJalan({required this.keadaan});

  final NaikTidakJalan keadaan;

  @override
  Widget build(BuildContext context) {
    final p = keadaan.pilihan;
    final tanggal = p?.tanggalData;
    final teks = switch (keadaan.alasan) {
      AlasanNaikTidakJalan.tidakAdaKandidat
          when keadaan.mode == ModePutaran.keputusan =>
        'Tidak ada saham yang perlu keputusan saat ini.',
      AlasanNaikTidakJalan.tidakAdaKandidat =>
        tanggal == null
            ? 'Data harian belum punya tanggal, jadi kandidat tidak bisa '
                  'dipilih.'
            : 'Pada data ${formatTanggal(tanggal)}, ${formatInt(p?.lolosSemua)} '
                  'saham Big akum. atau bersinyal NAIK'
                  '${(p?.dilewati.length ?? 0) > 0 ? ', semuanya sudah dianalisa untuk tanggal itu (${p!.dilewati.join(', ')})' : ''}. '
                  'Coba lagi setelah data berikutnya masuk.',
      AlasanNaikTidakJalan.kuotaPenuh =>
        '${formatInt(keadaan.terpakai)} dari ${formatInt(batasHarianAnalisaB)} '
            'analisa hari ini sudah tersimpan. Tidak ada yang bisa disimpan '
            'lagi, jadi analisa tidak dijalankan.',
      AlasanNaikTidakJalan.dataGagal =>
        'Daftar kandidat atau jumlah analisa hari ini gagal dibaca. Tidak ada '
            'analisa yang dijalankan. Coba lagi sebentar lagi.',
      AlasanNaikTidakJalan.adaAnalisaLain =>
        'Selesaikan atau batalkan analisa yang sedang berjalan dulu.',
    };
    return Text(teks, style: ZyText.catatan);
  }
}

class _IsiBerjalan extends ConsumerWidget {
  const _IsiBerjalan({required this.keadaan});

  final NaikBerjalan keadaan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tunggal = ref.watch(analisaBProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${formatInt(keadaan.item.length)} saham pilihanmu (dari '
          '${formatInt(keadaan.lolosSemua)} yang '
          '${keadaan.mode == ModePutaran.keputusan ? 'perlu keputusan' : 'memenuhi syarat'}) dianalisa '
          'satu per satu (sekitar 30 sampai 60 detik tiap saham). '
          'Belum ada yang disimpan; kamu memilih sesudahnya.',
          style: ZyText.catatan,
        ),
        const SizedBox(height: 8),
        for (final i in keadaan.item)
          _BarisItem(
            item: i,
            keterangan:
                i.status == StatusItemNaik.berjalan &&
                    tunggal is AnalisaBBerjalan
                ? '${tunggal.tahap.label} · ${tunggal.detik} detik'
                : null,
          ),
        const SizedBox(height: 6),
        Text(_catatan(keadaan.mode), style: ZyText.catatan),
      ],
    );
  }
}

/// Daftar kandidat untuk dicentang sebelum dianalisa. Status dan rencana
/// belum ada (belum dianalisa), jadi tidak ditampilkan.
class _IsiPilih extends ConsumerWidget {
  const _IsiPilih({required this.keadaan});

  final NaikPilih keadaan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.read(analisaNaikProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${keadaan.mode == ModePutaran.keputusan ? '${formatInt(keadaan.item.length)} saham perlu keputusan' : '${formatInt(keadaan.item.length)} saham teratas dari ${formatInt(keadaan.lolosSemua)} yang memenuhi syarat'}. Centang yang '
          'mau dianalisa Claude (sekitar 30 sampai 60 detik tiap saham). '
          'Dipilih ${formatInt(keadaan.dipilih.length)} dari paling banyak '
          '${formatInt(keadaan.batasPilih)} (sisa batas simpan hari ini '
          '${formatInt(keadaan.sisaKuota)} dari '
          '${formatInt(batasHarianAnalisaB)}). Belum ada yang dianalisa dan '
          'belum ada yang disimpan.',
          style: ZyText.catatan,
        ),
        const SizedBox(height: 8),
        for (final i in keadaan.item)
          _BarisItem(
            item: i,
            tampilStatus: false,
            tampilCentang: true,
            dicentang: keadaan.dipilih.contains(i.kode),
            bisaDicentang:
                keadaan.dipilih.contains(i.kode) ||
                keadaan.dipilih.length < keadaan.batasPilih,
            aksiSemantik: 'Analisa',
            onAlih: () => n.alihAnalisa(i.kode),
          ),
        const SizedBox(height: 6),
        Text(_catatan(keadaan.mode), style: ZyText.catatan),
      ],
    );
  }
}

class _IsiHasil extends ConsumerWidget {
  const _IsiHasil({required this.keadaan});

  final NaikHasil keadaan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.read(analisaNaikProvider.notifier);
    final memilih = keadaan.fase == FaseNaik.memilih;
    final lolos = keadaan.item
        .where((i) => i.status == StatusItemNaik.lolos)
        .length;
    final ringkas = switch (keadaan.fase) {
      FaseNaik.memilih =>
        '${formatInt(lolos)} dari ${formatInt(keadaan.item.length)} lolos '
            'pemeriksaan. Dipilih ${formatInt(keadaan.dipilih.length)} dari '
            'paling banyak ${formatInt(keadaan.batasPilih)} (sisa batas simpan '
            'hari ini ${formatInt(keadaan.sisaKuota)} dari '
            '${formatInt(batasHarianAnalisaB)}). Memilih 0 berarti semua hasil '
            'dibuang dan tidak ada yang tersimpan.',
      FaseNaik.menyimpan => 'Menyimpan hasil yang dipilih satu per satu.',
      FaseNaik.selesai => 'Penyimpanan selesai.',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(ringkas, style: ZyText.catatan),
        const SizedBox(height: 8),
        for (final i in keadaan.item)
          _BarisItem(
            item: i,
            tampilRencana: true,
            dicentang: keadaan.dipilih.contains(i.kode),
            bisaDicentang:
                memilih &&
                i.status == StatusItemNaik.lolos &&
                (keadaan.dipilih.contains(i.kode) ||
                    keadaan.dipilih.length < keadaan.batasPilih),
            tampilCentang: memilih || keadaan.dipilih.contains(i.kode),
            onAlih: () => n.alih(i.kode),
          ),
        const SizedBox(height: 6),
        Text(_catatan(keadaan.mode), style: ZyText.catatan),
      ],
    );
  }
}

/// Satu baris saham: centang (bila ada), kode, sinyal, status, dan rencana.
class _BarisItem extends StatelessWidget {
  const _BarisItem({
    required this.item,
    this.keterangan,
    this.tampilRencana = false,
    this.dicentang = false,
    this.bisaDicentang = false,
    this.tampilCentang = false,
    this.tampilStatus = true,
    this.aksiSemantik = 'Simpan analisa',
    this.onAlih,
  });

  final ItemNaik item;
  final String? keterangan;
  final bool tampilRencana;
  final bool dicentang;
  final bool bisaDicentang;
  final bool tampilCentang;

  /// Tag status (ANTRE, LOLOS, ...); mati saat memilih kandidat, karena belum
  /// ada yang dianalisa.
  final bool tampilStatus;

  /// Awal label pembaca layar baris yang bisa dicentang.
  final String aksiSemantik;
  final VoidCallback? onAlih;

  @override
  Widget build(BuildContext context) {
    final s = item.baris.sinyal;
    final sinyal = s == null || !s.terhitung
        ? 'sinyal -'
        : 'sinyal ${s.label?.kata ?? '-'} ${formatTanda(s.skor, 0)}/${formatInt(s.maks)}';
    // Mode keputusan: sebabnya dulu, baru sinyal.
    final info = item.sebab == null
        ? '${adaBigAkum(item.baris) ? 'Big akum. · ' : ''}$sinyal'
        : '${item.sebab} · $sinyal';
    final nama = labelKode(item.kode);
    final h = item.hasil;
    final kotak = Text(
      dicentang ? '☑' : '☐',
      style: ZyText.isiTabel.copyWith(
        fontSize: 16,
        color: bisaDicentang || dicentang ? ZyColors.textBright : ZyColors.mute,
      ),
    );
    final bar = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tampilCentang) ...[
            SizedBox(width: 22, child: kotak),
            const SizedBox(width: 6),
          ],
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
                      nama,
                      style: ZyText.isiTabel.copyWith(
                        color: ZyColors.textBright,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(info, style: ZyText.catatan),
                    if (tampilStatus) _tagStatus(item),
                    if (keterangan != null)
                      Text(keterangan!, style: ZyText.catatan),
                  ],
                ),
                if (tampilRencana && h != null) _Rencana(hasil: h),
                if (item.alasan != null && tampilRencana ||
                    item.alasan != null && item.status != StatusItemNaik.lolos)
                  Text(_teksAlasan(item.alasan!), style: ZyText.catatan),
                if (item.simpan != null)
                  Text(_teksSimpan(item.simpan!), style: ZyText.catatan),
              ],
            ),
          ),
        ],
      ),
    );
    if (!tampilCentang || onAlih == null) return bar;
    return Semantics(
      container: true,
      checked: dicentang,
      enabled: bisaDicentang,
      label: '$aksiSemantik $nama, ${info.replaceAll(' · ', ', ')}',
      excludeSemantics: true,
      child: InkWell(onTap: bisaDicentang ? onAlih : null, child: bar),
    );
  }

  static Widget _tagStatus(ItemNaik i) => switch (i.status) {
    StatusItemNaik.menunggu => const ZyTag(
      ZyTagVarian.kosong,
      label: 'ANTRE',
      ikon: '○',
    ),
    StatusItemNaik.berjalan => const ZyTag(
      ZyTagVarian.sebagian,
      label: 'BERJALAN',
      ikon: '◐',
    ),
    StatusItemNaik.lolos => const ZyTag(
      ZyTagVarian.segar,
      label: 'LOLOS',
      ikon: '✓',
    ),
    StatusItemNaik.gagal => const ZyTag(
      ZyTagVarian.gagal,
      label: 'GAGAL',
      ikon: '✕',
    ),
    StatusItemNaik.ditolak => const ZyTag(
      ZyTagVarian.info,
      label: 'DITOLAK',
      ikon: '◆',
    ),
    StatusItemNaik.batal => const ZyTag(
      ZyTagVarian.dimatikan,
      label: 'BATAL',
      ikon: '○',
    ),
  };

  static String _teksAlasan(KeadaanAnalisaB k) => switch (k) {
    AnalisaBGagal(:final tanpaHasil, :final penyebab) =>
      tanpaHasil?.judul ?? penyebab.judul,
    AnalisaBDitolak(:final alasan) => switch (alasan) {
      AlasanDitolakAnalisaB.sudahAda =>
        'Sudah ada analisa untuk tanggal data ini.',
      AlasanDitolakAnalisaB.kuotaPenuh => 'Batas harian penuh.',
    },
    _ => '-',
  };

  static String _teksSimpan(KeadaanAnalisaB k) => switch (k) {
    AnalisaBSelesai() => 'Tersimpan dan terbaca ulang dari database.',
    AnalisaBGagal(:final mungkinTersimpan, :final galatSimpan) =>
      mungkinTersimpan
          ? 'Gagal membaca ulang atau menyimpan; muat ulang daftar untuk '
                'memastikan.'
          : 'Tidak tersimpan: ${galatSimpan?.pesan ?? 'penyimpanan gagal'}.',
    AnalisaBDitolak() => _teksAlasan(k),
    _ => '-',
  };
}

/// Rencana ringkas hasil yang lolos validasi.
class _Rencana extends StatelessWidget {
  const _Rencana({required this.hasil});

  final TahanLolos hasil;

  @override
  Widget build(BuildContext context) {
    final r = hasil.rencana;
    return Padding(
      padding: const EdgeInsets.only(top: 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Zona ${formatHarga(r.zonaBawah)}–${formatHarga(r.zonaAtas)} · '
            'SL ${formatHarga(r.sl)} · TP1 ${formatHarga(r.tp1)} · '
            'TP2 ${formatHarga(r.tp2)} · keyakinan ${formatInt(r.keyakinan)}/5',
            style: ZyText.isiTabelAngka.copyWith(color: ZyColors.textBright),
          ),
          Text(
            'Arah ${r.arah} · ${r.bias == 'naik' ? 'bias naik' : 'bias menunggu konfirmasi'} · '
            'data ${formatTanggal(hasil.tanggal)} · '
            '${teksLamaAnalisa(hasil.durasi)}',
            style: ZyText.catatan,
          ),
          for (final a in r.argumen) Text('• ${a.teks}', style: ZyText.catatan),
        ],
      ),
    );
  }
}
