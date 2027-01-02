// Tahap D1 desain desktop: token warna (DD10), gaya huruf (DD11), judul dan
// bingkai panel (DD12 sampai DD14), dan tombol pilihan (DD15).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/ui/komponen/zy_button.dart';
import 'package:zystock/ui/komponen/zy_panel.dart';
import 'package:zystock/ui/tema/zy_colors.dart';
import 'package:zystock/ui/tema/zy_text.dart';

const _isi = Key('isi');

Future<void> _pasang(WidgetTester tester, Widget anak) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 300, child: anak),
      ),
    ),
  ),
);

/// Jarak dari tepi atas panel ke isi: garis 1 px ditambah tinggi judul.
double _atasIsi(WidgetTester tester) =>
    tester.getTopLeft(find.byKey(_isi)).dy -
    tester.getTopLeft(find.byType(ZyPanel)).dy;

BoxDecoration _hias(WidgetTester tester, Finder dalam) =>
    tester
            .widget<Container>(
              find
                  .descendant(of: dalam, matching: find.byType(Container))
                  .first,
            )
            .decoration!
        as BoxDecoration;

ZyPanel _panel({double? tinggiJudul, TextStyle? gayaJudul}) => ZyPanel(
  judul: 'Kondisi pasar',
  tinggiJudul: tinggiJudul ?? ZyPanel.tinggiJudulBawaan,
  gayaJudul: gayaJudul ?? ZyText.judulPanel,
  padding: EdgeInsets.zero,
  child: const SizedBox(key: _isi, height: 40),
);

void main() {
  test('DD10: token warna baru', () {
    expect(ZyColors.tabPasif, const Color(0xFFA9B6C6));
    expect(ZyColors.tabAktif, const Color(0xFFFFFFFF));
    expect(ZyColors.kotakDalam, const Color(0xFF0B1117));
    expect(ZyColors.naikTinggiGaris, const Color(0xFF6A5A9E));
    expect(ZyColors.suksesLatar, const Color(0xFF0F2119));
    expect(ZyColors.suksesGaris, const Color(0xFF1F4A35));
  });

  test('DD11: gaya huruf baru', () {
    void cek(TextStyle g, double ukuran, FontWeight tebal, Color warna) {
      expect(g.fontFamily, ZyText.sans);
      expect(g.fontSize, ukuran);
      expect(g.fontWeight, tebal);
      expect(g.color, warna);
      expect(g.letterSpacing, isNull);
    }

    cek(ZyText.judulPanel, 12.5, FontWeight.w600, ZyColors.text);
    cek(ZyText.judulPanelBesar, 14, FontWeight.w600, ZyColors.text);
    cek(ZyText.keterangan, 11.5, FontWeight.w400, ZyColors.dim);
    cek(ZyText.tab, 12.5, FontWeight.w400, ZyColors.tabPasif);
    cek(ZyText.tabTerpilih, 12.5, FontWeight.w600, ZyColors.tabAktif);
    expect(ZyText.labelStatus.fontSize, 11.5);
    expect(ZyText.labelStatus.fontWeight, FontWeight.w600);
  });

  test('DD17: gaya teks terkecil 11 px, tag 10 px', () {
    for (final g in [
      ZyText.catatan,
      ZyText.keterangan,
      ZyText.panelJudul,
      ZyText.isiTabelRapat,
    ]) {
      expect(g.fontSize, greaterThanOrEqualTo(11));
    }
    expect(ZyText.tag.fontSize, 10);
  });

  testWidgets('DD12: judul ditulis seperti kalimat', (tester) async {
    await _pasang(tester, _panel());

    expect(find.text('KONDISI PASAR'), findsNothing);
    expect(
      tester.widget<Text>(find.text('Kondisi pasar')).style,
      ZyText.judulPanel,
    );
    // Label panel tergabung dengan teks di dalamnya, jadi dicocokkan awalannya.
    expect(find.bySemanticsLabel(RegExp('^Kondisi pasar')), findsWidgets);
  });

  testWidgets('DD13: latar panel, garis line, sudut 3 px', (tester) async {
    await _pasang(tester, _panel());

    final hias = _hias(tester, find.byType(ZyPanel));
    expect(hias.color, ZyColors.panel);
    expect(hias.borderRadius, BorderRadius.circular(3));
    expect((hias.border! as Border).top.color, ZyColors.line);
  });

  testWidgets('DD14: tinggi judul bawaan 33 dan mengikuti parameter', (
    tester,
  ) async {
    await _pasang(tester, _panel());
    expect(_atasIsi(tester), 34);

    for (final tinggi in [31.0, 35.0, 37.0, 47.0]) {
      await _pasang(tester, _panel(tinggiJudul: tinggi));
      expect(_atasIsi(tester), tinggi + 1);
    }
  });

  testWidgets('DD11: gaya judul Pemindai bisa diganti', (tester) async {
    await _pasang(tester, _panel(gayaJudul: ZyText.judulPanelBesar));

    expect(
      tester.widget<Text>(find.text('Kondisi pasar')).style,
      ZyText.judulPanelBesar,
    );
  });

  testWidgets('panel tinggi tak terbatas setinggi isinya', (tester) async {
    await _pasang(tester, SingleChildScrollView(child: _panel()));

    expect(tester.getSize(find.byType(ZyPanel)).height, 1 + 33 + 40 + 1);
  });

  testWidgets('panel tinggi terbatas: isi digulir', (tester) async {
    await _pasang(
      tester,
      const SizedBox(
        height: 120,
        child: ZyPanel(judul: 'Panjang', child: SizedBox(height: 400)),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(ZyPanel)).height, 120);
    expect(
      find.descendant(
        of: find.byType(ZyPanel),
        matching: find.byType(SingleChildScrollView),
      ),
      findsOneWidget,
    );
  });

  testWidgets('DD15: tombol pilihan', (tester) async {
    for (final terpilih in [false, true]) {
      await _pasang(
        tester,
        ZyButton(label: 'MA20', selected: terpilih, onPressed: () {}),
      );
      final hias = _hias(tester, find.byType(ZyButton));
      final gaya = tester.widget<Text>(find.text('MA20')).style!;

      expect(hias.borderRadius, BorderRadius.circular(3));
      expect(
        (hias.border! as Border).top.color,
        terpilih ? ZyColors.accent : ZyColors.lineControl,
      );
      expect(gaya.color, terpilih ? ZyColors.text : ZyColors.dim);
      expect(gaya.fontWeight, FontWeight.w400);
      if (terpilih) expect(hias.color, ZyColors.rowSel);
    }
  });

  testWidgets('DD15: tombol pilihan kecil setinggi 22, tombol aksi tetap', (
    tester,
  ) async {
    await _pasang(
      tester,
      ZyButton(label: '7D', kecil: true, selected: false, onPressed: () {}),
    );
    expect(tester.getSize(find.byType(ZyButton)).height, 22);

    await _pasang(
      tester,
      ZyButton(label: '+ Tambah', kecil: true, onPressed: () {}),
    );
    expect(tester.getSize(find.byType(ZyButton)).height, 20);
    expect(
      tester.widget<Text>(find.text('+ Tambah')).style!.color,
      ZyColors.textBright,
    );
  });
}
