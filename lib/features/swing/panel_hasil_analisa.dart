import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/keputusan_swing.dart';
import '../../core/swing/permintaan.dart';
import '../../core/swing/status_sentuh.dart';
import '../../core/swing/teks_swing.dart';
import '../../core/swing/umur_analisa.dart';
import '../../data/models/swing_analisa.dart';
import '../../data/repositories/providers.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../orbit/penanda_orbit.dart';
import '../utama/data_utama.dart';
import 'analisa_b/analisa_b_notifier.dart';
import 'analisa_b/keadaan_analisa_b.dart';
import 'analisa_b/kesiapan_laptop.dart';
import 'analisa_b/tampilan_analisa_b.dart';
import 'chart_swing.dart';
import 'data_swing.dart';
import 'format_swing.dart';
import 'kartu_level.dart';
import 'panel_minta_analisa.dart';
import 'permintaan_swing.dart';

export '../../core/swing/teks_swing.dart' show keteranganHasil;

/// Lebar panel terkecil agar tombol "Salin permintaan" dan "Analisa dengan
/// Claude" muat di header. Di bawahnya tombol pindah ke baris pertama isi.
const double lebarTombolDiHeader = 600;

/// Panel "Analisa" untuk saham [kode], gaya kanvas terakhir: satu panel.
/// Header berisi kode, tag MENUNGGU · MANUAL (setelah diminta), tanggal
/// analisa, tombol "Salin permintaan", dan tombol "Analisa dengan Claude".
/// Isi: pemeriksaan data, lalu (bila ada analisa) kartu keputusan, peringatan
/// umur, chart, dasar argumen per sumber, dan kotak "Batal bila". Bila belum
/// ada analisa, keadaan kosong yang jujur. Selama analisa otomatis saham ini
/// berjalan, selesai, atau gagal, isi diganti tampilan keadaan itu (artboard
/// 3d).
class PanelAnalisa extends ConsumerWidget {
  /// Membuat panel.
  const PanelAnalisa({required this.kode, super.key});

  /// Kode saham terpilih.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nama = labelKode(kode);
    if (isIndeks(kode)) {
      return ZyPanel(
        tinggiJudul: ZyPanel.tinggiJudulAnalisa,
        judul: 'Analisa · $nama',
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BannerAnalisaB(kode: null),
            ZyEmptyState(
              judul: 'Analisa swing hanya untuk saham',
              penjelasan: pesanIndeksBukanSaham,
              status: FreshnessStatus.kosong,
            ),
          ],
        ),
      );
    }
    final terbaru = ref.watch(swingTerbaruProvider(kode));
    final keadaan = ref.watch(analisaBProvider);

    Widget isiAnalisa() => terbaru.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(14),
        child: Text('Memuat analisa…', style: ZyText.catatan),
      ),
      error: (_, _) => const Padding(
        padding: EdgeInsets.all(14),
        child: ZyEmptyState(
          judul: 'Analisa gagal dibaca',
          penjelasan: 'Riwayat analisa swing tidak bisa dibaca saat ini.',
          status: FreshnessStatus.kosong,
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
      ),
      // DD80: belum ada analisa memakai susunan 07c.
      data: (a) => a == null
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KesiapanLaptop(kode: kode),
                _BelumAda(nama: nama),
              ],
            )
          : HasilAnalisa(analisa: a),
    );

    List<Widget> isiBiasa() => [KartuTempelSwing(kode: kode), isiAnalisa()];

    // Tampilan keadaan menggantikan pemeriksaan data, tempat hasil "Salin
    // permintaan" biasanya muncul. Tombolnya tetap ada di header, jadi kalimat
    // dan hasil penyalinannya ditampilkan di atas tampilan keadaan.
    final salinan = ref.watch(permintaanSwingProvider)[kode];
    final menunggu = ref.watch(permintaanMenungguProvider(kode)) != null;
    List<Widget> hasilSalin() => [
      if (salinan != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: KartuMenunggu(permintaan: salinan, menunggu: menunggu),
        ),
    ];

    final isi = switch (keadaan) {
      AnalisaBBerjalan() when keadaan.ticker == kode => [
        ...hasilSalin(),
        TampilanBerjalanB(keadaan: keadaan),
      ],
      AnalisaBSelesai() when keadaan.ticker == kode => [
        ...hasilSalin(),
        TampilanSelesaiB(keadaan: keadaan),
      ],
      AnalisaBGagal() when keadaan.ticker == kode => [
        ...hasilSalin(),
        TampilanGagalB(keadaan: keadaan, analisaTetap: terbaru.value),
      ],
      AnalisaBDitolak() when keadaan.ticker == kode => [
        // Tanpa analisa, isi biasa di bawah sudah memuat hasil salin.
        if (keadaan.analisaAda != null) ...hasilSalin(),
        TampilanDitolakB(keadaan: keadaan),
        if (keadaan.analisaAda case final ada?)
          HasilAnalisa(analisa: ada)
        else
          ...isiBiasa(),
      ],
      _ => isiBiasa(),
    };

    return LayoutBuilder(
      builder: (context, batas) {
        final tombolDiHeader = batas.maxWidth >= lebarTombolDiHeader;
        return ZyPanel(
          tinggiJudul: ZyPanel.tinggiJudulAnalisa,
          judul: 'Analisa · $nama',
          judulKustom: _JudulAnalisa(
            kode: kode,
            nama: nama,
            analisa: terbaru.value,
            tombol: tombolDiHeader,
          ),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!tombolDiHeader) _BarisTombol(kode: kode),
              _BarisPenandaOrbit(kode: kode),
              BannerAnalisaB(kode: kode),
              CatatanAnalisaB(kode: kode),
              ...isi,
            ],
          ),
        );
      },
    );
  }
}

/// Label Orbit saham ini (Big akum./dist., sinyal naik/turun), sama dengan
/// daftar tab Orbit. Tanpa label, baris tidak memakai ruang.
class _BarisPenandaOrbit extends ConsumerWidget {
  const _BarisPenandaOrbit({required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(penandaOrbitProvider(kode)).kosong) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: PenandaOrbitLabel(kode: kode),
    );
  }
}

/// DD77. "Salin permintaan" dan "Analisa dengan Claude".
List<Widget> _tombolAnalisa(String kode) => [
  TombolSalinSwing(
    kode: kode,
    label: 'Salin permintaan',
    varian: ZyButtonVarian.sekunder,
    tinggi: 28,
  ),
  TombolAnalisaClaude(kode: kode, tinggi: 28),
];

/// Tombol header untuk jendela sempit: baris pertama isi panel.
class _BarisTombol extends StatelessWidget {
  const _BarisTombol({required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 9,
        runSpacing: 6,
        children: _tombolAnalisa(kode),
      ),
    );
  }
}

/// DD77. Kepala panel: kode, tanggal analisa, tag MENUNGGU · MANUAL (sesudah
/// disalin), lalu di kanan dua tombol. Tanggal boleh terpotong di jendela
/// sempit. Bila [tombol] false, tombol ada di isi.
class _JudulAnalisa extends ConsumerWidget {
  const _JudulAnalisa({
    required this.kode,
    required this.nama,
    required this.analisa,
    required this.tombol,
  });

  final String kode;
  final String nama;
  final SwingAnalisa? analisa;
  final bool tombol;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = analisa;
    final menunggu = ref.watch(permintaanMenungguProvider(kode)) != null;
    return Row(
      children: [
        Text(
          nama,
          style: ZyText.isiTabelAngka.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  'Analisa ${a == null ? teksKosong : formatTanggal(a.tanggal)}',
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: ZyText.catatan.copyWith(fontSize: 11.5),
                ),
              ),
              if (menunggu) ...const [
                SizedBox(width: 8),
                ZyTag(ZyTagVarian.sebagian, label: 'MENUNGGU · MANUAL'),
              ],
            ],
          ),
        ),
        if (tombol)
          for (final t in _tombolAnalisa(kode)) ...[
            const SizedBox(width: 9),
            t,
          ],
      ],
    );
  }
}

class _BelumAda extends ConsumerWidget {
  const _BelumAda({required this.nama});

  final String nama;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sample = ref.watch(appConfigProvider).mode == ModeData.sample;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const ZyTag(ZyTagVarian.kosong, label: 'BELUM ADA ANALISA'),
          const SizedBox(height: 8),
          // Kalimat "Analisa otomatis juga memakai berita...": PUTUSAN
          // Ikhsan 16 Des 2026.
          Text(
            sample
                ? 'Belum pernah ada analisa swing untuk $nama. Tekan "Salin '
                      'permintaan" di bagian atas panel, lalu pakai '
                      '"Simulasikan hasil masuk" untuk melihat tampilan hasil '
                      '(data contoh).'
                : 'Belum pernah ada analisa swing untuk $nama. Datanya sudah '
                      'ada di zyStock, jadi bisa diminta lewat "Analisa dengan '
                      'Claude" (otomatis di laptop ini) atau "Salin '
                      'permintaan" (manual) di bagian atas panel; analisa '
                      'memakai teknikal dan ML, dan broker bila ada. Analisa '
                      'otomatis juga memakai berita sebagai konteks bila ada.',
            textAlign: TextAlign.center,
            style: ZyText.isiTabel.copyWith(color: ZyColors.dim, height: 1.55),
          ),
        ],
      ),
    );
  }
}

/// Isi satu hasil analisa: kartu keputusan (bias, keyakinan, level, R:R),
/// peringatan umur, chart 45 hari, dasar argumen per sumber, dan "Batal bila".
/// Level yang tidak lengkap ditulis "-" dan tidak dilengkapi sendiri.
class HasilAnalisa extends ConsumerWidget {
  /// Membuat tampilan untuk [analisa].
  const HasilAnalisa({required this.analisa, super.key});

  /// Analisa yang ditampilkan.
  final SwingAnalisa analisa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final level = levelEfektif(ref.watch(levelDisesuaikanProvider), analisa);
    final bar = ref.watch(barUtamaProvider(analisa.ticker)).value;
    final umur = bar == null || bar.isEmpty
        ? null
        : hitungUmurAnalisa(
            tanggalAnalisa: analisa.tanggal,
            bar: [
              for (final b in bar)
                if (b.close != null) (tanggal: b.tradeDate, close: b.close!),
            ],
          );
    final peringatan = pesanUmurAnalisa(umur);
    final lihatStatus = ref.watch(statusAnalisaSwingProvider(analisa.id));
    // DD78. Urutan: status, sel rencana, chart, alasan, "Batal bila".
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ..._banner(lihatStatus, analisa, umur, peringatan),
        if (analisa.saran != null)
          KartuLevel(key: ValueKey(analisa.kunci), analisa: analisa)
        else ...[
          BarisLevelKosong(analisa: analisa),
          const _KotakPeringatan(
            teks: 'Level belum lengkap, R:R tidak dihitung.',
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
          child: ChartSwing(
            kode: analisa.ticker,
            level: level,
            tanggalAnalisa: analisa.tanggal,
          ),
        ),
        _DasarArgumen(argumen: analisa.argumen),
        _KotakBatal(
          syarat: analisa.syaratBatal,
          ruleVersion: analisa.ruleVersion,
        ),
      ],
    );
  }
}

/// Banner di bawah kartu level (sebagai daftar, kosong bila tidak ada).
/// - ada baris status: [_BarisStatus] (tag + rincian + kalimat harga);
/// - status gagal dibaca: baris galat, lalu banner umur lama bila ada;
/// - memuat atau belum dievaluasi: banner umur lama, tidak berubah.
List<Widget> _banner(
  LihatStatusSwing lihat,
  SwingAnalisa analisa,
  UmurAnalisa? umur,
  String? peringatan,
) {
  final lama = peringatan == null
      ? const <Widget>[]
      : [_KotakPeringatan(teks: peringatan)];
  return switch (lihat) {
    StatusSwingAda(:final status) => [
      _BarisStatus(
        tag: TagStatusSentuh(status.status),
        status: status.status,
        perlu: status.perluKeputusan,
        teks: [
          kalimatRincianStatus(
            status: status.status,
            entryTanggal: status.entryTanggal,
            tp1Tanggal: status.tp1Tanggal,
            tp2Tanggal: status.tp2Tanggal,
            slTanggal: status.slTanggal,
            batalTanggal: status.batalTanggal,
            gapTanggal: status.gapTanggal,
            gapKeterangan: status.gapKeterangan,
            levelBatal: analisa.levelBatal,
            catatan: status.catatan,
          ),
          ?kalimatHargaSejakAnalisa(umur),
        ].join(' '),
      ),
      if (status.keputusan case final k?)
        _BarisStatus(
          tag: TagKeputusanSwing(k),
          status: status.status,
          perlu: status.perluKeputusan,
          judul: 'Keputusan ${k.label.nama}',
          teks: kalimatKeputusan(k),
        ),
    ],
    StatusSwingGalat() => [
      const _BarisStatus(
        tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        status: null,
        teks: 'Status sentuhan tidak bisa dibaca saat ini.',
      ),
      ...lama,
    ],
    StatusSwingMemuat() || StatusSwingBelum() => lama,
  };
}

/// Satu baris status sentuhan: tag, satu kalimat rincian, dan kalimat harga.
/// Status yang menuntut keputusan memakai kotak kuning seperti banner umur;
/// ENTRY, MENUNGGU, dan galat memakai kotak netral. [status] null berarti
/// galat membaca.
class _BarisStatus extends StatelessWidget {
  const _BarisStatus({
    required this.tag,
    required this.status,
    required this.teks,
    this.perlu = false,
    this.judul,
  });

  final Widget tag;
  final StatusSentuh? status;

  /// Masih menuntut keputusan (kotak kuning).
  final bool perlu;

  /// Pengganti "Status ..." untuk pembaca layar.
  final String? judul;
  final String teks;

  @override
  Widget build(BuildContext context) {
    final kuning = perlu;
    return Semantics(
      container: true,
      label:
          '${kuning ? 'Perlu keputusan. ' : ''}'
          '${judul ?? (status == null ? 'Status gagal dibaca' : 'Status ${status!.nama}')}'
          '. $teks',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 9, 14, 9),
        decoration: BoxDecoration(
          color: kuning ? ZyColors.statusSwingLatar : ZyColors.bg1,
          border: const Border(bottom: BorderSide(color: ZyColors.line)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsets.only(top: 1), child: tag),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                teks,
                style: ZyText.isiTabelRapat.copyWith(
                  color: kuning ? ZyColors.warnBoxText : ZyColors.text,
                  fontSize: 12.5,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kotak amber satu kalimat (peringatan umur analisa, level belum lengkap).
class _KotakPeringatan extends StatelessWidget {
  const _KotakPeringatan({required this.teks});

  final String teks;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Peringatan. $teks',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: const BoxDecoration(
          color: ZyColors.warnBoxBg,
          border: Border(bottom: BorderSide(color: ZyColors.line)),
        ),
        child: Text(
          teks,
          style: ZyText.isiTabelRapat.copyWith(
            color: ZyColors.warnBoxText,
            fontSize: 11,
            height: 1.45,
          ),
        ),
      ),
    );
  }
}

/// Lebar kolom tag sumber di bagian alasan (kanvas 07).
const double _lebarTagSumber = 118;

final TextStyle _gayaAlasan = ZyText.isiTabel.copyWith(
  fontSize: 12,
  height: 1.45,
  color: ZyColors.textBright,
);

/// Satu baris alasan: tag sumber di kiri, teks di kanan.
class _BarisAlasan extends StatelessWidget {
  const _BarisAlasan({
    required this.varian,
    required this.tag,
    required this.isi,
    this.garis = true,
  });

  final ZyTagVarian varian;
  final String tag;
  final Widget isi;

  /// Garis bawah pemisah.
  final bool garis;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14),
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: garis
            ? const Border(bottom: BorderSide(color: ZyColors.rowLine))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: _lebarTagSumber,
            child: Align(
              alignment: Alignment.topLeft,
              child: ZyTag(varian, label: tag),
            ),
          ),
          Expanded(child: isi),
        ],
      ),
    );
  }
}

/// DD78. "Kenapa Claude memilih rencana ini": Teknikal, ML, dan Broker (atau
/// Konteks bila tidak ada argumen broker). Tanpa argumen sama sekali "-".
class _DasarArgumen extends StatelessWidget {
  const _DasarArgumen({required this.argumen});

  final List<ArgumenSwing> argumen;

  @override
  Widget build(BuildContext context) {
    List<String> teks(Set<SumberArgumen> sumber) => [
      for (final a in argumen)
        if (sumber.contains(a.sumber)) a.teks,
    ];
    Widget baris(ZyTagVarian v, String tag, List<String> isi) => _BarisAlasan(
      varian: v,
      tag: tag,
      isi: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isi.isEmpty)
            Text(teksKosong, style: _gayaAlasan)
          else
            for (final t in isi) Text(t, style: _gayaAlasan),
        ],
      ),
    );
    final adaBroker = argumen.any((a) => a.sumber == SumberArgumen.broker);
    final adaKonteks = argumen.any((a) => a.sumber == SumberArgumen.konteks);
    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: ZyColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 12, 14, 4),
            child: Text(
              'Kenapa Claude memilih rencana ini',
              style: ZyText.judulPanel,
            ),
          ),
          if (argumen.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
              child: Text(teksKosong, style: _gayaAlasan),
            )
          else ...[
            baris(
              ZyTagVarian.kandidat,
              'Teknikal',
              teks({SumberArgumen.teknikal}),
            ),
            baris(ZyTagVarian.ml, 'ML', teks({SumberArgumen.ml})),
            baris(
              ZyTagVarian.sebagian,
              !adaBroker && adaKonteks ? 'Konteks' : 'Broker',
              teks({SumberArgumen.broker, SumberArgumen.konteks}),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Batal bila": butir syarat batal dan keterangan "Skenario, bukan saran
/// investasi...".
class _KotakBatal extends StatelessWidget {
  const _KotakBatal({required this.syarat, required this.ruleVersion});

  final String? syarat;

  /// `rule_version` analisa, untuk memilih keterangan data yang dipakai.
  final String? ruleVersion;

  @override
  Widget build(BuildContext context) {
    final daftar = butirSyaratBatal(syarat);
    return _BarisAlasan(
      varian: ZyTagVarian.basi,
      tag: 'Batal bila',
      garis: false,
      isi: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (daftar.isEmpty)
            Text(teksKosong, style: _gayaAlasan)
          else
            for (final b in daftar)
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: '✕ ',
                      style: TextStyle(color: ZyColors.tagNegFg),
                    ),
                    TextSpan(text: b),
                  ],
                ),
                style: _gayaAlasan,
              ),
          const SizedBox(height: 6),
          Text(
            keteranganHasilUntuk(ruleVersion),
            style: ZyText.catatan.copyWith(height: 1.45),
          ),
        ],
      ),
    );
  }
}
