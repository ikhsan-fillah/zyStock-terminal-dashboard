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
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';
import '../orbit/penanda_orbit.dart';
import '../utama/data_utama.dart';
import 'analisa_b/analisa_b_notifier.dart';
import 'analisa_b/keadaan_analisa_b.dart';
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
const double lebarTombolDiHeader = 660;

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
        tinggiJudul: ZyPanel.tinggiJudulLaman,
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

    Widget isiAnalisa() => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: terbaru.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Memuat analisa…', style: ZyText.catatan),
        ),
        error: (_, _) => const ZyEmptyState(
          judul: 'Analisa gagal dibaca',
          penjelasan: 'Riwayat analisa swing tidak bisa dibaca saat ini.',
          status: FreshnessStatus.kosong,
          tag: ZyTag(ZyTagVarian.gagal, label: 'GAGAL DIBACA'),
        ),
        data: (a) =>
            a == null ? _BelumAda(nama: nama) : HasilAnalisa(analisa: a),
      ),
    );

    List<Widget> isiBiasa() => [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: PemeriksaanData(kode: kode),
      ),
      const Divider(height: 1, thickness: 1, color: ZyColors.line),
      isiAnalisa(),
    ];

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
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: HasilAnalisa(analisa: ada),
          )
        else
          ...isiBiasa(),
      ],
      _ => isiBiasa(),
    };

    return LayoutBuilder(
      builder: (context, batas) {
        final tombolDiHeader = batas.maxWidth >= lebarTombolDiHeader;
        return ZyPanel(
          tinggiJudul: ZyPanel.tinggiJudulLaman,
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
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: PenandaOrbitLabel(kode: kode),
    );
  }
}

/// Tombol header untuk jendela sempit: baris pertama isi panel.
class _BarisTombol extends ConsumerWidget {
  const _BarisTombol({required this.kode});

  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 6,
        runSpacing: 6,
        children: [TombolAnalisaClaude(kode: kode)],
      ),
    );
  }
}

/// Header panel: "ANALISA", kode, tag MENUNGGU · MANUAL (bila permintaan sudah
/// disalin), lalu di kanan "Analisa 14 Nov 2026" dan "Analisa dengan Claude".
/// Tanggal boleh terpotong di jendela sempit. Bila [tombol] false, tombol ada
/// di isi. "Analisa naik tinggi" ada di kartu tetap di atas kolom (bukan di
/// header ini), supaya tetap terlihat saat IHSG terpilih.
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
        const Text('Analisa', style: ZyText.judulPanel),
        const SizedBox(width: 8),
        Text(
          nama,
          style: ZyText.isiTabelAngka.copyWith(
            color: ZyColors.accent,
            fontSize: 11,
          ),
        ),
        if (menunggu) ...[
          const SizedBox(width: 8),
          const ZyTag(ZyTagVarian.sebagian, label: 'MENUNGGU · MANUAL'),
        ],
        // Satu Expanded yang meratakan tanggal ke kanan, supaya tanggal dan
        // tombol rapat di pojok kanan (Spacer + Flexible membagi sisa ruang
        // dan membuat tanggal bergeser ke tengah).
        Expanded(
          child: a == null
              ? const SizedBox.shrink()
              : Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Analisa ${formatTanggal(a.tanggal)}',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: ZyText.catatan.copyWith(color: ZyColors.mute),
                  ),
                ),
        ),
        if (tombol) ...[
          const SizedBox(width: 6),
          TombolAnalisaClaude(kode: kode),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (analisa.saran != null)
          KartuLevel(key: ValueKey(analisa.kunci), analisa: analisa)
        else
          BarisLevelKosong(analisa: analisa),
        if (analisa.saran == null) ...[
          const SizedBox(height: 10),
          const _KotakPeringatan(
            teks: 'Level belum lengkap, R:R tidak dihitung.',
          ),
        ],
        // Satu baris status sentuhan menggantikan banner umur bila ada baris
        // status; tanpa baris status banner lama tidak berubah.
        ..._banner(lihatStatus, analisa, umur, peringatan),
        const SizedBox(height: 10),
        ChartSwing(
          kode: analisa.ticker,
          level: level,
          tanggalAnalisa: analisa.tanggal,
        ),
        const SizedBox(height: 10),
        _DasarArgumen(argumen: analisa.argumen),
        const SizedBox(height: 10),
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
  const celah = SizedBox(height: 10);
  final lama = peringatan == null
      ? const <Widget>[]
      : [celah, _KotakPeringatan(teks: peringatan)];
  return switch (lihat) {
    StatusSwingAda(:final status) => [
      celah,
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
      if (status.keputusan case final k?) ...[
        const SizedBox(height: 6),
        _BarisStatus(
          tag: TagKeputusanSwing(k),
          status: status.status,
          perlu: status.perluKeputusan,
          judul: 'Keputusan ${k.label.nama}',
          teks: kalimatKeputusan(k),
        ),
      ],
    ],
    StatusSwingGalat() => [
      celah,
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: kuning ? ZyColors.warnBoxBg : ZyColors.bg1,
          border: Border.all(
            color: kuning ? ZyColors.warnBoxLine : ZyColors.line,
          ),
          borderRadius: BorderRadius.circular(3),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: const EdgeInsets.only(top: 1), child: tag),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                teks,
                style: ZyText.isiTabelRapat.copyWith(
                  color: kuning ? ZyColors.warnBoxText : ZyColors.text,
                  fontSize: 11,
                  height: 1.45,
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
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: ZyColors.warnBoxBg,
          border: Border.all(color: ZyColors.warnBoxLine),
          borderRadius: BorderRadius.circular(3),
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

/// Judul kecil kapital di dalam panel ("DASAR ARGUMEN").
class _JudulKecil extends StatelessWidget {
  const _JudulKecil(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) => Text(
    teks.toUpperCase(),
    style: const TextStyle(
      fontFamily: ZyText.sans,
      fontFamilyFallback: ZyText.cadangan,
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.63,
      color: ZyColors.dim,
    ),
  );
}

/// "Dasar argumen": tiga kartu kolom seperti kanvas (TEKNIKAL, ML, BROKER ·
/// KONTEKS); bertumpuk bila sempit. Tanpa argumen sama sekali ditulis "-".
class _DasarArgumen extends StatelessWidget {
  const _DasarArgumen({required this.argumen});

  final List<ArgumenSwing> argumen;

  @override
  Widget build(BuildContext context) {
    List<String> teks(Set<SumberArgumen> sumber) => [
      for (final a in argumen)
        if (sumber.contains(a.sumber)) a.teks,
    ];
    final kartu = [
      _KartuArgumen(
        judul: 'TEKNIKAL',
        varian: ZyTagVarian.kandidat,
        baris: teks({SumberArgumen.teknikal}),
      ),
      _KartuArgumen(
        judul: 'ML',
        varian: ZyTagVarian.ml,
        baris: teks({SumberArgumen.ml}),
      ),
      _KartuArgumen(
        judul: 'BROKER · KONTEKS',
        varian: ZyTagVarian.sebagian,
        baris: teks({SumberArgumen.broker, SumberArgumen.konteks}),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _JudulKecil('Dasar argumen'),
        const SizedBox(height: 6),
        if (argumen.isEmpty)
          const Text(teksKosong, style: ZyText.isiTabel)
        else
          LayoutBuilder(
            builder: (context, c) {
              if (c.maxWidth < 560) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < kartu.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      kartu[i],
                    ],
                  ],
                );
              }
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < kartu.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(child: kartu[i]),
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

/// Satu kartu argumen: tag sumber lalu teks per baris; "-" bila kosong.
class _KartuArgumen extends StatelessWidget {
  const _KartuArgumen({
    required this.judul,
    required this.varian,
    required this.baris,
  });

  final String judul;
  final ZyTagVarian varian;
  final List<String> baris;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: ZyColors.bg1,
        border: Border.all(color: ZyColors.line),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ZyTag(varian, label: judul),
          const SizedBox(height: 6),
          if (baris.isEmpty)
            const Text(teksKosong, style: ZyText.isiTabelRapat)
          else
            for (final b in baris)
              Text(
                b,
                style: ZyText.isiTabelRapat.copyWith(
                  color: ZyColors.textBright,
                  fontSize: 11,
                  height: 1.5,
                ),
              ),
        ],
      ),
    );
  }
}

/// Kotak "Batal bila" (merah gelap) berisi butir syarat batal dan keterangan
/// "Skenario, bukan saran investasi...".
class _KotakBatal extends StatelessWidget {
  const _KotakBatal({required this.syarat, required this.ruleVersion});

  final String? syarat;

  /// `rule_version` analisa, untuk memilih keterangan data yang dipakai.
  final String? ruleVersion;

  @override
  Widget build(BuildContext context) {
    final daftar = butirSyaratBatal(syarat);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: ZyColors.batalBg,
        border: Border.all(color: ZyColors.batalGaris),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ZyTag(ZyTagVarian.basi, label: 'BATAL BILA'),
          const SizedBox(height: 6),
          if (daftar.isEmpty)
            const Text(teksKosong, style: ZyText.isiTabelRapat)
          else
            for (final b in daftar)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 1.5),
                child: Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(
                        text: '• ',
                        style: TextStyle(color: ZyColors.down),
                      ),
                      TextSpan(text: b),
                    ],
                  ),
                  style: ZyText.isiTabelRapat.copyWith(
                    color: ZyColors.batalTeks,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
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
