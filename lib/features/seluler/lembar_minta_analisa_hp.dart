/// Lembar konfirmasi permintaan analisa (artboard 24).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/data_status.dart' show waktuSekarangProvider;
import '../../core/format/format_angka.dart';
import '../../core/format/format_tanggal.dart';
import '../../core/ml/status_prediksi.dart';
import '../../core/seluler/analisa_otomatis.dart';
import '../../core/seluler/waktu_wib.dart';
import '../../core/status/freshness_status.dart';
import '../../core/swing/kalimat_permintaan.dart';
import '../../core/swing/teks_swing.dart';
import '../../data/repositories/permintaan_analisa_repository.dart';
import '../../data/seluler/providers_seluler.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import '../detail/broker/data_broker.dart';
import '../swing/data_swing.dart';
import '../swing/permintaan_swing.dart' show salinKeClipboard;
import '../utama/data_utama.dart';
import '../utama/ml/data_ml.dart';
import 'data_detail.dart';
import 'data_ihsg_seluler.dart';
import 'data_permintaan_hp.dart';

/// Membuka lembar untuk [kode].
void bukaLembarMinta(BuildContext context, String kode) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: WarnaSeluler.permukaan,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(BentukSeluler.radiusHero),
      ),
    ),
    builder: (_) => LembarMintaAnalisa(kode: kode),
  );
}

/// Isi lembar konfirmasi.
class LembarMintaAnalisa extends ConsumerStatefulWidget {
  /// Membuat lembar.
  const LembarMintaAnalisa({required this.kode, super.key});

  /// Kode saham.
  final String kode;

  @override
  ConsumerState<LembarMintaAnalisa> createState() => _LembarMintaState();
}

class _LembarMintaState extends ConsumerState<LembarMintaAnalisa> {
  bool _mengirim = false;
  KirimGagal? _galat;
  late bool _beriTahu =
      ref.read(pengaturanSelulerProvider)?.analisaBeriTahu ?? true;

  Future<void> _kirim({required bool bisaNotif}) async {
    setState(() {
      _mengirim = true;
      _galat = null;
    });
    final pesan = ScaffoldMessenger.of(context);
    var beri = bisaNotif && _beriTahu;
    if (beri) {
      final pengirim = ref.read(pengirimNotifikasiProvider)!;
      var boleh = false;
      try {
        boleh = await pengirim.diizinkan() || await pengirim.mintaIzin();
      } on Object {
        boleh = false;
      }
      if (!boleh) {
        beri = false;
        pesan.showSnackBar(
          const SnackBar(
            content: Text(
              'Notifikasi belum diizinkan; hasil hanya tampil di app.',
            ),
          ),
        );
      }
    }
    if (!mounted) return;
    try {
      await ref
          .read(permintaanAnalisaProvider.notifier)
          .kirim(widget.kode, beriTahu: beri);
      if (mounted) Navigator.of(context).pop();
    } on KirimGagal catch (e) {
      if (mounted) {
        setState(() {
          _mengirim = false;
          _galat = e;
        });
      }
    }
  }

  Future<void> _salin(DateTime tanggal) async {
    final pesan = ScaffoldMessenger.of(context);
    final lembar = Navigator.of(context);
    final ok = await salinKeClipboard(
      bangunKalimatPermintaan(widget.kode, tanggal),
    );
    lembar.pop();
    pesan.showSnackBar(
      SnackBar(content: Text(ok ? 'Kalimat disalin.' : 'Gagal menyalin.')),
    );
  }

  RingkasanIhsg? _ringkasan() {
    final data = ref.watch(dataDetailProvider(widget.kode)).value?.data;
    if (data == null || data.kode != widget.kode) return null;
    final sekarang = ref.watch(waktuSekarangProvider);
    return ringkasIhsg(
      data.bar,
      ref.watch(kesegaranProvider(widget.kode)).value,
      sekarang,
      refDateTerpercaya: refDateServerTerpercaya(
        ref.watch(lapisanCacheProvider),
        sekarang,
        widget.kode,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kode = widget.kode;
    final daftar = ref.watch(permintaanAnalisaProvider).value;
    final terpakai = daftar == null
        ? null
        : terpakaiHariIni(daftar, ref.watch(waktuSekarangProvider));
    final penuh = terpakai != null && terpakai >= batasHarianAnalisa;
    final tarif = ref.watch(tarifAnalisaProvider);
    final biaya = perkiraanBiayaRp(daftar ?? const [], tarif);
    final lama = ref.watch(swingTerbaruProvider(kode)).value;
    final bisaNotif =
        ref.watch(pengirimNotifikasiProvider) != null &&
        ref.watch(penjadwalLatarProvider) != null &&
        ref.watch(pengaturanSelulerProvider) != null;

    final r = _ringkasan();
    final tanggal = r?.tanggal;

    final prediksi = ref.watch(prediksiMlProvider(kode));
    final ml = prediksi.value?.firstOrNull;
    final statusMl = !prediksi.hasValue
        ? null
        : ml == null
        ? FreshnessStatus.kosong
        : statusPrediksi(
            tanggalPrediksi: ml.tradeDate,
            refDate:
                ref.watch(tanggalAcuanProvider) ??
                ref.watch(kesegaranProvider(kode)).value?.refDate,
          );
    final broker = ref.watch(infoBrokerProvider(kode)).value;
    final tanggalBroker = broker?.data?.tanggal;

    final tebal = HurufSeluler.isi(15, berat: FontWeight.w800);
    TextStyle redup(double u) => HurufSeluler.isi(u, warna: WarnaSeluler.teks2);
    const antar = SizedBox(height: 16);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Analisa $kode dengan Claude',
                    style: HurufSeluler.judul(24),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TombolBulat(
                ikon: JenisIkon.silang,
                label: 'Tutup',
                latar: WarnaSeluler.permukaan2,
                onTekan: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Claude membaca data di bawah, lalu menulis analisa baru ke Analisa '
            'swing.',
            style: redup(15),
          ),
          antar,
          Text(
            'Data yang dipakai',
            style: HurufSeluler.isi(
              13,
              berat: FontWeight.w700,
              warna: WarnaSeluler.teks3,
            ),
          ),
          const SizedBox(height: 8),
          _Kelompok([
            _BarisData(
              'Harga Yahoo',
              tanggal == null
                  ? teksKosong
                  : 'penutupan ${tanggalBursaPanjang(tanggal)}',
              r?.status,
            ),
            _BarisData(
              'Teknikal (MA, MACD, Stoch RSI, S/R)',
              'dihitung dari harga',
              r?.status,
            ),
            _BarisData(
              'Skor ML model aktif',
              !prediksi.hasValue
                  ? teksKosong
                  : ml == null
                  ? 'belum ada prediksi'
                  : 'prediksi ${formatTanggal(ml.tradeDate)}',
              statusMl,
            ),
            _BarisData(
              'Broker summary',
              tanggalBroker == null
                  ? teksKosong
                  : 'BIG dan RITEL, ${tanggalPendek(tanggalBroker)}',
              broker?.keadaan.status,
            ),
          ]),
          antar,
          _Kelompok([
            _BarisNilai(
              'Perkiraan waktu',
              Text(perkiraanAnalisa, style: tebal),
            ),
            _BarisNilai(
              'Biaya API, perkiraan',
              Text(teksBiaya(biaya), style: tebal),
            ),
            _BarisNilai(
              'Dipakai hari ini',
              Text(
                terpakai == null
                    ? teksKosong
                    : '${formatInt(terpakai)} dari '
                          '${formatInt(batasHarianAnalisa)}',
                style: tebal,
              ),
            ),
          ]),
          antar,
          Text(
            lama == null
                ? 'Analisa baru jadi baris baru di Analisa swing dan tercatat di '
                      'Jurnal.'
                : 'Analisa ${tanggalPendek(lama.tanggal)} tidak dihapus. Analisa '
                      'baru jadi baris baru yang menggantikannya, jadi hasil yang '
                      'lama tetap tercatat di Jurnal.',
            style: redup(14),
          ),
          if (bisaNotif) ...[
            const SizedBox(height: 8),
            MergeSemantics(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Beri tahu saat selesai', style: tebal),
                        Text(
                          'Notifikasi walau app ditutup',
                          style: HurufSeluler.isi(
                            13,
                            warna: WarnaSeluler.teks3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _beriTahu,
                    activeThumbColor: WarnaSeluler.dasar,
                    activeTrackColor: WarnaSeluler.lavender,
                    onChanged: (v) {
                      setState(() => _beriTahu = v);
                      ref
                          .read(pengaturanSelulerProvider)
                          ?.aturAnalisaBeriTahu(v)
                          .ignore();
                    },
                  ),
                ],
              ),
            ),
          ],
          if (penuh) ...[
            antar,
            Text(
              '${formatInt(batasHarianAnalisa)} dari '
              '${formatInt(batasHarianAnalisa)} analisa hari ini terpakai. Batas '
              'dibuka lagi besok 00.00 WIB. Cara lama (salin kalimat) tetap bisa '
              'dipakai.',
              style: HurufSeluler.isi(
                15,
                berat: FontWeight.w700,
                warna: WarnaSeluler.kunyit,
              ),
            ),
          ],
          if (_galat != null) ...[
            antar,
            Text(
              _galat!.pesan,
              style: HurufSeluler.isi(
                15,
                berat: FontWeight.w700,
                warna: WarnaSeluler.turun,
              ),
            ),
            if (_galat!.sudahBerjalan) ...[
              const SizedBox(height: 8),
              TombolPil(
                label: 'Lihat kemajuan',
                latar: WarnaSeluler.permukaan2,
                teks: WarnaSeluler.teks,
                lebarPenuh: true,
                onTekan: () => Navigator.of(context).pop(),
              ),
            ],
          ],
          antar,
          TombolPil(
            label: _mengirim ? 'Mengirim…' : 'Kirim permintaan',
            lebarPenuh: true,
            tinggi: 56,
            onTekan: _mengirim || penuh
                ? null
                : () => _kirim(bisaNotif: bisaNotif),
          ),
          const SizedBox(height: 8),
          TombolPil(
            label: 'Salin kalimat saja, cara lama',
            latar: WarnaSeluler.permukaan2,
            teks: WarnaSeluler.teks2,
            lebarPenuh: true,
            onTekan: tanggal == null ? null : () => _salin(tanggal),
          ),
        ],
      ),
    );
  }
}

/// Kotak berisi baris-baris bergaris.
class _Kelompok extends StatelessWidget {
  const _Kelompok(this.baris);

  final List<Widget> baris;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      color: WarnaSeluler.permukaan2,
      borderRadius: BorderRadius.circular(BentukSeluler.radiusKartu),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < baris.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: WarnaSeluler.garis),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: baris[i],
          ),
        ],
      ],
    ),
  );
}

class _BarisData extends StatelessWidget {
  const _BarisData(this.judul, this.keterangan, this.status);

  final String judul;
  final String keterangan;

  /// Null = belum diketahui.
  final FreshnessStatus? status;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 6,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(judul, style: HurufSeluler.isi(15, berat: FontWeight.w700)),
            Text(
              keterangan,
              style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
            ),
          ],
        ),
        status == null
            ? Text(teksKosong, style: HurufSeluler.isi(15))
            : TagStatus(status!),
      ],
    ),
  );
}

class _BarisNilai extends StatelessWidget {
  const _BarisNilai(this.judul, this.nilai);

  final String judul;
  final Widget nilai;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 4,
      children: [
        Text(judul, style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2)),
        nilai,
      ],
    ),
  );
}
