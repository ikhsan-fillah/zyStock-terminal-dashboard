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
import '../../core/seluler/intip.dart';
import '../../core/status/freshness_status.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/penanda_arah.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'data_intip.dart';
import 'data_tab_ihsg.dart';
import 'grafik_ihsg.dart' show PelukisGaris;
import 'panel_saring_ihsg.dart' show bukaDetail;
import 'panel_watchlist_ihsg.dart' show teksSwingKartu;
import 'mekar_seluler.dart';

/// Membuka Intip untuk [kode]. [sebelumBukaDetail] dipakai pemanggil yang
/// berada di lembar, untuk menutupnya sebelum Detail dibuka.
Future<void> tampilkanIntip(
  BuildContext context,
  String kode, {
  VoidCallback? sebelumBukaDetail,
}) {
  return showGeneralDialog<void>(
    context: context,
    useRootNavigator: true,
    barrierDismissible: true,
    barrierLabel: 'Tutup Intip',
    barrierColor: WarnaSeluler.tirai,
    transitionDuration: const Duration(milliseconds: 140),
    transitionBuilder: (_, animasi, _, anak) =>
        FadeTransition(opacity: animasi, child: anak),
    pageBuilder: (dialog, _, _) => SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            BentukSeluler.tepi,
            96,
            BentukSeluler.tepi,
            BentukSeluler.tepi,
          ),
          // KM1: "Buka Detail" mekar dari kotak kartu Intip.
          child: SumberMekar(
            kode: kode,
            child: IsiIntip(
              kode,
              onBukaDetail: (ref) {
                // Diukur selagi kartunya masih ada.
                bukaDetail(context, ref, kode);
                Navigator.of(dialog).pop();
                sebelumBukaDetail?.call();
              },
            ),
          ),
        ),
      ),
    ),
  );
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
