/// Tampilan analisa swing otomatis versi B di panel Analisa (artboard 3d
/// "Analisa otomatis Claude di laptop"): tombol lavender, catatan, banner
/// saham lain, serta keadaan berjalan, selesai, gagal, dan ditolak. Dialog
/// konfirmasi ada di `dialog_konfirmasi_b.dart`.
///
/// PERLU DICEK: teks yang tidak ada di artboard 3d (keadaan ditolak, banner
/// saham lain, catatan tombol mati, galat simpan) buatan sendiri.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bersama/saham_terpilih.dart';
import '../../../core/format/format_angka.dart';
import '../../../core/format/format_tanggal.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../core/swing/analisa_b/konstanta_analisa_b.dart';
import '../../../core/swing/analisa_b/penyebab_gagal.dart';
import '../../../core/swing/istilah_swing.dart';
import '../../../data/analisa_b/providers_penjalan_claude.dart';
import '../../../data/models/swing_analisa.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_tag.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../data_swing.dart';
import '../format_swing.dart';
import '../kartu_level.dart';
import '../panel_minta_analisa.dart';
import 'analisa_b_notifier.dart';
import 'format_analisa_b.dart';
import 'keadaan_analisa_b.dart';

/// Aksi "Buka pengaturan" untuk kegagalan "claude tidak ditemukan". Null =
/// belum ada pengaturan, jadi tombolnya tidak ditampilkan. Tahap cangkang
/// (pengaturan path claude.exe) boleh menimpanya dengan `overrideWithValue`.
final bukaPengaturanClaudeProvider = Provider<void Function(BuildContext)?>(
  (ref) => null,
);

/// Tombol lavender "Analisa dengan Claude" untuk [kode]. Mati selama ada
/// analisa berjalan (G4) dan saat batas harian penuh (G5); alasannya ditulis
/// di panel ([CatatanAnalisaB], banner, atau tampilan berjalan).
class TombolAnalisaClaude extends ConsumerWidget {
  /// Membuat tombol.
  const TombolAnalisaClaude({
    required this.kode,
    this.setelahAjukan,
    this.tinggi,
    super.key,
  });

  /// Kode saham (bukan indeks).
  final String kode;

  /// Dipanggil sesudah permintaan diajukan, mis. berpindah ke halaman tempat
  /// konfirmasinya tampil.
  final VoidCallback? setelahAjukan;

  /// Tinggi khusus (kepala panel Analisa: 28).
  final double? tinggi;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keadaan = ref.watch(analisaBProvider);
    final terpakai = ref.watch(terpakaiAnalisaBHariIniProvider);
    // G4: satu analisa untuk seluruh app (Notifier juga menolak klik ganda).
    final berjalan = keadaan is AnalisaBBerjalan;
    // G5: batas harian penuh.
    final penuh = terpakai != null && terpakai >= batasHarianAnalisaB;
    final gagal =
        keadaan is AnalisaBGagal &&
        keadaan.ticker == kode &&
        keadaan.tanpaHasil != GagalTanpaHasilB.dataKurang;
    final label = berjalan
        ? 'Sedang berjalan…'
        : (gagal ? 'Coba lagi dengan Claude' : 'Analisa dengan Claude');
    return ZyButton(
      label: label,
      varian: ZyButtonVarian.claude,
      kecil: true,
      tinggi: tinggi,
      semanticLabel: berjalan
          ? 'Analisa dengan Claude mati: analisa lain sedang berjalan'
          : penuh
          ? 'Analisa dengan Claude mati: batas harian penuh'
          : '$label untuk $kode di laptop ini',
      onPressed: berjalan || penuh
          ? null
          : () {
              ref.read(analisaBProvider.notifier).ajukan(kode);
              setelahAjukan?.call();
            },
    );
  }
}

/// Catatan di atas isi panel: peringatan kunci API di Windows (G7) dan alasan
/// tombol mati karena batas harian (G5).
class CatatanAnalisaB extends ConsumerWidget {
  /// Membuat catatan untuk [kode].
  const CatatanAnalisaB({required this.kode, super.key});

  /// Kode saham terpilih.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keadaan = ref.watch(analisaBProvider);
    final terpakai = ref.watch(terpakaiAnalisaBHariIniProvider);
    final kunci = ref.watch(peringatanEnvTerlarangProvider);
    final penuh = terpakai != null && terpakai >= batasHarianAnalisaB;
    // Tampilan keadaan untuk saham ini sudah menjelaskan sendiri.
    if (keadaan is! AnalisaBSiap && tickerAnalisaB(keadaan) == kode) {
      return const SizedBox.shrink();
    }
    if (!kunci && !penuh) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (kunci)
            // G7: peringatan bila variabel kunci API ada di Windows.
            _KotakWarn(tag: 'DITAHAN', teks: PenyebabGagal.kunci.rincian),
          if (kunci && penuh) const SizedBox(height: 6),
          if (penuh)
            _KotakWarn(
              tag: 'KUOTA PENUH',
              teks:
                  'Tombol Analisa dengan Claude mati: $terpakai dari '
                  '$batasHarianAnalisaB analisa hari ini (WIB) sudah terpakai. '
                  'Salin permintaan tetap bisa dipakai.',
            ),
        ],
      ),
    );
  }
}

/// Pemberitahuan analisa saham LAIN (berjalan, selesai, gagal, atau ditolak)
/// supaya tidak hilang saat saham terpilih diganti. [kode] null = IHSG.
class BannerAnalisaB extends ConsumerWidget {
  /// Membuat banner.
  const BannerAnalisaB({required this.kode, super.key});

  /// Kode saham yang sedang ditampilkan.
  final String? kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keadaan = ref.watch(analisaBProvider);
    final lain = tickerAnalisaB(keadaan);
    if (lain == null || lain == kode || keadaan is AnalisaBKonfirmasi) {
      return const SizedBox.shrink();
    }
    final nama = labelKode(lain);
    final (tag, teks) = switch (keadaan) {
      AnalisaBBerjalan(:final detik) => (
        const ZyTag(ZyTagVarian.ml, label: '◐ BERJALAN'),
        'Analisa $nama sedang berjalan (${teksJamAnalisa(detik)}). Tombol '
            'Analisa dengan Claude mati: hanya satu analisa dalam satu waktu.',
      ),
      AnalisaBSelesai() => (
        const ZyTag(ZyTagVarian.segar, label: '✓ TERSIMPAN'),
        'Analisa $nama selesai dan tersimpan.',
      ),
      // G16: baris mungkin sudah tersimpan, jadi tidak disebut gagal.
      AnalisaBGagal(mungkinTersimpan: true) => (
        const ZyTag(ZyTagVarian.sebagian, label: 'PERLU DICEK'),
        'Analisa $nama belum pasti tersimpan. Periksa daftar analisa.',
      ),
      AnalisaBGagal() => (
        const ZyTag(ZyTagVarian.gagal, label: '✕ GAGAL'),
        'Analisa $nama gagal.',
      ),
      _ => (
        const ZyTag(ZyTagVarian.info, label: 'DITOLAK'),
        'Analisa $nama tidak dijalankan atau tidak disimpan.',
      ),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: _Kotak(
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            tag,
            Text(teks, style: ZyText.isiTabelRapat),
            ZyButton(
              label: 'Lihat $nama',
              kecil: true,
              onPressed: () =>
                  ref.read(sahamTerpilihProvider.notifier).pilih(lain),
            ),
            if (keadaan is! AnalisaBBerjalan)
              ZyButton(
                label: 'Tutup',
                kecil: true,
                onPressed: () => ref.read(analisaBProvider.notifier).tutup(),
              ),
          ],
        ),
      ),
    );
  }
}

/// Keadaan berjalan: empat tahap, waktu berjalan, dan tombol Batal.
class TampilanBerjalanB extends ConsumerWidget {
  /// Membuat tampilan.
  const TampilanBerjalanB({required this.keadaan, super.key});

  /// Keadaan berjalan.
  final AnalisaBBerjalan keadaan;

  static const Map<TahapAnalisaB, String> _rincian = {
    TahapAnalisaB.ambilData:
        'Sesi login, harga, indikator, skor ML, dan broker dibaca dari '
        'Supabase.',
    TahapAnalisaB.analisa:
        'Claude Code berjalan di laptop ini dengan prosedur analisa swing.',
    TahapAnalisaB.periksa: 'Tick IDX, urutan SL, zona, TP, keyakinan, arah.',
    TahapAnalisaB.simpan:
        'Baris baru di tabel analisa swing, analisa lama ditautkan.',
  };

  /// Lebar terkecil agar kotak waktu berada di samping daftar tahap.
  static const double _lebarBerdampingan = 520;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nama = labelKode(keadaan.ticker);
    final tahap = _Kotak(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final t in TahapAnalisaB.values)
            _BarisTahap(
              tahap: t,
              rincian: _rincian[t]!,
              sekarang: keadaan.tahap,
            ),
        ],
      ),
    );
    final batas = batasWaktuAnalisaB.inSeconds;
    final waktu = _Kotak(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _JudulBagian('Waktu berjalan'),
          const SizedBox(height: 6),
          Text(
            teksJamAnalisa(keadaan.detik),
            style: ZyText.isiTabelAngka.copyWith(
              color: ZyColors.textBright,
              fontSize: 26,
            ),
          ),
          const SizedBox(height: 6),
          Semantics(
            label:
                '${keadaan.detik} detik dari batas '
                '${batasWaktuAnalisaB.inMinutes} menit',
            child: Container(
              height: 6,
              color: ZyColors.line,
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: (keadaan.detik / batas).clamp(0.0, 1.0),
                heightFactor: 1,
                child: const ColoredBox(color: ZyColors.ml),
              ),
            ),
          ),
          const SizedBox(height: 6),
          // G11: batas waktu dari konstanta.
          Text(
            'Batas ${teksJamAnalisa(batas)}. Bar ini menunjukkan waktu, bukan '
            'kemajuan analisa. Uji 15 Des: 21 sampai 25 detik per analisa.',
            style: ZyText.catatan,
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const ZyTag(ZyTagVarian.ml, label: '◐ BERJALAN'),
              Text(
                keadaan.membatalkan
                    ? 'Membatalkan analisa $nama, menunggu proses berhenti…'
                    : 'Claude sedang menganalisa $nama di laptop ini',
                style: ZyText.isiTabel.copyWith(
                  color: ZyColors.textBright,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, c) => c.maxWidth >= _lebarBerdampingan
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: tahap),
                      const SizedBox(width: 10),
                      SizedBox(width: 220, child: waktu),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [tahap, const SizedBox(height: 10), waktu],
                  ),
          ),
          const SizedBox(height: 10),
          const _KotakWarn(
            tag: 'PENTING',
            teks:
                'Biarkan app tetap terbuka. Menutup app, keluar akun, atau '
                'mematikan laptop menghentikan analisa, dan tidak ada yang '
                'tersimpan.',
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            // G12: tombol batal membunuh proses; hasilnya tidak disimpan.
            child: ZyButton(
              label: 'Batal',
              semanticLabel: 'Batal analisa $nama',
              onPressed: keadaan.membatalkan
                  ? null
                  : () => ref.read(analisaBProvider.notifier).batal(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Satu tahap: ikon bentuk (✓ selesai, ◐ berjalan, ○ menunggu), nama, dan
/// kata keadaannya, jadi tidak hanya warna.
class _BarisTahap extends StatelessWidget {
  const _BarisTahap({
    required this.tahap,
    required this.rincian,
    required this.sekarang,
  });

  final TahapAnalisaB tahap;
  final String rincian;
  final TahapAnalisaB sekarang;

  @override
  Widget build(BuildContext context) {
    final (ikon, warna, kata) = tahap.index < sekarang.index
        ? ('✓', ZyColors.up, 'selesai')
        : tahap == sekarang
        ? ('◐', ZyColors.ml, 'berjalan')
        : ('○', ZyColors.mute, 'menunggu');
    return Semantics(
      container: true,
      label: 'Tahap ${tahap.nomor} ${tahap.label}: $kata',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 22,
              child: Text(
                ikon,
                style: ZyText.isiTabelAngka.copyWith(color: warna),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tahap.label,
                    style: ZyText.isiTabel.copyWith(
                      color: tahap.index > sekarang.index
                          ? ZyColors.dim
                          : ZyColors.textBright,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(rincian, style: ZyText.catatan),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(kata, style: ZyText.catatan.copyWith(color: warna)),
          ],
        ),
      ),
    );
  }
}

/// Keadaan selesai: perbandingan analisa lama dan baru (baris baru dibaca
/// ulang dari Supabase, G16), lama proses, dan versi aturan.
class TampilanSelesaiB extends ConsumerWidget {
  /// Membuat tampilan.
  const TampilanSelesaiB({required this.keadaan, super.key});

  /// Keadaan selesai.
  final AnalisaBSelesai keadaan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lama = keadaan.lama;
    final baru = keadaan.baru;
    final nama = labelKode(keadaan.ticker);
    final butir = [
      'Harga mengikuti tick IDX',
      'SL < zona entry < TP1 < TP2',
      'Keyakinan 1 sampai 5',
      'Arah dan sumber argumen sah',
      if (baru.menggantikanId != null) 'Analisa lama ditautkan',
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: ZyColors.suksesLatar,
              border: Border.all(color: ZyColors.suksesGaris),
              borderRadius: BorderRadius.circular(3),
            ),
            child: Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const ZyTag(ZyTagVarian.segar, label: '✓ TERSIMPAN'),
                Text(
                  'Analisa baru $nama tersimpan · '
                  '${teksLamaAnalisa(keadaan.durasi)}',
                  style: ZyText.isiTabel,
                ),
                Text(
                  'Versi aturan: ${baru.ruleVersion ?? teksKosong}',
                  style: ZyText.catatan,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const _JudulBagian('Analisa lama dan baru'),
          const SizedBox(height: 6),
          _TabelBanding(lama: lama, baru: baru),
          if (lama == null) ...[
            const SizedBox(height: 4),
            Text(
              baru.menggantikanId == null
                  ? 'Belum pernah ada analisa $nama sebelumnya.'
                  : 'Analisa lama tidak terbaca di daftar.',
              style: ZyText.catatan,
            ),
          ],
          const SizedBox(height: 10),
          const _JudulBagian('Pemeriksaan sebelum disimpan'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final b in butir)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: ZyColors.line),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text('✓ $b', style: ZyText.isiTabelRapat),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ZyButton(
                label: 'Lihat analisa baru',
                varian: ZyButtonVarian.utama,
                onPressed: () => ref.read(analisaBProvider.notifier).tutup(),
              ),
              ZyButton(
                label: 'Tutup',
                onPressed: () => ref.read(analisaBProvider.notifier).tutup(),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text('Skenario, bukan saran investasi.', style: ZyText.catatan),
        ],
      ),
    );
  }
}

class _TabelBanding extends StatelessWidget {
  const _TabelBanding({required this.lama, required this.baru});

  final SwingAnalisa? lama;
  final SwingAnalisa baru;

  static String _arah(ArahSwing? a) =>
      a == null ? teksKosong : '${a.simbol} ${a.label}';

  static String _zona(SwingAnalisa? a) =>
      a == null || (a.zonaBawah == null && a.zonaAtas == null)
      ? teksKosong
      : '${teksLevel(a.zonaBawah)}–${teksLevel(a.zonaAtas)}';

  static String _rr(SwingAnalisa? a) {
    final s = a?.saran;
    return s == null ? teksKosong : teksRR(s.rr);
  }

  static String _keyakinan(int? k) =>
      k == null ? teksKosong : '$k/$jumlahTingkatKeyakinan';

  static String _perubahanArah(ArahSwing? a, ArahSwing? b) =>
      a == null || b == null ? teksKosong : (a == b ? 'sama' : 'berubah');

  @override
  Widget build(BuildContext context) {
    final l = lama;
    final baris = <(String, String, String, Color, String)>[
      (
        'Arah',
        _arah(l?.arah),
        _arah(baru.arah),
        warnaArah(baru.arah),
        _perubahanArah(l?.arah, baru.arah),
      ),
      (
        'Zona entry',
        _zona(l),
        _zona(baru),
        ZyColors.accent,
        teksSelisihZona(
          lamaBawah: l?.zonaBawah,
          lamaAtas: l?.zonaAtas,
          baruBawah: baru.zonaBawah,
          baruAtas: baru.zonaAtas,
        ),
      ),
      (
        'Stop loss',
        teksLevel(l?.sl),
        teksLevel(baru.sl),
        ZyColors.down,
        teksSelisihAnalisa(l?.sl, baru.sl),
      ),
      (
        'TP 1',
        teksLevel(l?.tp1),
        teksLevel(baru.tp1),
        ZyColors.up,
        teksSelisihAnalisa(l?.tp1, baru.tp1),
      ),
      (
        'TP 2',
        teksLevel(l?.tp2),
        teksLevel(baru.tp2),
        ZyColors.up,
        teksSelisihAnalisa(l?.tp2, baru.tp2),
      ),
      ('R : R (TP1 / TP2)', _rr(l), _rr(baru), ZyColors.textBright, teksKosong),
      (
        'Keyakinan',
        _keyakinan(l?.keyakinan),
        _keyakinan(baru.keyakinan),
        ZyColors.textBright,
        teksSelisihAnalisa(l?.keyakinan, baru.keyakinan),
      ),
    ];
    Widget sel(String teks, TextStyle gaya) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: Text(teks, style: gaya),
    );
    final kepala = ZyText.catatan.copyWith(color: ZyColors.mute);
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: ZyColors.lineControl),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(1.2),
          1: FlexColumnWidth(1.2),
          2: FlexColumnWidth(1.2),
          3: FlexColumnWidth(),
        },
        border: const TableBorder(
          horizontalInside: BorderSide(color: ZyColors.line),
        ),
        children: [
          TableRow(
            decoration: const BoxDecoration(color: ZyColors.bg1),
            children: [
              sel('Bagian', kepala),
              sel('Lama · ${formatTanggal(l?.tanggal)}', kepala),
              sel('Baru · ${formatTanggal(baru.tanggal)}', kepala),
              sel('Perubahan', kepala),
            ],
          ),
          for (final (label, a, b, warna, d) in baris)
            TableRow(
              children: [
                sel(label, ZyText.catatan),
                sel(a, ZyText.isiTabelAngka),
                sel(b, ZyText.isiTabelAngka.copyWith(color: warna)),
                sel(d, ZyText.isiTabelAngka.copyWith(color: ZyColors.dim)),
              ],
            ),
        ],
      ),
    );
  }
}

/// Keadaan gagal: penyebab (tag teks dan judul), penjelasan, rincian teknis,
/// apa yang tersimpan, dan tindakan yang tersedia.
class TampilanGagalB extends ConsumerWidget {
  /// Membuat tampilan. [analisaTetap] = analisa terbaru yang tetap dipakai.
  const TampilanGagalB({
    required this.keadaan,
    required this.analisaTetap,
    super.key,
  });

  /// Keadaan gagal.
  final AnalisaBGagal keadaan;

  /// Analisa terbaru saham ini, bila ada.
  final SwingAnalisa? analisaTetap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final galat = keadaan.galatSimpan;
    // Baris pasti tidak ada bila belum sampai insert atau insert ditolak
    // database (42501). Galat simpan lain (mis. jaringan) tidak bisa
    // dipastikan.
    final mungkinTersimpan = keadaan.mungkinTersimpan;
    final tanpaHasil = keadaan.tanpaHasil;
    final (tag, judul, teks) = keadaan.sudahDikirim
        ? (
            'PERLU DICEK',
            'Analisa terkirim, belum terbaca ulang',
            'Muat ulang daftar analisa untuk memastikan hasilnya.',
          )
        : galat != null
        ? ('GAGAL SIMPAN', 'Hasil tidak tersimpan', galat.pesan)
        : tanpaHasil != null
        ? (tanpaHasil.tag, tanpaHasil.judul, tanpaHasil.penjelasan)
        : (
            tagPenyebabAnalisa(keadaan.penyebab),
            keadaan.penyebab.judul,
            keadaan.penyebab.rincian,
          );
    final tetap = analisaTetap;
    final tersimpan = mungkinTersimpan
        ? 'Belum pasti. Periksa daftar analisa.'
        : tetap == null
        ? 'Tidak ada.'
        : 'Tidak ada. Analisa ${formatTanggal(tetap.tanggal)} tetap dipakai.';
    final terpakai = ref.watch(terpakaiAnalisaBHariIniProvider);
    final penuh = terpakai != null && terpakai >= batasHarianAnalisaB;
    final bukaPengaturan = ref.watch(bukaPengaturanClaudeProvider);
    final n = ref.read(analisaBProvider.notifier);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: ZyColors.batalBg,
          border: Border.all(color: ZyColors.batalGaris),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ZyTag(ZyTagVarian.gagal, label: tag, ikon: '✕'),
                Text(
                  judul,
                  style: ZyText.isiTabel.copyWith(
                    color: ZyColors.textBright,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(teks, style: ZyText.isiTabel.copyWith(height: 1.55)),
            if (keadaan.rincian.isNotEmpty && keadaan.rincian != teks) ...[
              const SizedBox(height: 6),
              SelectableText(
                'Rincian: ${keadaan.rincian}',
                style: ZyText.catatan,
              ),
            ],
            const SizedBox(height: 8),
            // G5: analisa yang gagal tidak dihitung.
            _BarisKv(
              label: 'Kuota zyStock',
              nilai: mungkinTersimpan ? teksKosong : 'Tidak dihitung',
            ),
            _BarisKv(label: 'Yang tersimpan', nilai: tersimpan),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (mungkinTersimpan)
                  ZyButton(
                    label: 'Muat ulang daftar',
                    onPressed: () {
                      // G16: daftar dibaca ulang dari Supabase.
                      ref.invalidate(swingDasarProvider);
                      ref.invalidate(swingStatusDasarProvider);
                      n.tutup();
                    },
                  )
                else if (tanpaHasil != GagalTanpaHasilB.dataKurang)
                  ZyButton(
                    label: 'Coba lagi',
                    onPressed: penuh ? null : () => n.ajukan(keadaan.ticker),
                  ),
                if (keadaan.penyebab == PenyebabGagal.tidakada &&
                    bukaPengaturan != null)
                  ZyButton(
                    label: 'Buka pengaturan',
                    onPressed: () => bukaPengaturan(context),
                  ),
                TombolSalinSwing(
                  kode: keadaan.ticker,
                  varian: ZyButtonVarian.sekunder,
                  label: 'Salin permintaan (cara lama)',
                  sesudah: n.tutup,
                ),
                ZyButton(label: 'Tutup', onPressed: n.tutup),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Keadaan ditolak (bukan galat): sudah ada analisa (G3, 23505) atau batas
/// harian penuh (G5).
class TampilanDitolakB extends ConsumerWidget {
  /// Membuat tampilan.
  const TampilanDitolakB({required this.keadaan, super.key});

  /// Keadaan ditolak.
  final AnalisaBDitolak keadaan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nama = labelKode(keadaan.ticker);
    final (tag, teks) = switch (keadaan.alasan) {
      AlasanDitolakAnalisaB.sudahAda => (
        'SUDAH ADA',
        'Analisa otomatis $nama untuk data per '
            '${formatTanggal(keadaan.tanggalAcuan)} sudah ada, jadi tidak '
            'disimpan lagi dan tidak dihitung ke batas harian. '
            '${keadaan.analisaAda == null ? 'Barisnya belum terbaca di daftar.' : 'Analisa yang sudah ada ditampilkan di bawah.'}',
      ),
      AlasanDitolakAnalisaB.kuotaPenuh => (
        'KUOTA PENUH',
        'Batas harian habis: ${formatInt(keadaan.terpakaiHariIni)} dari '
            '${formatInt(keadaan.batas)} analisa otomatis sudah dibuat hari '
            'ini (WIB). Coba lagi besok. Salin permintaan tetap bisa dipakai.',
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: _Kotak(
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ZyTag(ZyTagVarian.info, label: tag),
            Text(teks, style: ZyText.isiTabel.copyWith(height: 1.5)),
            ZyButton(
              label: 'Tutup',
              kecil: true,
              onPressed: () => ref.read(analisaBProvider.notifier).tutup(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Kotak extends StatelessWidget {
  const _Kotak({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: ZyColors.bg0,
      border: Border.all(color: ZyColors.lineControl),
      borderRadius: BorderRadius.circular(4),
    ),
    child: child,
  );
}

class _KotakWarn extends StatelessWidget {
  const _KotakWarn({required this.tag, required this.teks});

  final String tag;
  final String teks;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: ZyColors.warnBoxBg,
      border: Border.all(color: ZyColors.warnBoxLine),
      borderRadius: BorderRadius.circular(3),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ZyTag(ZyTagVarian.sebagian, label: tag),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            teks,
            style: ZyText.catatan.copyWith(
              color: ZyColors.warnBoxText,
              height: 1.5,
            ),
          ),
        ),
      ],
    ),
  );
}

class _JudulBagian extends StatelessWidget {
  const _JudulBagian(this.teks);

  final String teks;

  @override
  Widget build(BuildContext context) =>
      Text(teks, style: ZyText.catatan.copyWith(fontWeight: FontWeight.w600));
}

class _BarisKv extends StatelessWidget {
  const _BarisKv({required this.label, required this.nilai});

  final String label;
  final String nilai;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 120, child: Text(label, style: ZyText.catatan)),
        Expanded(child: Text(nilai, style: ZyText.isiTabelRapat)),
      ],
    ),
  );
}
