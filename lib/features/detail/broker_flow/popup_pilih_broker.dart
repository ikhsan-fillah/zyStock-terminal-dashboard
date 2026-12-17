/// Popup pilih broker (D3): cari, filter, dan daftar yang bisa digulir.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/broker/flow/daftar_popup.dart';
import '../../../core/broker/flow/pilihan_flow.dart';
import '../../../core/broker/flow/seri_flow.dart';
import '../../../ui/komponen/zy_button.dart';
import '../../../ui/komponen/zy_focusable.dart';
import '../../../ui/komponen/zy_text_field.dart';
import '../../../ui/tema/zy_colors.dart';
import '../../../ui/tema/zy_text.dart';
import '../broker/format_broker.dart' show arahNet, teksNetLot;
import 'chart_broker_flow.dart' show warnaGaris;

/// Popup pilih broker. Tetap terbuka setelah memilih; ditutup dengan Batal
/// atau Esc (Esc USULAN).
class PopupPilihBroker extends StatefulWidget {
  /// Membuat popup.
  const PopupPilihBroker({
    required this.seri,
    required this.pilihan,
    required this.onAlih,
    required this.onTutup,
    this.pesan,
    super.key,
  });

  /// Lebar popup.
  static const double lebar = 312;

  /// Data rentang aktif.
  final SeriBrokerFlow seri;

  /// Garis terpilih.
  final PilihanFlow pilihan;

  /// Dipanggil saat baris diklik, dengan kunci garis.
  final ValueChanged<String> onAlih;

  /// Menutup popup.
  final VoidCallback onTutup;

  /// Pesan peringatan (mis. garis penuh), null bila tidak ada.
  final String? pesan;

  @override
  State<PopupPilihBroker> createState() => _PopupState();
}

class _PopupState extends State<PopupPilihBroker> {
  String _cari = '';
  FilterFlow _filter = FilterFlow.semua;

  @override
  Widget build(BuildContext context) {
    final daftar = daftarPopup(widget.seri, cari: _cari, filter: _filter);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): widget.onTutup,
      },
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: 'Pilih broker',
        child: Material(
          color: ZyColors.bg1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(4),
            side: const BorderSide(color: ZyColors.lineControl),
          ),
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ZyTextField(
                        label: 'Cari broker',
                        labelTampak: false,
                        hint: 'Cari kode broker…',
                        tinggi: 26,
                        autofocus: true,
                        onChanged: (v) => setState(() => _cari = v),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ZyButton(label: 'Batal', onPressed: widget.onTutup),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    for (final f in FilterFlow.values) ...[
                      ZyButton(
                        label: f.label,
                        kecil: true,
                        selected: f == _filter,
                        semanticLabel: f.tersedia
                            ? 'Filter ${f.label}'
                            : 'Filter ${f.label}, belum tersedia',
                        onPressed: f.tersedia
                            ? () => setState(() => _filter = f)
                            : null,
                      ),
                      const SizedBox(width: 4),
                    ],
                    const Spacer(),
                    Text(
                      '${daftar.jumlahBroker} broker',
                      style: ZyText.catatan,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Asing nonaktif: definisi broker asing belum ada.',
                  style: ZyText.catatan,
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: daftar.kosong
                      ? const Center(
                          child: Text(
                            'Tidak ada broker yang cocok dengan pencarian.',
                            textAlign: TextAlign.center,
                            style: ZyText.catatan,
                          ),
                        )
                      : ListView(
                          key: const ValueKey('daftar-broker-flow'),
                          children: [
                            ..._bagian('Kelompok', daftar.kelompok, daftar),
                            ..._bagian(
                              '▲ Akumulasi · net beli bersih',
                              daftar.akumulasi,
                              daftar,
                            ),
                            ..._bagian(
                              '▼ Distribusi · net jual bersih',
                              daftar.distribusi,
                              daftar,
                            ),
                          ],
                        ),
                ),
                if (widget.pesan != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      widget.pesan!,
                      key: const ValueKey('pesan-flow'),
                      style: ZyText.catatan.copyWith(color: ZyColors.warn),
                    ),
                  ),
                const SizedBox(height: 4),
                const Text(
                  'Klik baris untuk menambah atau mengganti garis.',
                  style: ZyText.catatan,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _bagian(String judul, List<BarisPopup> baris, DaftarPopup d) => [
    if (baris.isNotEmpty) ...[
      Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 2),
        child: Text(judul, style: ZyText.panelJudul),
      ),
      for (final b in baris)
        _Baris(
          key: ValueKey('baris-${b.kunci}'),
          baris: b,
          maks: d.maksMutlak,
          garis: widget.pilihan.garis
              .where((g) => g.kunci == b.kunci)
              .firstOrNull,
          onTap: () => widget.onAlih(b.kunci),
        ),
    ],
  ];
}

class _Baris extends StatelessWidget {
  const _Baris({
    required this.baris,
    required this.maks,
    required this.garis,
    required this.onTap,
    super.key,
  });

  final BarisPopup baris;
  final double maks;

  /// Garis terpilih untuk baris ini, null bila belum dipilih.
  final GarisFlow? garis;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final terpilih = garis != null;
    final warna = garis == null ? null : warnaGaris(garis!);
    final net = baris.net;
    final bagian = net == null || maks <= 0
        ? 0.0
        : (net.abs() / maks).clamp(0.0, 1.0);
    return ZyFocusable(
      selected: terpilih,
      semanticLabel:
          '${baris.label}, ${baris.tag}, ${teksNetLot(net)}. '
          '${terpilih ? 'Hapus dari grafik' : 'Tambah ke grafik'}',
      onTap: onTap,
      builder: (context, hover, _) => Container(
        height: 24,
        color: hover ? ZyColors.rowSel : null,
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: warna,
                borderRadius: BorderRadius.circular(2),
                border: Border.all(color: warna ?? ZyColors.mute),
              ),
              child: terpilih
                  ? const Icon(Icons.check, size: 10, color: ZyColors.bg0)
                  : null,
            ),
            const SizedBox(width: 6),
            SizedBox(
              // Muat "Big player" (10 huruf mono).
              width: 76,
              child: Text(
                baris.label,
                maxLines: 1,
                softWrap: false,
                style: ZyText.isiTabelAngka,
              ),
            ),
            SizedBox(
              width: 40,
              child: Text(baris.tag, style: ZyText.catatan),
            ),
            Expanded(
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: bagian,
                child: Container(height: 3, color: arahNet(net).warna),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              teksNetLot(net),
              style: ZyText.isiTabelAngka.copyWith(
                fontSize: 11,
                color: arahNet(net).warna,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
