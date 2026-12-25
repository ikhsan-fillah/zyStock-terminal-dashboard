/// H3: bagian "Jenuh bawah" di Detail HP (HU1, HU3, HJ1 sampai HJ8): Kondisi
/// sekarang dengan lantai support, Syarat, dan Riwayat 60 hari bursa.
/// Hitungan, syarat, riwayat, dan teksnya sama dengan tab desktop.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/berita/hari_bursa.dart';
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/idx/kode_saham.dart';
import '../../core/pemindai/jenuh_bawah.dart';
import '../../core/pemindai/teks_jenuh.dart';
import '../../core/seluler/istilah.dart';
import '../../core/seluler/jenuh_hp.dart';
import '../../core/status/freshness_status.dart';
import '../../core/status/sumber_status.dart';
import '../../data/seluler/lapisan_cache.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../data/seluler/repositori_cache.dart' show KunciCache;
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_jenuh_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/jenuh_bawah/data_jenuh_bawah.dart';
import '../detail/jenuh_bawah/model_tab_jenuh.dart';
import '../utama/chart/data_chart.dart';
import '../utama/data_utama.dart';
import 'grafik_jenuh_hp.dart';
import 'komponen_ihsg.dart';
import 'lembar_istilah.dart';
import 'panel_broker_summary_hp.dart';

/// Hari bursa pada garis harga di kartu kondisi (USULAN, sama dengan acuan).
const int _hariGaris = 30;

/// Tinggi area garis di atas lantai.
const double _tinggiGaris = 150;

/// HJ3. Alasan bar lama gagal diunduh; null bila tidak gagal. Tanpa ini,
/// simpanan 250 bar saat offline terbaca "data kurang".
final riwayatGagalJenuhProvider = Provider.family<JenisGagal?, String>((
  ref,
  kode,
) {
  ref.watch(hasilJenuhBawahProvider(kode));
  return ref.watch(lapisanCacheProvider)?.sajian(KunciCache.bar(kode))?.gagal;
});

TextStyle get _catatan =>
    HurufSeluler.isi(13, warna: WarnaSeluler.teks3, tinggi: 1.4);

/// HJ3: pil kondisi di bawah harga; ketuk untuk membuka bagiannya.
class PilJenuhHp extends StatelessWidget {
  /// Membuat pil. [kondisi] tidak boleh null.
  const PilJenuhHp({
    required this.kondisi,
    required this.teks,
    required this.onTekan,
    super.key,
  });

  /// Kondisi.
  final KondisiJenuh kondisi;

  /// Umur kondisi.
  final String teks;

  /// Membuka bagian Jenuh bawah.
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    label: '${kondisi.kata}, $teks. Buka Jenuh bawah',
    excludeSemantics: true,
    onTap: onTekan,
    child: Material(
      color: kondisi.latarHp,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTekan,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: BentukSeluler.sentuhMinimum,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: Row(
              children: [
                IkonJenuh(kondisi, ukuran: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Wrap(
                    spacing: 10,
                    children: [
                      Text(
                        kondisi.kata,
                        style: HurufSeluler.isi(
                          15,
                          berat: FontWeight.w800,
                          warna: kondisi.warnaHp,
                        ),
                      ),
                      Text(
                        teks,
                        style: HurufSeluler.isi(15, berat: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                RotatedBox(
                  quarterTurns: 2,
                  child: IkonSeluler(
                    JenisIkon.kembali,
                    ukuran: 18,
                    warna: kondisi.warnaHp,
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

/// Isi bagian Jenuh bawah satu saham. Dibangun hanya saat dipilih, jadi 1.300
/// bar tidak diunduh sebelum itu (HJ3).
class JenuhBawahHp extends ConsumerWidget {
  /// Membuat bagian.
  const JenuhBawahHp({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // HJ7.
    if (ref.watch(jenuhBawahDimatikanProvider)) {
      return const _Keadaan(
        status: FreshnessStatus.dimatikan,
        judul: 'Dimatikan',
        teks: 'Jenuh bawah sedang dimatikan, jadi tidak dihitung.',
      );
    }
    final hasil = ref.watch(hasilJenuhBawahProvider(kode));
    final gagalUnduh = ref.watch(riwayatGagalJenuhProvider(kode));
    void coba() {
      ref.read(lapisanCacheProvider)?.buangHasilTunggu();
      ref.invalidate(dataChartProvider(kode));
    }

    return hasil.when(
      loading: () => const KartuTunggu(tinggi: 360),
      error: (e, _) => _Keadaan(
        status: FreshnessStatus.kosong,
        judul: 'Gagal dihitung',
        teks: jenisGagal(e) == JenisGagal.offline
            ? 'Tidak ada koneksi dan belum ada simpanan untuk saham ini.'
            : 'Harga harian tidak bisa dibaca, jadi kondisinya tidak bisa '
                  'dihitung.',
        onCoba: coba,
      ),
      data: (h) {
        if (h.terakhir != null) return _Isi(kode: kode, hasil: h);
        if (h.alasan == AlasanBelumDihitung.kurangData && gagalUnduh != null) {
          final sebab = gagalUnduh == JenisGagal.offline
              ? 'Tidak ada koneksi'
              : 'Server gagal dibaca';
          return _Keadaan(
            status: FreshnessStatus.kosong,
            judul: 'Belum dihitung',
            teks:
                '$sebab, jadi riwayat harga lama belum terunduh. Baru ada '
                '${formatInt(h.jumlahBar)} hari.',
            onCoba: coba,
          );
        }
        return _Keadaan(
          status: FreshnessStatus.kosong,
          judul: 'Belum dihitung',
          teks: teksBelumDihitung(h),
        );
      },
    );
  }
}

/// Kartu keadaan tanpa isi; kalimat JB11 tetap tampil (HJ8).
class _Keadaan extends StatelessWidget {
  const _Keadaan({
    required this.status,
    required this.judul,
    required this.teks,
    this.onCoba,
  });

  final FreshnessStatus status;
  final String judul;
  final String teks;
  final VoidCallback? onCoba;

  @override
  Widget build(BuildContext context) => KartuSeluler(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        JudulBroker(judul, kanan: TagStatus(status)),
        const SizedBox(height: 8),
        Text(
          teks,
          style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2, tinggi: 1.45),
        ),
        if (onCoba != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: onCoba,
              child: const Text('Coba lagi'),
            ),
          ),
        const SizedBox(height: 14),
        Text(kalimatKondisiJenuh, style: _catatan),
      ],
    ),
  );
}

class _Isi extends ConsumerWidget {
  const _Isi({required this.kode, required this.hasil});

  final String kode;
  final HasilJenuh hasil;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = hasil.terakhir!;
    final hariBursa = hariBursaSeharusnya(ref.watch(waktuSekarangProvider));
    final status = statusJenuh(hasil, hariBursaTerakhir: hariBursa);
    final basi = status == FreshnessStatus.basi;
    // JB13: IHSG hanya peringatan.
    final ihsg = barisIhsgJenuh(
      ref.watch(barUtamaProvider(kodeIhsgYahoo)).value,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _KartuKondisi(
          kode: kode,
          hasil: hasil,
          status: status,
          keteranganStatus: basi
              ? '${selisihHariBursa(h.tanggal, hariBursa)} hari'
              : null,
          ihsg: ihsg,
        ),
        const SizedBox(height: 18),
        const JudulBroker('Syarat'),
        const SizedBox(height: 10),
        ..._syarat(h, basi),
        const SizedBox(height: 8),
        JudulBroker(
          'Riwayat',
          kanan: Text('$jendelaRiwayatJenuh hari bursa', style: _catatan),
        ),
        const SizedBox(height: 10),
        _Riwayat(kode: kode, hari: hasil.hari),
        const SizedBox(height: 14),
        Text(
          'Harga asli sampai ${formatTanggal(h.tanggal)}. Semua ambang masih '
          'usulan.',
          textAlign: TextAlign.center,
          style: _catatan,
        ),
      ],
    );
  }

  /// HJ5: isi dan tanggalnya dari [kelompokSyaratJenuh]; alat ukurnya dari
  /// angka yang sama.
  List<Widget> _syarat(HariJenuh h, bool basi) {
    final kelompok = kelompokSyaratJenuh(kode, h, basi: basi);
    final p = nilaiPantauDipakai(h);
    final b = h.nilaiBerbalik;
    final support = p.supportCalon;
    final rata = b.volumeRata;
    final ukur = <List<UkurBatas?>>[
      [
        ukurStoch(p.stochK),
        ukurHistogram(p.hn, p.p10),
        ukurSupport(
          support == null || support == 0
              ? null
              : (p.tutup / support - 1) * 100,
        ),
      ],
      [
        null, // Histogram membaik: tiga batang.
        ukurHigh(b.tutup, b.highSebelum),
        ukurVolume(
          b.volume == null || rata == null || rata == 0
              ? null
              : b.volume! / rata,
        ),
      ],
    ];
    return [
      for (final (i, k) in kelompok.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _KartuSyarat(
            kelompok: k,
            ukur: ukur[i],
            hist: [b.hist2, b.hist1, b.hist],
          ),
        ),
    ];
  }
}

/// Kondisi sekarang: kata besar, umur, arti, lantai support, dan peringatan.
class _KartuKondisi extends StatelessWidget {
  const _KartuKondisi({
    required this.kode,
    required this.hasil,
    required this.status,
    required this.keteranganStatus,
    required this.ihsg,
  });

  final String kode;
  final HasilJenuh hasil;
  final FreshnessStatus status;
  final String? keteranganStatus;
  final List<BarisIhsgJenuh> ihsg;

  @override
  Widget build(BuildContext context) {
    final h = hasil.terakhir!;
    final k = h.kondisi;
    final pil = pilUmur(k, h.umurBar);
    final hari = hasil.hari.length > _hariGaris
        ? hasil.hari.sublist(hasil.hari.length - _hariGaris)
        : hasil.hari;
    final mulai = k == null ? -1 : hari.indexWhere((x) => x.tanggal == h.mulai);
    final kata = Text(
      k?.kata ?? 'Tidak ada kondisi',
      key: const ValueKey('jenuh-kata'),
      style: HurufSeluler.judul(
        k == null ? 30 : 52,
        warna: k?.warnaHp ?? WarnaSeluler.teks,
      ),
    );
    return KartuSeluler(
      isi: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 6,
                        children: [
                          Text(
                            'Kondisi sekarang',
                            style: HurufSeluler.isi(15, berat: FontWeight.w800),
                          ),
                          TagStatus(status, keterangan: keteranganStatus),
                        ],
                      ),
                    ),
                    // HJ14.
                    const TombolInfoIstilah(
                      Istilah.jenuhBawah,
                      ikon: JenisIkon.tanya,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // Satu kata tidak boleh patah: diperkecil bila tidak muat.
                if (k == null)
                  kata
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: kata,
                  ),
                if (k != null) ...[
                  const SizedBox(height: 4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      if (pil != null) _Pil(pil, k.warnaHp),
                      Text(
                        teksSejakJenuh(
                          h,
                          basi: status == FreshnessStatus.basi,
                          diperbarui: pantauDiperbarui(hasil),
                        ),
                        style: HurufSeluler.isi(15, berat: FontWeight.w800),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  artiKondisiJenuh(k),
                  style: HurufSeluler.isi(
                    15,
                    warna: WarnaSeluler.teks2,
                    tinggi: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _Lantai(
            kode: kode,
            hari: h,
            tinggi: skalaGarisJenuh([for (final x in hari) x.tutup], h.support),
            indeksMulai: mulai < 0 ? null : mulai,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Harga tutup ${hari.length} hari bursa.'
                  '${h.support == null ? '' : ' Blok warna: support.'}'
                  '${mulai < 0 ? '' : ' Lingkaran: hari mulai.'}',
                  style: _catatan,
                ),
                const SizedBox(height: 10),
                for (final b in ihsg)
                  Text(
                    b.teks,
                    style: HurufSeluler.isi(
                      13,
                      berat: FontWeight.w700,
                      warna: b.lemah ? WarnaSeluler.kunyit : WarnaSeluler.teks2,
                      tinggi: 1.4,
                    ),
                  ),
                const SizedBox(height: 10),
                Text(kalimatKondisiJenuh, style: _catatan),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Pil umur kondisi; artinya sudah ditulis di sampingnya.
class _Pil extends StatelessWidget {
  const _Pil(this.pil, this.warna);

  final ({int isi, int total}) pil;
  final Color warna;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < pil.total; i++)
          Container(
            width: 22,
            height: 8,
            margin: const EdgeInsets.only(right: 4),
            decoration: ShapeDecoration(
              color: i < pil.isi ? warna : WarnaSeluler.permukaan2,
              shape: const StadiumBorder(),
            ),
          ),
      ],
    ),
  );
}

/// HJ4: garis harga di atas blok; tepi atas blok adalah support. HU3: garis
/// lantai muncul sekali saat bagian dibuka.
class _Lantai extends StatefulWidget {
  const _Lantai({
    required this.kode,
    required this.hari,
    required this.tinggi,
    required this.indeksMulai,
  });

  final String kode;
  final HariJenuh hari;
  final List<double> tinggi;
  final int? indeksMulai;

  @override
  State<_Lantai> createState() => _LantaiState();
}

class _LantaiState extends State<_Lantai>
    with SingleTickerProviderStateMixin, AutomaticKeepAliveClientMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  bool _mulai = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _anim.value = 1;
    } else if (!_mulai) {
      _anim.forward();
    }
    _mulai = true;
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final h = widget.hari;
    final k = h.kondisi;
    final s = h.support;
    final jarak = s == null || s == 0 ? null : (h.tutup / s - 1) * 100;
    final latar = k?.warnaHp ?? WarnaSeluler.permukaan2;
    final warna = k?.teksDiBlok ?? WarnaSeluler.teks;
    final kecil = HurufSeluler.isi(13, berat: FontWeight.w800, warna: warna);
    final blok = Container(
      color: latar,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 16,
        runSpacing: 8,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Support', style: kecil),
              Text(
                formatHargaKode(widget.kode, s),
                style: HurufSeluler.judul(42, warna: warna),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Tutup ${formatHargaKode(widget.kode, h.tutup)}',
                style: kecil,
              ),
              Text(
                jarak == null ? teksKosong : formatPersen(jarak, 1),
                style: HurufSeluler.judul(30, warna: warna),
              ),
            ],
          ),
        ],
      ),
    );
    return Semantics(
      container: true,
      child: AnimatedBuilder(
        animation: _anim,
        builder: (_, _) => CustomPaint(
          key: const ValueKey('jenuh-lantai'),
          foregroundPainter: PainterLantai(
            tinggi: widget.tinggi,
            yLantai: _tinggiGaris,
            warna: k?.warnaHp ?? WarnaSeluler.teks3,
            indeksMulai: widget.indeksMulai,
            kemajuan: _anim.value,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: _tinggiGaris),
              ClipRect(clipper: _Lebar(_anim.value), child: blok),
            ],
          ),
        ),
      ),
    );
  }
}

class _Lebar extends CustomClipper<Rect> {
  const _Lebar(this.bagian);

  final double bagian;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * bagian, size.height);

  @override
  bool shouldReclip(_Lebar lama) => lama.bagian != bagian;
}

/// Satu kelompok syarat (Pantau atau Berbalik).
class _KartuSyarat extends StatelessWidget {
  const _KartuSyarat({
    required this.kelompok,
    required this.ukur,
    required this.hist,
  });

  final KelompokSyarat kelompok;

  /// Sejajar dengan baris; null = tiga batang histogram.
  final List<UkurBatas?> ukur;

  /// Histogram dua hari lalu, kemarin, dan hari ini.
  final List<double?> hist;

  @override
  Widget build(BuildContext context) {
    final terpenuhi = kelompok.baris.where((b) => b.terpenuhi).length;
    return KartuSeluler(
      isi: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 4,
            children: [
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 8,
                children: [
                  Text(
                    kelompok.judul,
                    style: HurufSeluler.isi(17, berat: FontWeight.w800),
                  ),
                  Text(kelompok.keterangan, style: _catatan),
                ],
              ),
              Text(
                '$terpenuhi dari ${kelompok.baris.length}',
                style: HurufSeluler.isi(
                  15,
                  berat: FontWeight.w800,
                  warna: terpenuhi == kelompok.baris.length
                      ? WarnaSeluler.teks
                      : WarnaSeluler.teks3,
                ),
              ),
            ],
          ),
          for (final (i, b) in kelompok.baris.indexed) ...[
            const Divider(height: 24, color: WarnaSeluler.permukaan3),
            _Syarat(baris: b, ukur: ukur[i], hist: hist),
          ],
        ],
      ),
    );
  }
}

class _Syarat extends StatelessWidget {
  const _Syarat({required this.baris, required this.ukur, required this.hist});

  final BarisSyarat baris;
  final UkurBatas? ukur;
  final List<double?> hist;

  @override
  Widget build(BuildContext context) {
    final tanda = baris.terpenuhi
        ? const IkonSeluler(
            JenisIkon.centang,
            ukuran: 18,
            tebal: 2.6,
            warna: WarnaSeluler.teks,
          )
        : Text('–', style: HurufSeluler.isi(17, warna: WarnaSeluler.teks3));
    final judul = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: baris.terpenuhi ? 'terpenuhi' : 'belum terpenuhi',
          excludeSemantics: true,
          child: SizedBox(width: 26, child: tanda),
        ),
        Expanded(
          child: Text(
            baris.judul,
            style: HurufSeluler.isi(15, berat: FontWeight.w700),
          ),
        ),
      ],
    );
    // Tiga angka histogram ditulis di bawah batangnya, bukan di kanan judul.
    final nilai = ukur == null
        ? null
        : Text(
            baris.nilai,
            style: HurufSeluler.isi(17, berat: FontWeight.w800),
          );
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (nilai == null || teksBesar(context)) ...[
            judul,
            ?nilai,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: judul),
                const SizedBox(width: 10),
                nilai,
              ],
            ),
          const SizedBox(height: 8),
          if (ukur case final u?)
            ExcludeSemantics(
              child: CustomPaint(
                size: const Size(double.infinity, 18),
                painter: PainterUkur(u, terpenuhi: baris.terpenuhi),
              ),
            )
          else
            _TigaBatang(hist),
          const SizedBox(height: 6),
          Text('Batas: ${baris.ambang}', style: _catatan),
        ],
      ),
    );
  }
}

/// HJ5: tiga batang histogram terakhir, kiri ke kanan.
class _TigaBatang extends StatelessWidget {
  const _TigaBatang(this.hist);

  final List<double?> hist;

  @override
  Widget build(BuildContext context) {
    if (hist.contains(null)) {
      return Text(teksKosong, style: HurufSeluler.isi(15));
    }
    final nilai = [for (final v in hist) v!];
    var atas = 0.0, bawah = 0.0;
    for (final v in nilai) {
      if (v > atas) atas = v;
      if (-v > bawah) bawah = -v;
    }
    final rentang = atas + bawah;
    final nol = rentang == 0 ? 0.5 : atas / rentang;
    final maks = atas > bawah ? atas : bawah;
    return Row(
      children: [
        for (final (i, v) in nilai.indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Column(
              children: [
                CustomPaint(
                  size: const Size(double.infinity, 34),
                  painter: PainterHist(
                    nilai: v,
                    maks: maks,
                    nolDari: nol,
                    terakhir: i == nilai.length - 1,
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatDesimal(v, 2),
                    style: HurufSeluler.isi(13, berat: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// HJ6: pita 60 hari dan daftar kondisinya.
class _Riwayat extends StatelessWidget {
  const _Riwayat({required this.kode, required this.hari});

  final String kode;
  final List<HariJenuh> hari;

  static String _pendek(DateTime t) => '${t.day} ${namaBulanSingkat(t.month)}';

  @override
  Widget build(BuildContext context) {
    final jendela = hari.length > jendelaRiwayatJenuh
        ? hari.sublist(hari.length - jendelaRiwayatJenuh)
        : hari;
    final baris = riwayatJenuh(hari);
    Widget legenda(KondisiJenuh k, String arti) => Text(
      '${k.kata}, $arti',
      style: HurufSeluler.isi(13, berat: FontWeight.w800, warna: k.warnaHp),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KartuSeluler(
          isi: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                image: true,
                label:
                    'Pita riwayat ${jendela.length} hari bursa, '
                    '${baris.length} kondisi; daftarnya di bawah.',
                child: CustomPaint(
                  size: const Size(double.infinity, 64),
                  painter: PainterPita([for (final x in jendela) x.kondisi]),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _pendek(jendela.first.tanggal),
                      style: _catatan,
                    ),
                  ),
                  Text(_pendek(jendela.last.tanggal), style: _catatan),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 18,
                runSpacing: 6,
                children: [
                  legenda(KondisiJenuh.pantau, 'pendek'),
                  legenda(KondisiJenuh.berbalik, 'tinggi'),
                  legenda(KondisiJenuh.batal, 'ke bawah'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        KartuSeluler(
          isi: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (baris.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    '0 kondisi dalam $jendelaRiwayatJenuh hari bursa terakhir.',
                    style: HurufSeluler.isi(15),
                  ),
                ),
              for (final (n, r) in baris.indexed) ...[
                if (n > 0)
                  const Divider(height: 1, color: WarnaSeluler.permukaan3),
                _BarisRiwayat(kode: kode, baris: r),
              ],
              if (hari.length < jendelaRiwayatJenuh)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 12),
                  child: Text(
                    'Baru ${hari.length} dari $jendelaRiwayatJenuh hari bursa '
                    'yang bisa dihitung.',
                    style: _catatan,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BarisRiwayat extends StatelessWidget {
  const _BarisRiwayat({required this.kode, required this.baris});

  final String kode;
  final BarisRiwayatJenuh baris;

  @override
  Widget build(BuildContext context) {
    final k = baris.kondisi;
    final tanggal = Text(
      '${baris.mulai.day} ${namaBulanSingkat(baris.mulai.month)}',
      style: HurufSeluler.isi(15, berat: FontWeight.w800),
    );
    final isi = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            IkonJenuh(k, ukuran: 16),
            Text(
              k.kata,
              style: HurufSeluler.isi(
                15,
                berat: FontWeight.w800,
                warna: k.warnaHp,
              ),
            ),
          ],
        ),
        Text(
          'Tutup ${formatHargaKode(kode, baris.tutup)}, support '
          '${formatHargaKode(kode, baris.support)}',
          style: _catatan,
        ),
      ],
    );
    final lama = Text('${baris.lama} hari', style: _catatan);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: teksBesar(context)
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [tanggal, isi, lama],
              )
            : Row(
                children: [
                  SizedBox(
                    width: MediaQuery.textScalerOf(context).scale(62),
                    child: tanggal,
                  ),
                  Expanded(child: isi),
                  lama,
                ],
              ),
      ),
    );
  }
}
