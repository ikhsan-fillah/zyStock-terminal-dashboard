/// Isi layar chat HP: gelembung pertanyaan, penanda kemajuan, kartu keadaan,
/// dan jawaban (CP14, CP18, CP19).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/chat/format_jawaban.dart';
import '../../core/chat/teks_tampilan_chat.dart';
import '../../core/chat_hp/model_chat_hp.dart';
import '../../core/chat_hp/tampilan_chat_hp.dart';
import '../../core/format/format_angka.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'komponen_ihsg.dart' show teksBesar;
import 'pesan_seluler.dart';

/// Gelembung pertanyaan, rata kanan.
class GelembungTanyaHp extends StatelessWidget {
  /// Membuat gelembung. [gambar] salinan lampirannya; [adaGambar] benar walau
  /// salinannya tidak ada di HP ini (CG7).
  const GelembungTanyaHp(
    this.teks, {
    this.adaGambar = false,
    this.gambar,
    super.key,
  });

  /// Pertanyaannya.
  final String teks;

  /// Pertanyaannya bergambar.
  final bool adaGambar;

  /// Isi gambarnya, atau null.
  final Uint8List? gambar;

  Widget _lampiran() {
    final byte = gambar;
    Widget hilang() => Container(
      height: 96,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      color: WarnaSeluler.dasar,
      child: Text(
        'Gambar tidak ada di HP ini',
        textAlign: TextAlign.center,
        style: HurufSeluler.isi(
          13,
          berat: FontWeight.w600,
          warna: WarnaSeluler.teks2,
        ),
      ),
    );
    return Padding(
      key: const Key('gambar-gelembung'),
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(BentukSeluler.radiusDalam),
        child: byte == null
            ? hilang()
            : ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 240),
                child: Image.memory(
                  byte,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  semanticLabel: 'Gambar yang dikirim',
                  errorBuilder: (_, _, _) => hilang(),
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 300),
      padding: adaGambar
          ? const EdgeInsets.fromLTRB(8, 8, 8, 14)
          : const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: const BoxDecoration(
        color: WarnaSeluler.unguGelap,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(6),
        ),
      ),
      child: !adaGambar
          ? _teks()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _lampiran(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: _teks(),
                ),
              ],
            ),
    ),
  );

  Widget _teks() => Text(
    teks,
    style: HurufSeluler.isi(
      17,
      berat: FontWeight.w700,
      warna: WarnaSeluler.teks,
      tinggi: 1.35,
    ),
  );
}

/// Penanda HP, Laptop, Claude dengan teks tahapnya. Garis putus mengalir
/// selama ada yang sedang berjalan; diam bila gerak dikurangi.
class KemajuanChatHp extends StatefulWidget {
  /// Membuat penanda. [teks] baris di bawahnya.
  const KemajuanChatHp({
    required this.keadaan,
    required this.teks,
    this.gerak = true,
    super.key,
  });

  /// Keadaan pertanyaan yang belum berakhir.
  final KeadaanTanyaHp keadaan;

  /// Keterangan.
  final String teks;

  /// Sakelar "Gerak penuh"; pengaturan sistem diperiksa di sini juga (GD6).
  final bool gerak;

  @override
  State<KemajuanChatHp> createState() => _KemajuanState();
}

class _KemajuanState extends State<KemajuanChatHp>
    with SingleTickerProviderStateMixin {
  // Satu pola "6 8" (14) tiap 450 ms: 28 per 0,9 detik seperti artboard.
  late final AnimationController _alir = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  );

  void _atur() {
    final jalan =
        widget.keadaan != KeadaanTanyaHp.belumDijawab &&
        widget.gerak &&
        !MediaQuery.disableAnimationsOf(context);
    if (jalan) {
      if (!_alir.isAnimating) _alir.repeat();
    } else {
      _alir.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _atur();
  }

  @override
  void didUpdateWidget(KemajuanChatHp lama) {
    super.didUpdateWidget(lama);
    _atur();
  }

  @override
  void dispose() {
    _alir.dispose();
    super.dispose();
  }

  /// 0 HP, 1 Laptop, 2 Claude berpikir, 3 Claude menulis.
  int get _tahap => switch (widget.keadaan) {
    KeadaanTanyaHp.ambilData => 1,
    KeadaanTanyaHp.berpikir => 2,
    KeadaanTanyaHp.menulis => 3,
    _ => 0,
  };

  Widget _simpul(int ke, JenisIkon ikon) {
    final tahap = _tahap;
    final titik = tahap == 3 && ke == 2 ? 3 : ke;
    final (latar, warna) = titik > tahap
        ? (WarnaSeluler.permukaan2, WarnaSeluler.teks3)
        : titik == tahap
        ? (WarnaSeluler.unguSedang, WarnaSeluler.dasar)
        : (WarnaSeluler.unguGelap, WarnaSeluler.unguTerang);
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(color: latar, shape: BoxShape.circle),
      child: Center(
        child: IkonSeluler(ikon, ukuran: 24, tebal: 2.2, warna: warna),
      ),
    );
  }

  Widget _nama(String teks, int ke, TextAlign rata) => Expanded(
    child: Text(
      teks,
      textAlign: rata,
      style: HurufSeluler.isi(
        13,
        berat: FontWeight.w700,
        warna: ke <= _tahap || (ke == 2 && _tahap == 3)
            ? WarnaSeluler.teks
            : WarnaSeluler.teks3,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ExcludeSemantics(
        child: SizedBox(
          height: 48,
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _Jalur(
                    _tahap,
                    mengalir: widget.keadaan != KeadaanTanyaHp.belumDijawab,
                    geser: _alir,
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _simpul(0, JenisIkon.ponsel),
                  _simpul(1, JenisIkon.laptop),
                  _simpul(2, JenisIkon.obrolan),
                ],
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 6),
      ExcludeSemantics(
        child: Row(
          children: [
            _nama('HP', 0, TextAlign.start),
            _nama('Laptop', 1, TextAlign.center),
            _nama('Claude', 2, TextAlign.end),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Semantics(
        liveRegion: true,
        child: Text(
          widget.teks,
          style: HurufSeluler.isi(
            17,
            berat: FontWeight.w700,
            warna: WarnaSeluler.teks,
          ),
        ),
      ),
    ],
  );
}

class _Jalur extends CustomPainter {
  _Jalur(this.tahap, {required this.mengalir, required this.geser})
    : super(repaint: geser);

  final int tahap;
  final bool mengalir;
  final Animation<double> geser;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final ruas = [
      (54.0, size.width / 2 - 32),
      (size.width / 2 + 32, size.width - 54),
    ];
    Paint kuas(Color warna) => Paint()
      ..color = warna
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    void putus(
      double dari,
      double ke,
      double isi,
      double jeda,
      Paint p,
      double mulai,
    ) {
      for (var x = dari + mulai - (isi + jeda); x < ke; x += isi + jeda) {
        final a = math.max(x, dari), b = math.min(x + isi, ke);
        if (b > a) canvas.drawLine(Offset(a, y), Offset(b, y), p);
      }
    }

    for (var i = 0; i < ruas.length; i++) {
      final (dari, ke) = ruas[i];
      if (ke <= dari) continue;
      if (tahap > i) {
        canvas.drawLine(
          Offset(dari, y),
          Offset(ke, y),
          kuas(WarnaSeluler.unguSedang),
        );
        continue;
      }
      putus(dari, ke, 1, 9, kuas(WarnaSeluler.permukaan3), 0);
      if (mengalir && tahap == i) {
        putus(dari, ke, 6, 8, kuas(WarnaSeluler.unguTerang), geser.value * 14);
      }
    }
  }

  @override
  bool shouldRepaint(_Jalur lama) =>
      lama.tahap != tahap || lama.mengalir != mengalir;
}

/// Satu tombol di kartu keadaan.
typedef TombolKartuChat = ({String label, bool utama, VoidCallback onTekan});

/// Kartu keadaan: laptop belum menjawab, gagal, kedaluwarsa, offline.
class KartuKeadaanChatHp extends StatelessWidget {
  /// Membuat kartu.
  const KartuKeadaanChatHp({
    required this.judul,
    required this.isi,
    this.cek = const [],
    this.tombol = const [],
    super.key,
  });

  /// Judul.
  final String judul;

  /// Penjelasan.
  final String isi;

  /// Daftar yang perlu diperiksa.
  final List<String> cek;

  /// Tombol di bawah.
  final List<TombolKartuChat> tombol;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    container: true,
    child: Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: WarnaSeluler.permukaan,
        borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            judul,
            style: HurufSeluler.judul(
              24,
              berat: FontWeight.w700,
              warna: WarnaSeluler.teks,
              tinggi: 1.12,
            ),
          ),
          const SizedBox(height: 12),
          Text(isi, style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2)),
          for (final c in cek) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  margin: const EdgeInsets.only(top: 6, left: 4, right: 16),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: WarnaSeluler.unguTerang,
                      width: 2,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    c,
                    style: HurufSeluler.isi(
                      15,
                      berat: FontWeight.w600,
                      warna: WarnaSeluler.teks,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (tombol.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final t in tombol)
                  Material(
                    color: t.utama
                        ? WarnaSeluler.teks
                        : WarnaSeluler.permukaan3,
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: t.onTekan,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  t.label,
                                  textAlign: TextAlign.center,
                                  style: HurufSeluler.isi(
                                    15,
                                    berat: FontWeight.w800,
                                    warna: t.utama
                                        ? WarnaSeluler.dasar
                                        : WarnaSeluler.teks,
                                    tinggi: 1.2,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    ),
  );
}

/// Potongan [isi] sebagai rentang teks; angka yang perlu dicek diberi "?".
List<InlineSpan> _rentang(
  List<PotonganJawaban> isi,
  List<String> cek, {
  TextStyle? tebal,
}) => [
  for (final p in isi)
    for (final c in tandaiAngka(p.teks, cek))
      TextSpan(
        text: c.ditandai ? '${c.teks} ?' : c.teks,
        style: c.ditandai
            ? const TextStyle(
                color: WarnaSeluler.kunyit,
                fontWeight: FontWeight.w800,
                fontVariations: [FontVariation('wght', 800)],
                decoration: TextDecoration.underline,
                decorationStyle: TextDecorationStyle.dashed,
                decorationColor: WarnaSeluler.kunyit,
              )
            : (p.tebal ? tebal : null),
      ),
];

const TextStyle _tebal = TextStyle(
  fontWeight: FontWeight.w800,
  fontVariations: [FontVariation('wght', 800)],
);

/// CG6: tanda bahwa jawabannya dari membaca gambar.
class _TagDariGambar extends StatelessWidget {
  const _TagDariGambar();

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: const ShapeDecoration(
        color: WarnaSeluler.unguIsi,
        shape: StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const IkonSeluler(
            JenisIkon.gambar,
            ukuran: 16,
            warna: WarnaSeluler.unguTeks,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'Dari gambar',
              style: HurufSeluler.isi(
                13,
                berat: FontWeight.w700,
                warna: WarnaSeluler.unguTeks,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Satu butir berangka: angka di kolom 104, nama tebal, sisanya redup.
class BarisAngkaHp extends StatelessWidget {
  /// Membuat baris.
  const BarisAngkaHp(this.baris, {this.cek = const [], super.key});

  /// Isinya.
  final BarisNilai baris;

  /// Angka yang perlu dicek.
  final List<String> cek;

  @override
  Widget build(BuildContext context) {
    final nilai = Text.rich(
      TextSpan(
        style: HurufSeluler.judul(
          20,
          berat: FontWeight.w700,
          warna: WarnaSeluler.teks,
          tinggi: 1.3,
        ),
        children: _rentang([PotonganJawaban(baris.nilai)], cek),
      ),
    );
    final keterangan = Text.rich(
      TextSpan(
        style: HurufSeluler.isi(15, warna: WarnaSeluler.teks),
        children: [
          TextSpan(
            style: _tebal,
            children: _rentang([PotonganJawaban(baris.nama)], cek),
          ),
          TextSpan(
            style: const TextStyle(color: WarnaSeluler.teks2),
            children: _rentang([PotonganJawaban(baris.sisa)], cek),
          ),
        ],
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: WarnaSeluler.garis)),
      ),
      // Teks sistem besar: ditumpuk supaya angkanya tidak mengecil.
      child: teksBesar(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [nilai, keterangan],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  key: const Key('angka-baris'),
                  width: 104,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: nilai,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: keterangan),
              ],
            ),
    );
  }
}

/// Jawaban Claude. [berjalan] selagi ditulis; [dihentikan] bila dipotong.
class JawabanChatHp extends StatelessWidget {
  /// Membuat jawaban.
  const JawabanChatHp(
    this.pesan, {
    required this.berjalan,
    this.dihentikan = false,
    super.key,
  });

  /// Pertanyaan beserta jawabannya.
  final PesanChatHp pesan;

  /// Masih ditulis.
  final bool berjalan;

  /// Dihentikan pengguna.
  final bool dihentikan;

  Future<void> _salin(BuildContext context) async {
    final kabar = PesanSeluler.dari(context);
    await Clipboard.setData(ClipboardData(text: pesan.jawaban ?? ''));
    kabar.tampilkan('Jawaban disalin');
  }

  @override
  Widget build(BuildContext context) {
    final teks = pesan.jawaban ?? '';
    final cek = pesan.perluDicek ?? const <String>[];
    final bagian = susunJawabanHp(teks, masihBerjalan: berjalan);
    final selesai = !berjalan && !dihentikan;
    final biasa = HurufSeluler.isi(16, warna: WarnaSeluler.teks, tinggi: 1.55);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (pesan.gambar != null) const _TagDariGambar(),
        if (bagian.isEmpty) Text(teksKosong, style: biasa),
        for (final b in bagian)
          switch (b) {
            KalimatUtamaHp(:final isi) => Text.rich(
              TextSpan(
                style: HurufSeluler.judul(
                  25,
                  berat: FontWeight.w700,
                  warna: WarnaSeluler.teks,
                  tinggi: 1.16,
                ),
                children: _rentang(isi, cek),
              ),
            ),
            ParagrafJawabanHp(:final isi) => Text.rich(
              TextSpan(
                style: biasa,
                children: _rentang(isi, cek, tebal: _tebal),
              ),
            ),
            ButirJawabanHp(:final isi) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ', style: biasa),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      style: biasa,
                      children: _rentang(isi, cek, tebal: _tebal),
                    ),
                  ),
                ),
              ],
            ),
            BarisNilaiHp(:final baris) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [for (final r in baris) BarisAngkaHp(r, cek: cek)],
            ),
          },
        if (selesai && cek.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: WarnaSeluler.latarPeringatan,
              borderRadius: BorderRadius.circular(BentukSeluler.radiusDalam),
            ),
            child: Text(
              peringatanAngka(cek),
              style: HurufSeluler.isi(
                14,
                berat: FontWeight.w600,
                warna: WarnaSeluler.kunyit,
              ),
            ),
          ),
        if (dihentikan)
          Text(
            'Dihentikan. Jawaban di atas belum lengkap.',
            style: HurufSeluler.isi(
              14,
              berat: FontWeight.w700,
              warna: WarnaSeluler.kunyit,
            ),
          ),
        if (selesai)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Text(
                keteranganJawabanHp(
                  pesan.tanggalAcuan,
                  pesan.perluDicek,
                  dariGambar: pesan.gambar != null,
                ),
                style: HurufSeluler.isi(
                  13,
                  berat: FontWeight.w600,
                  warna: WarnaSeluler.teks3,
                ),
              ),
              Semantics(
                container: true,
                button: true,
                label: 'Salin jawaban',
                excludeSemantics: true,
                onTap: () => _salin(context),
                child: InkWell(
                  onTap: () => _salin(context),
                  borderRadius: BorderRadius.circular(22),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: BentukSeluler.sentuhMinimum,
                      minWidth: BentukSeluler.sentuhMinimum,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const IkonSeluler(
                          JenisIkon.salin,
                          ukuran: 18,
                          warna: WarnaSeluler.teks2,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'Salin',
                          style: HurufSeluler.isi(
                            14,
                            berat: FontWeight.w700,
                            warna: WarnaSeluler.teks2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
