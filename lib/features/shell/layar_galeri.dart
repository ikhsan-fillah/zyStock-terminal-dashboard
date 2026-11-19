import 'package:flutter/material.dart';

import '../../core/status/freshness_status.dart';
import '../../ui/komponen/zy_button.dart';
import '../../ui/komponen/zy_change_text.dart';
import '../../ui/komponen/zy_command_bar.dart';
import '../../ui/komponen/zy_empty_state.dart';
import '../../ui/komponen/zy_honest_warning.dart';
import '../../ui/komponen/zy_icon_button.dart';
import '../../ui/komponen/zy_kv_row.dart';
import '../../ui/komponen/zy_panel.dart';
import '../../ui/komponen/zy_status_tag.dart';
import '../../ui/komponen/zy_tag.dart';
import '../../ui/komponen/zy_toggle_group.dart';
import '../../ui/tema/zy_colors.dart';
import '../../ui/tema/zy_text.dart';

/// Galeri sistem desain (rute debug `/galeri`). Data tetap, setara artboard
/// "Sistem desain" di kanvas. Hanya terdaftar di mode debug.
class LayarGaleri extends StatefulWidget {
  /// Membuat galeri.
  const LayarGaleri({super.key});

  @override
  State<LayarGaleri> createState() => _LayarGaleriState();
}

class _LayarGaleriState extends State<LayarGaleri> {
  String _rentang = '90H';
  String _broker = 'semua';

  static const double _lebarKartu = 340;

  static const List<(String, Color)> _palet = [
    ('bg0', ZyColors.bg0),
    ('bg1', ZyColors.bg1),
    ('panel', ZyColors.panel),
    ('rowSel', ZyColors.rowSel),
    ('line', ZyColors.line),
    ('lineControl', ZyColors.lineControl),
    ('text', ZyColors.text),
    ('textBright', ZyColors.textBright),
    ('dim', ZyColors.dim),
    ('mute', ZyColors.mute),
    ('up', ZyColors.up),
    ('down', ZyColors.down),
    ('warn', ZyColors.warn),
    ('accent', ZyColors.accent),
    ('ml', ZyColors.ml),
    ('tp2', ZyColors.tp2),
    ('volUp', ZyColors.volUp),
    ('volDown', ZyColors.volDown),
  ];

  /// Hex RGB dari [Color], dibaca dari nilainya (bukan ditulis tangan).
  static String _hex(Color c) =>
      '#${c.toARGB32().toRadixString(16).toUpperCase().padLeft(8, '0').substring(2)}';

  Widget _kartu(String judul, Widget isi, {double lebar = _lebarKartu}) =>
      SizedBox(width: lebar, child: ZyPanel(judul: judul, child: isi));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(36),
        child: Container(
          color: ZyColors.bg1,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              const Text('zyStock', style: ZyText.judulIsi),
              const SizedBox(width: 12),
              Text('Sistem desain (debug)', style: ZyText.isiTabel.copyWith(color: ZyColors.dim)),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.start,
          children: [
            _kartu(
              'Palet',
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (nama, warna) in _palet)
                    SizedBox(
                      width: 96,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 28,
                            decoration: BoxDecoration(
                              color: warna,
                              border: Border.all(color: ZyColors.lineControl),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(nama, style: ZyText.isiTabelRapat),
                          Text(_hex(warna), style: ZyText.catatan),
                        ],
                      ),
                    ),
                ],
              ),
              lebar: 340,
            ),
            _kartu(
              'Tipografi',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('BBCA', style: ZyText.kodeBesar),
                  const Text('9.875', style: ZyText.hargaBesar),
                  const Text('Judul isi 13 sans', style: ZyText.judulIsi),
                  const Text('1.234,56  angka kunci 13 mono', style: ZyText.angkaKunci),
                  const Text('Isi tabel 12 sans', style: ZyText.isiTabel),
                  const Text('1.234.567  isi tabel 12 mono', style: ZyText.isiTabelAngka),
                  const Text('Isi tabel rapat 11,5', style: ZyText.isiTabelRapat),
                  const Text('JUDUL PANEL 11', style: ZyText.panelJudul),
                  const Text('Catatan dan sumber 10,5', style: ZyText.catatan),
                  Text('Glif: ▲ ▼ ◆ ● ◐ ○ ✓ ✗ − +', style: ZyText.isiTabel.copyWith(color: ZyColors.dim)),
                ],
              ),
            ),
            _kartu(
              'Tag kesegaran (FreshnessStatus)',
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final s in FreshnessStatus.values) ZyStatusTag(s),
                  const ZyStatusTag(FreshnessStatus.basi, label: 'BASI · 1 hari'),
                ],
              ),
            ),
            _kartu(
              'Semua varian tag',
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final v in ZyTagVarian.values) ZyTag(v),
                ],
              ),
            ),
            _kartu(
              'ZyChangeText',
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ZyKvRow(
                    label: 'Naik',
                    nilaiWidget: ZyChangeText(arah: ZyArah.naik, besaran: '1,25%'),
                  ),
                  ZyKvRow(
                    label: 'Turun',
                    nilaiWidget: ZyChangeText(arah: ZyArah.turun, besaran: '0,80%'),
                  ),
                  ZyKvRow(
                    label: 'Nol',
                    nilaiWidget: ZyChangeText(arah: ZyArah.nol, besaran: '0,00%'),
                  ),
                  ZyKvRow(
                    label: 'Tidak ada data',
                    nilaiWidget: ZyChangeText(arah: ZyArah.kosong),
                  ),
                ],
              ),
            ),
            _kartu(
              'ZyKvRow (ringkasan teknikal)',
              const Column(
                children: [
                  ZyKvRow(label: 'Tutup vs MA20', nilai: '+2,14%'),
                  ZyKvRow(label: 'RSI 14', nilai: '58,3'),
                  ZyKvRow(label: 'ATR 14', nilai: '182'),
                  ZyKvRow(label: 'Volume vs rata² 20h', nilai: '1,32×'),
                  ZyKvRow(label: 'Support / Resist 20h', nilai: '9.450 / 10.100', tinggi: 24),
                  ZyKvRow(label: 'Skor ML', nilai: '-'),
                ],
              ),
            ),
            _kartu(
              'Tombol',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ZyButton(label: 'Utama', varian: ZyButtonVarian.utama, onPressed: () {}),
                      ZyButton(label: 'Sekunder', onPressed: () {}),
                      ZyButton(label: 'Toggle terpilih', selected: true, onPressed: () {}),
                      ZyButton(label: 'Toggle', selected: false, onPressed: () {}),
                      ZyButton(label: 'Kecil', kecil: true, onPressed: () {}),
                      const ZyButton(label: 'Nonaktif', onPressed: null),
                      ZyIconButton(
                        ikon: Icons.close,
                        semanticLabel: 'Hapus BBCA dari watchlist',
                        onPressed: () {},
                      ),
                      ZyIconButton(
                        ikon: Icons.add,
                        semanticLabel: 'Tambah saham',
                        onPressed: () {},
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text('Rentang chart', style: ZyText.catatan),
                  const SizedBox(height: 4),
                  ZyToggleGroup<String>(
                    items: const [
                      ZyToggleItem('60H', '60H'),
                      ZyToggleItem('90H', '90H'),
                      ZyToggleItem('120H', '120H'),
                    ],
                    value: _rentang,
                    kecil: true,
                    onChanged: (v) => setState(() => _rentang = v),
                  ),
                  const SizedBox(height: 8),
                  ZyToggleGroup<String>(
                    items: const [
                      ZyToggleItem('semua', 'Semua broker'),
                      ZyToggleItem('asing', 'Asing'),
                    ],
                    value: _broker,
                    onChanged: (v) => setState(() => _broker = v),
                  ),
                ],
              ),
            ),
            _kartu(
              'ZyHonestWarning',
              const ZyHonestWarning(
                pesan: 'n kecil: hanya 14 sinyal historis. Jangan dibaca sebagai peluang pasti.',
              ),
            ),
            _kartu(
              'ZyEmptyState (tiap status)',
              Column(
                children: [
                  for (final s in FreshnessStatus.values) ...[
                    ZyEmptyState(
                      judul: 'Contoh: ${s.label.toLowerCase()}',
                      penjelasan: 'Penjelasan singkat untuk status ${s.label.toLowerCase()}.',
                      status: s,
                    ),
                    const SizedBox(height: 6),
                  ],
                ],
              ),
            ),
            _kartu(
              'ZyCommandBar',
              const ZyCommandBar(
                placeholder: 'Ketik kode atau perintah — mis. BBCA, BBCA GP, SWING BBCA',
              ),
            ),
            SizedBox(
              width: _lebarKartu,
              height: 120,
              child: ZyPanel(
                judul: 'ZyPanel gulir',
                aksi: const ZyTag(ZyTagVarian.info, label: 'TINGGI TETAP'),
                child: Column(
                  children: [
                    for (var i = 1; i <= 12; i++)
                      ZyKvRow(label: 'Baris $i', nilai: '${i * 111}'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
