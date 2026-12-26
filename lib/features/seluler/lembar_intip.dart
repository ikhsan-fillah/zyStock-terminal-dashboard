/// Intip (UX4a): kartu di atas layar yang dibuka dengan tekan lama pada kotak
/// Peta panas, kartu Watchlist saya, atau baris Saring saham. Hanya membaca
/// data yang sudah ada di repositori dan cache; nilai yang tidak ada ditulis
/// "-" (aturan d). Ketuk di luar kartu atau tombol kembali menutupnya.
///
/// Nama emiten belum ada di kontrak data (PERLU DICEK), jadi tidak ditulis.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/broker/kategori_broker.dart';
import '../../core/format/format_angka.dart';
import '../../core/seluler/gerak.dart';
import '../../core/seluler/intip.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/gerak_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_intip.dart';
import 'data_tab_ihsg.dart';
import 'gerak_getar.dart';
import 'lembar_seluler.dart' show SimulasiLangsung;
import 'grafik_ihsg.dart' show PelukisGaris;
import 'panel_saring_ihsg.dart' show bukaDetail;
import 'panel_watchlist_ihsg.dart' show teksSwingKartu;
import 'mekar_seluler.dart';

/// Membuka Intip untuk [kode]. [titik] adalah titik sentuh di layar; null
/// (dibuka pembaca layar) berarti mekar dari tengah kartu.
/// [sebelumBukaDetail] dipakai pemanggil yang berada di lembar, untuk
/// menutupnya sebelum Detail dibuka.
Future<void> tampilkanIntip(
  BuildContext context,
  String kode, {
  Offset? titik,
  VoidCallback? sebelumBukaDetail,
}) {
  final wadah = ProviderScope.containerOf(context);
  final penuh =
      wadah.read(sakelarGerakPenuhProvider) &&
      !MediaQuery.disableAnimationsOf(context); // GD6
  wadah.read(getarProvider)(JenisGetar.jadi); // GD5
  return Navigator.of(context, rootNavigator: true).push(
    _RuteIntip(
      pemanggil: context,
      kode: kode,
      titik: titik,
      penuh: penuh,
      sebelumBukaDetail: sebelumBukaDetail,
    ),
  );
}

/// Kunci bingkai yang memotong kartu Intip menjadi lingkaran (IT2).
const kunciBingkaiIntip = Key('bingkai-intip');

/// IT2 dan IT4. Lingkaran mekar dari titik sentuh di atas tirai; ditutup
/// lewat tirai, tombol Tutup, atau tombol kembali.
class _RuteIntip extends PopupRoute<void> {
  _RuteIntip({
    required this.pemanggil,
    required this.kode,
    required this.titik,
    required this.penuh,
    required this.sebelumBukaDetail,
  });

  final BuildContext pemanggil;
  final String kode;
  final Offset? titik;
  final bool penuh;
  final VoidCallback? sebelumBukaDetail;

  final _kotak = GlobalKey();

  /// Ditutup tanpa gerak: Detail sedang mekar dari kartu ini.
  bool _langsung = false;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => 'Tutup Intip';

  @override
  Duration get transitionDuration => const Duration(milliseconds: 460);

  @override
  AnimationController createAnimationController() =>
      AnimationController.unbounded(vsync: navigator!, debugLabel: debugLabel);

  @override
  Simulation createSimulation({required bool forward}) {
    final akhir = forward ? 1.0 : 0.0;
    if (!penuh || _langsung) return SimulasiLangsung(akhir);
    return PegasSeluler.halaman.createSimulation(
      start: controller!.value,
      end: akhir,
    );
  }

  // IT2: tirai 0,62 q.
  @override
  Widget buildModalBarrier() => AnimatedBuilder(
    animation: animation!,
    builder: (context, _) => ModalBarrier(
      color: WarnaSeluler.tirai.withValues(
        alpha: 0.62 * jepit(animation!.value, 0, 1),
      ),
      semanticsLabel: barrierLabel,
    ),
  );

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => SafeArea(
    child: Align(
      alignment: Alignment.topCenter,
      child: SingleChildScrollView(
        // Ketukan di sekitar kartu sampai ke tirai (IT4).
        hitTestBehavior: HitTestBehavior.deferToChild,
        padding: const EdgeInsets.fromLTRB(
          BentukSeluler.tepi,
          96,
          BentukSeluler.tepi,
          BentukSeluler.tepi,
        ),
        child: KeyedSubtree(
          key: _kotak,
          child: ClipPath(
            key: kunciBingkaiIntip,
            clipper: _KlipIntip(
              animation,
              titik,
              () => _kotak.currentContext?.findRenderObject() as RenderBox?,
            ),
            // KM1: "Buka Detail" mekar dari kotak kartu Intip.
            child: SumberMekar(
              kode: kode,
              child: IsiIntip(
                kode,
                onBukaDetail: (ref) {
                  // Diukur selagi kartunya masih ada.
                  bukaDetail(pemanggil, ref, kode);
                  _langsung = true;
                  Navigator.of(context).pop();
                  sebelumBukaDetail?.call();
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// IT2: jari-jari = q x jarak ke sudut terjauh.
class _KlipIntip extends CustomClipper<Path> {
  _KlipIntip(this.q, this.titik, this.kotak) : super(reclip: q);

  final Animation<double> q;
  final Offset? titik;
  final RenderBox? Function() kotak;

  @override
  Path getClip(Size size) {
    // Sudah terbuka: bayangan kartu tidak ikut terpotong.
    if (q.value >= 1) return Path()..addRect((Offset.zero & size).inflate(100));
    final t = titik;
    final pusat = t == null
        ? size.center(Offset.zero)
        : kotak()?.globalToLocal(t) ?? size.center(Offset.zero);
    final jari =
        jepit(q.value, 0, 1) *
        jariIntip(pusat.dx, pusat.dy, size.width, size.height);
    return Path()..addOval(Rect.fromCircle(center: pusat, radius: jari));
  }

  @override
  bool shouldReclip(_KlipIntip lama) => lama.q != q || lama.titik != titik;
}

/// Isi kartu Intip.
class IsiIntip extends ConsumerWidget {
  /// Membuat isi. [onBukaDetail] dipanggil dengan `ref` saat "Buka Detail"
  /// diketuk (pemanggil menutup kartu dan membuka Detail).
  const IsiIntip(this.kode, {required this.onBukaDetail, super.key});

  /// Kode saham.
  final String kode;

  /// Aksi "Buka Detail".
  final void Function(WidgetRef ref) onBukaDetail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final k = ref.watch(kartuSahamProvider(kode));
    final stoch = ref.watch(stochSahamProvider(kode));
    final saya =
        ref.watch(kodeWatchlistBrokerProvider).value?.contains(kode) ?? false;

    final kosong = !k.memuat && k.status == FreshnessStatus.kosong;
    final mati = !k.memuat && k.status == FreshnessStatus.dimatikan;
    final tanpaAngka = kosong || mati;
    final sebab = kosong ? 'harga belum terambil' : 'sumber harga dimatikan';
    final arah = tanpaAngka ? null : ArahHarga.dari(k.persen);
    final harga = k.memuat ? '…' : formatHarga(tanpaAngka ? null : k.tutup);

    final cukup = k.kategori?.cukup ?? false;
    final big = arah7dIntip(k.kategori?.big, cukup: cukup);
    final ritel = arah7dIntip(k.kategori?.ritel, cukup: cukup);
    final analisa = teksSwingKartu(k) ?? teksKosong;
    final k20 = stoch.value;
    final teksStoch = stoch.isLoading && !stoch.hasValue
        ? 'Stoch RSI memuat'
        : teksStochIntip(k20);
    final teksZona = stoch.hasValue ? teksZonaStochIntip(k20) : teksKosong;

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: 'Intip $kode',
      child: Material(
        color: WarnaSeluler.permukaan,
        elevation: 12,
        borderRadius: BorderRadius.circular(BentukSeluler.radiusHero),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(kode, style: HurufSeluler.judul(40, tinggi: 1)),
                  if (!k.memuat) TagStatus(k.status),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    harga,
                    style: HurufSeluler.judul(32, berat: FontWeight.w700),
                  ),
                  if (tanpaAngka)
                    Text(
                      sebab,
                      style: HurufSeluler.isi(
                        13,
                        berat: FontWeight.w700,
                        warna: WarnaSeluler.teks3,
                      ),
                    )
                  else
                    TeksPerubahan(persen: k.persen, ukuran: 16),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 52,
                child: tanpaAngka || k.deret.length < 2
                    ? Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          teksKosong,
                          style: HurufSeluler.isi(
                            15,
                            warna: WarnaSeluler.teks3,
                          ),
                        ),
                      )
                    : CustomPaint(
                        size: const Size.fromHeight(52),
                        painter: PelukisGaris(
                          k.deret,
                          tebal: 2.4,
                          warna: arah?.warna ?? WarnaSeluler.teks2,
                        ),
                      ),
              ),
              const SizedBox(height: 4),
              Text(
                '$jumlahBarMini hari bursa terakhir',
                style: HurufSeluler.isi(
                  12,
                  berat: FontWeight.w600,
                  warna: WarnaSeluler.teks3,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: _SelKategori('BIG 7D', big)),
                  const SizedBox(width: 8),
                  Expanded(child: _SelKategori('RITEL 7D', ritel)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _Sel('Analisa', Text(analisa, style: _gayaSel)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TagSeluler(teksStoch),
                  TagSeluler(teksZona),
                  if (saya)
                    const TagSeluler(
                      'Watchlist saya',
                      latar: Colors.transparent,
                      warna: WarnaSeluler.lavender,
                      garis: WarnaSeluler.lavender,
                    ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    flex: 10,
                    child: TombolPil(
                      label: 'Tutup',
                      latar: WarnaSeluler.permukaan2,
                      teks: WarnaSeluler.teks,
                      lebarPenuh: true,
                      onTekan: () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 14,
                    child: TombolPil(
                      label: 'Buka Detail',
                      lebarPenuh: true,
                      onTekan: () => onBukaDetail(ref),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final TextStyle _gayaSel = HurufSeluler.isi(15, berat: FontWeight.w800);

/// Sel kecil berlabel di baris BIG, RITEL, Analisa.
class _Sel extends StatelessWidget {
  const _Sel(this.label, this.isi);

  final String label;
  final Widget isi;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: WarnaSeluler.permukaan2,
      borderRadius: BorderRadius.circular(BentukSeluler.radiusDalam),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: HurufSeluler.isi(
            12,
            berat: FontWeight.w600,
            warna: WarnaSeluler.teks3,
          ),
        ),
        isi,
      ],
    ),
  );
}

/// Sel arah kategori: ikon garis tren dan kata, tidak hanya warna (aturan f).
class _SelKategori extends StatelessWidget {
  const _SelKategori(this.label, this.arah);

  final String label;
  final ArahKategori arah;

  @override
  Widget build(BuildContext context) {
    final warna = switch (arah) {
      ArahKategori.akumulasi => WarnaSeluler.naik,
      ArahKategori.distribusi => WarnaSeluler.turun,
      ArahKategori.kosong => WarnaSeluler.teks,
    };
    final ikon = switch (arah) {
      ArahKategori.akumulasi => JenisIkon.trenNaik,
      ArahKategori.distribusi => JenisIkon.trenTurun,
      ArahKategori.kosong => null,
    };
    return _Sel(
      label,
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 4,
        children: [
          if (ikon != null)
            IkonSeluler(ikon, ukuran: 16, tebal: 2.6, warna: warna),
          Text(kataArahIntip(arah), style: _gayaSel.copyWith(color: warna)),
        ],
      ),
    );
  }
}
