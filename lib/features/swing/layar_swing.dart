import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/saham_terpilih.dart';
import '../../core/idx/kode_saham.dart';
import 'analisa_b/analisa_b_notifier.dart';
import 'analisa_b/format_analisa_b.dart';
import 'analisa_b/dialog_konfirmasi_b.dart';
import 'analisa_b/panel_permintaan_hari_ini.dart';
import 'analisa_b/panel_yang_terjadi.dart';
import 'analisa_b/tampilan_analisa_naik.dart';
import 'daftar_saham_swing.dart';
import 'data_swing.dart';
import 'jurnal/bar_sub_tab_swing.dart';
import 'jurnal/layar_jurnal.dart';
import 'panel_donat_riwayat.dart';
import 'panel_hasil_analisa.dart';
import 'panel_minta_analisa.dart';

/// Ukuran tata letak Analisa swing (Lampiran C.10), dalam piksel logis.
abstract final class UkuranSwing {
  /// Lebar kolom "Pilih saham" (DD74).
  static const double lebarDaftar = 280;

  /// Lebar kolom kanan (data, donat, riwayat).
  static const double lebarKanan = 340;

  /// Tinggi kolom kanan terkecil agar Riwayat mengisi sisanya; di bawahnya
  /// kolom digulir. USULAN.
  static const double tinggiKananPenuh = 880;

  /// Tinggi panel Riwayat bila kolom kanan digulir. USULAN.
  static const double tinggiRiwayatPendek = 320;

  /// Jarak antarpanel.
  static const double jarak = 6;
}

/// Halaman Analisa swing untuk saham terpilih (DD74): pilih saham 280 | panel
/// analisa (fleksibel) | data yang dipakai, hasil selesai, riwayat 340.
///
/// Rute `/swing` memakai saham terpilih global (sama dengan Utama, Detail, dan
/// bar perintah), bukan `/swing/:kode` seperti di panduan, supaya semua
/// halaman tetap mengikuti satu saham terpilih (keputusan yang sama dengan
/// P11). Analisa bisa diminta manual (menyalin kalimat permintaan ke Claude
/// Code) atau otomatis lewat tombol "Analisa dengan Claude" (versi B desktop,
/// PUTUSAN 15 Des 2026).
///
/// Dua sub tab (state lokal, bukan rute): "Analisa" (halaman di atas) dan
/// "Jurnal dan evaluasi".
class LayarSwing extends ConsumerStatefulWidget {
  /// Membuat layar.
  const LayarSwing({super.key});

  @override
  ConsumerState<LayarSwing> createState() => _LayarSwingState();
}

class _LayarSwingState extends ConsumerState<LayarSwing> {
  SubTabSwing _tab = SubTabSwing.analisa;

  void _pilihTab(SubTabSwing tab) => setState(() => _tab = tab);

  @override
  Widget build(BuildContext context) {
    // DD47: "Lihat di" meminta sub tab tertentu.
    ref.listen(mintaSubTabSwingProvider, (_, minta) {
      if (minta != null) _pilihTab(minta.tab);
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            UkuranSwing.jarak,
            UkuranSwing.jarak,
            UkuranSwing.jarak,
            0,
          ),
          child: BarSubTabSwing(tab: _tab, onPilih: _pilihTab),
        ),
        Expanded(
          child: switch (_tab) {
            SubTabSwing.analisa => const _IsiAnalisa(),
            SubTabSwing.jurnal => LayarJurnal(
              onBukaAnalisa: () => _pilihTab(SubTabSwing.analisa),
            ),
          },
        ),
      ],
    );
  }
}

class _IsiAnalisa extends ConsumerWidget {
  const _IsiAnalisa();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kode = ref.watch(sahamTerpilihProvider);
    // DD80 dan DD81: selama keadaan analisa di laptop (atau belum ada
    // analisa), kolom kanan berisi permintaan dan langkahnya.
    final terbaru = ref.watch(swingTerbaruProvider(kode));
    final laptop =
        !isIndeks(kode) &&
        ((terbaru.hasValue && terbaru.value == null) ||
            tickerAnalisaB(ref.watch(analisaBProvider)) == kode);
    const j = UkuranSwing.jarak;
    return Padding(
      padding: const EdgeInsets.all(j),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(
            width: UkuranSwing.lebarDaftar,
            child: DaftarSahamSwing(),
          ),
          const SizedBox(width: j),
          Expanded(
            child: LapisanAnalisaNaik(
              child: LapisanKonfirmasiAnalisaB(
                child: LayoutBuilder(
                  builder: (context, batas) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: batas.maxHeight),
                      child: PanelAnalisa(kode: kode),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: j),
          SizedBox(
            width: UkuranSwing.lebarKanan,
            // Jendela tinggi: Riwayat mengisi sisanya (kanvas 07). Jendela
            // pendek: kolom digulir dan Riwayat diberi tinggi tetap supaya
            // tidak tergencet di bawah judulnya.
            child: LayoutBuilder(
              builder: (context, batas) {
                if (laptop) {
                  return const SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PanelPermintaanHariIni(selaluTampil: true),
                        PanelYangTerjadi(),
                      ],
                    ),
                  );
                }
                final penuh = batas.maxHeight >= UkuranSwing.tinggiKananPenuh;
                const riwayat = PanelRiwayatSwing();
                final kolom = Column(
                  mainAxisSize: penuh ? MainAxisSize.max : MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    PemeriksaanData(kode: kode),
                    const SizedBox(height: j),
                    const PanelPermintaanHariIni(),
                    const PanelDonatHasil(),
                    const SizedBox(height: j),
                    if (penuh)
                      const Expanded(child: riwayat)
                    else
                      const SizedBox(
                        height: UkuranSwing.tinggiRiwayatPendek,
                        child: riwayat,
                      ),
                  ],
                );
                return penuh ? kolom : SingleChildScrollView(child: kolom);
              },
            ),
          ),
        ],
      ),
    );
  }
}
