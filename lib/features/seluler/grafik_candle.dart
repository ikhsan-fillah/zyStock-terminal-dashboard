/// Chart candle dengan gerakan sentuh: geser menggulir waktu, cubit zoom, tekan
/// lama lalu geser untuk garis silang, ketuk dua kali kembali ke awal. Kotak
/// OHLC ada di luar chart (tidak tertutup jari).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/format/format_angka.dart';
import '../../core/chart/garis_jenuh.dart';
import '../../core/chart/rentang_chart.dart';
import '../../core/seluler/detail_saham.dart';
import '../../data/models/swing_analisa.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../utama/chart/data_chart.dart';
import '../utama/chart/scene_chart.dart';
import 'data_detail.dart';
import 'gerak_getar.dart';
import '../detail/buy_sell/susunan_tanda.dart';
import 'pelukis_candle.dart';
import 'tanda_chart.dart';

/// Bar yang sedang ditunjuk garis silang (indeks di data), null bila tidak ada.
class SilangDetailNotifier extends Notifier<int?> {
  @override
  int? build() {
    final kode = ref.watch(sahamTerpilihProvider);
    // MC13: nomor bar tidak berlaku lagi saat jumlah bar berubah.
    ref.watch(dataChartHpProvider(kode).select((a) => a.value?.data.jumlah));
    return null;
  }

  /// Memasang atau menghapus garis silang.
  void atur(int? indeks) => state = indeks;
}

/// Bar di bawah garis silang.
final silangDetailProvider = NotifierProvider<SilangDetailNotifier, int?>(
  SilangDetailNotifier.new,
);

/// SC1. Bar yang sedang disusuri satu jari di kartu chart Detail (indeks di
/// data), null bila tidak sedang susur. Harga di kepala mengikutinya (SC2).
class SusurDetailNotifier extends Notifier<int?> {
  @override
  int? build() {
    final kode = ref.watch(sahamTerpilihProvider);
    ref.watch(dataChartHpProvider(kode).select((a) => a.value?.data.jumlah));
    return null;
  }

  /// Memasang atau menghapus bar susur.
  void atur(int? indeks) => state = indeks;
}

/// Bar susur.
final susurDetailProvider = NotifierProvider<SusurDetailNotifier, int?>(
  SusurDetailNotifier.new,
);

/// Scene chart HP. Dipakai chart dan legendanya (untuk tahu apakah support
/// masuk sumbu), jadi keduanya tidak bisa berbeda.
SceneChart sceneCandle({
  required DataChart data,
  required KonfigChart konfig,
  required JendelaChart jendela,
  required Size ukuran,
  SwingAnalisa? analisa,
  JenuhChart? jenuh,
}) => SceneChart.buat(
  data: data,
  rentang: RentangChart.h60,
  konfig: konfig,
  ukuran: ukuran,
  jumlahBar: jendela.lebar,
  geser: jendela.geser,
  // Level swing ikut rentang hanya saat bar terbaru terlihat.
  ikutRentang: jendela.geser == 0 ? levelSwing(analisa) : const [],
  jenuh: jenuh,
);

/// Chart candle satu saham, selebar dan setinggi induknya.
class GrafikCandle extends ConsumerStatefulWidget {
  /// Membuat chart.
  const GrafikCandle({
    required this.hasil,
    required this.label,
    this.swing,
    this.jenuh,
    this.susur = false,
    this.penuh = false,
    this.tanda = true,
    super.key,
  });

  /// Chart layar penuh: memakai jendela sendiri (MC3).
  final bool penuh;

  /// SC1: satu jari mendatar = susur per bar, dua jari = geser dan perbesar.
  /// Mati (chart layar penuh dan Rincian): satu jari tetap menggeser chart.
  final bool susur;

  /// MT1. Tanda BUY dan SELL; mati di chart swing Rincian.
  final bool tanda;

  /// HJ3. Garis support jenuh bawah; hanya chart kartu Detail.
  final JenuhChart? jenuh;

  /// Bar dan indikator.
  final DataDetail hasil;

  /// Ringkasan untuk pembaca layar.
  final String label;

  /// Analisa swing untuk garis level.
  final SwingDetail? swing;

  @override
  ConsumerState<GrafikCandle> createState() => _GrafikCandleState();
}

class _GrafikCandleState extends ConsumerState<GrafikCandle> {
  JendelaChart _mulai = const JendelaChart();
  double _fokus = 0;
  SceneChart? _scene;

  /// Jari yang sedang menempel.
  int _jari = 0;

  /// Sentuhan ini pernah dua jari: jari yang tertinggal tidak menyusur.
  bool _pernahDua = false;

  /// Sentuhan ini sedang menyusur.
  bool _menyusur = false;

  /// Kotak tanda hasil tata letak terakhir.
  List<KotakTandaHp> _kotak = const [];

  /// MT6. Tanda yang sedang ditahan (USULAN).
  DataTanda? _ditahan;

  NotifierProvider<JendelaDetailNotifier, JendelaChart> get _jendela =>
      widget.penuh ? jendelaPenuhProvider : jendelaDetailProvider;

  /// Meminta bar lama bila jendela sudah dekat ujung kiri.
  void _muatLagi(JendelaChart jendela) {
    final h = widget.hasil;
    if (!perluBarLama(
      jendela,
      terisi: h.data.jumlah,
      diterima: h.diterima,
      diminta: h.diminta,
    )) {
      return;
    }
    // Hanya bila belum ada permintaan yang sedang berjalan.
    final peta = ref.read(jumlahBarDetailProvider);
    if (jumlahBarDetail(peta, h.data.kode) != h.diminta) return;
    ref.read(jumlahBarDetailProvider.notifier).tambah(h.data.kode);
  }

  void _gerak(ScaleUpdateDetails d) {
    final scene = _scene;
    if (scene == null || scene.lebarPlot <= 0) return;
    final total = widget.hasil.data.jumlah;
    var jendela = _mulai;
    if (d.pointerCount > 1) {
      jendela = jendela.cubit(
        d.scale,
        posisi: _fokus / scene.lebarPlot,
        total: total,
      );
    }
    final slot = scene.lebarPlot / jendela.lebar;
    // Geser ke kanan memperlihatkan bar yang lebih lama.
    jendela = jendela.geserSebanyak(
      ((d.localFocalPoint.dx - _fokus) / slot).round(),
      total,
    );
    ref.read(_jendela.notifier).atur(jendela);
    _muatLagi(jendela);
  }

  /// Indeks data di bawah [titik]; dijepit ke jendela yang terlihat.
  int? _barDi(Offset titik) {
    final scene = _scene;
    if (scene == null || scene.jumlah == 0) return null;
    final i = scene.petaX.indeksDariX(
      titik.dx.clamp(0, scene.lebarPlot - 0.01),
    );
    return i == null ? null : scene.global(i);
  }

  void _silang(Offset titik) {
    final i = _barDi(titik);
    if (i != null) ref.read(silangDetailProvider.notifier).atur(i);
  }

  void _susuri(Offset titik) {
    final i = _barDi(titik);
    if (i == null) return;
    if (!_menyusur) {
      _menyusur = true;
      ref.read(getarProvider)(JenisGetar.pilih); // SC4: sekali di awal
    }
    ref.read(susurDetailProvider.notifier).atur(i);
  }

  void _akhiriSusur() {
    if (!_menyusur) return;
    _menyusur = false;
    ref.read(susurDetailProvider.notifier).atur(null);
  }

  void _perbarui(ScaleUpdateDetails d) {
    if (!widget.susur || d.pointerCount > 1) {
      _gerak(d);
    } else if (!_pernahDua) {
      _susuri(d.localFocalPoint);
    }
  }

  void _jariTurun(PointerDownEvent _) {
    if (++_jari > 1) {
      _pernahDua = true;
      _akhiriSusur();
    }
  }

  void _jariLepas(PointerEvent _) {
    if (--_jari > 0) return;
    _jari = 0;
    _pernahDua = false;
    _akhiriSusur();
  }

  void _lepasSilang() => ref.read(silangDetailProvider.notifier).atur(null);

  void _lepasTahan() {
    if (_ditahan != null) setState(() => _ditahan = null);
    _lepasSilang();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.hasil.data;
    final jendela = ref.watch(_jendela).jepit(data.jumlah);
    final KonfigChart konfig = ref.watch(konfigDetailProvider);
    final silang = ref.watch(silangDetailProvider);
    final susur = widget.susur ? ref.watch(susurDetailProvider) : null;
    // SC6: bar yang dibacakan, dan bar tetangga untuk aksi naik dan turun.
    final ujung = data.jumlah - 1 - jendela.geser;
    final awalJendela = math.max(0, ujung - jendela.lebar + 1);
    final kini = data.kosong
        ? null
        : (susur ?? ujung).clamp(0, data.jumlah - 1);
    String nilai(int i) =>
        '${formatTanggal(data.bar[i].tradeDate)}, '
        'tutup ${formatHargaKode(data.kode, data.bar[i].close)}';
    int? sesudah(int i) => i + 1 >= data.jumlah - 1 ? null : i + 1;
    int sebelum(int i) => math.max(awalJendela, i - 1);
    final aksesibel = widget.susur && kini != null;
    // Mis. cubit sampai 1 tahun lalu data baru datang.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _muatLagi(jendela);
    });
    final isiTanda = widget.tanda ? isiTandaHp(ref, data) : isiTandaKosong;
    final skala = MediaQuery.textScalerOf(context);
    final chart = Semantics(
      container: true,
      image: true,
      label: widget.label,
      value: aksesibel ? nilai(kini) : null,
      increasedValue: aksesibel
          ? nilai(sesudah(kini) ?? data.jumlah - 1)
          : null,
      decreasedValue: aksesibel ? nilai(sebelum(kini)) : null,
      onIncrease: aksesibel
          ? () => ref.read(susurDetailProvider.notifier).atur(sesudah(kini))
          : null,
      onDecrease: aksesibel
          ? () => ref.read(susurDetailProvider.notifier).atur(sebelum(kini))
          : null,
      excludeSemantics: true,
      child: Listener(
        onPointerDown: _jariTurun,
        onPointerUp: _jariLepas,
        onPointerCancel: _jariLepas,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: (d) {
            _mulai = ref.read(_jendela).jepit(data.jumlah);
            _fokus = d.localFocalPoint.dx;
          },
          onScaleUpdate: _perbarui,
          // MT6: ketuk membuka strip; di luar area tanda strip ditutup.
          onTapUp: (d) {
            final t = tandaDiHp(_kotak, d.localPosition);
            if (t != null) ref.read(getarProvider)(JenisGetar.pilih);
            ref
                .read(tandaDipilihProvider.notifier)
                .pilih(t == null ? null : kunciTanda(t));
          },
          onLongPressStart: (d) {
            ref.read(getarProvider)(JenisGetar.pilih); // GD5
            final t = tandaDiHp(_kotak, d.localPosition);
            if (t != null) {
              setState(() => _ditahan = t);
            } else {
              _silang(d.localPosition);
            }
          },
          onLongPressMoveUpdate: (d) {
            if (_ditahan == null) _silang(d.localPosition);
          },
          onLongPressEnd: (_) => _lepasTahan(),
          onLongPressCancel: _lepasTahan,
          onDoubleTap: () => ref.read(_jendela.notifier).awal(),
          child: LayoutBuilder(
            builder: (context, batas) {
              final analisa = widget.swing?.analisa;
              final scene = sceneCandle(
                data: data,
                konfig: konfig,
                jendela: jendela,
                ukuran: batas.biggest,
                analisa: analisa,
                jenuh: widget.jenuh,
              );
              _scene = scene;
              _kotak = letakTandaHp(scene, isiTanda, skala);
              final tahan = _ditahan;
              final rentang = tahan?.titik?.sekarang?.rentang;
              final i = silang == null ? null : silang - scene.awal;
              final s = susur == null ? null : susur - scene.awal;
              return Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: PelukisCandle(
                        scene: scene,
                        swing: analisa,
                        skalaTeks: MediaQuery.textScalerOf(context),
                        redup: susur != null,
                        sorot: susur ?? silang,
                        tanda: _kotak,
                      ),
                    ),
                  ),
                  if (i != null && i >= 0 && i < scene.jumlah)
                    CustomPaint(painter: PelukisSilang(scene, i)),
                  if (s != null && s >= 0 && s < scene.jumlah)
                    CustomPaint(painter: PelukisSusur(scene, s)),
                  if (tahan != null)
                    Positioned(
                      left: 0,
                      top: 0,
                      child: ColoredBox(
                        color: WarnaSeluler.permukaan3,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text(
                            '${tahan.teks} · rentang '
                            '${teksRentang(rentang)}',
                            key: const Key('rentang-tanda'),
                            style: HurufSeluler.isi(12),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
    // Chart memakai excludeSemantics: tanda yang terlihat jadi tombol sendiri.
    if (isiTanda.tanda.isEmpty) return chart;
    return LayoutBuilder(
      builder: (context, batas) {
        final kotak = letakTandaHp(
          sceneCandle(
            data: data,
            konfig: konfig,
            jendela: jendela,
            ukuran: batas.biggest,
            analisa: widget.swing?.analisa,
            jenuh: widget.jenuh,
          ),
          isiTanda,
          skala,
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            chart,
            for (final k in kotak)
              if (k.tanda case final t?)
                Positioned.fromRect(
                  rect: Rect.fromCenter(
                    center: k.kotak.center,
                    width: sisiSentuhTanda,
                    height: sisiSentuhTanda,
                  ),
                  // Tanpa anak yang kena sentuh: gerakan tetap ke chart.
                  child: Semantics(
                    container: true,
                    button: true,
                    label: t.ucapan(data.kode),
                    onTap: () => ref
                        .read(tandaDipilihProvider.notifier)
                        .pilih(kunciTanda(t)),
                    child: const SizedBox.expand(),
                  ),
                ),
          ],
        );
      },
    );
  }
}
