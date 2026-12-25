import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/format_jawaban.dart';

/// Bentuk ringkas: paragraf "P:...", daftar "D:a|b", tebal dalam [..].
List<String> _ringkas(String teks, {bool jalan = false}) {
  String isi(List<PotonganJawaban> p) =>
      p.map((x) => x.tebal ? '[${x.teks}]' : x.teks).join();
  return [
    for (final b in uraiJawaban(teks, masihBerjalan: jalan))
      switch (b) {
        BlokParagraf() => 'P:${isi(b.isi)}',
        BlokDaftar() => 'D:${b.butir.map(isi).join('|')}',
      },
  ];
}

void main() {
  test('paragraf, tebal, dan daftar', () {
    expect(
      _ringkas('Saran: **tunggu** dulu.\n\n- S1 **5.425**\n- R1 5.950\n\nSip.'),
      ['P:Saran: [tunggu] dulu.', 'D:S1 [5.425]|R1 5.950', 'P:Sip.'],
    );
  });

  test('daftar langsung sesudah paragraf; baris tunggal tetap dipisah', () {
    expect(_ringkas('Level:\n- satu\n- dua\nJadi begitu.'), [
      'P:Level:',
      'D:satu|dua',
      'P:Jadi begitu.',
    ]);
    expect(_ringkas('baris satu\nbaris dua'), ['P:baris satu\nbaris dua']);
  });

  test('minus sebenarnya dan angka negatif bukan daftar', () {
    expect(_ringkas('−21,45 histogram'), ['P:−21,45 histogram']);
    expect(_ringkas('-21 bukan daftar'), ['P:-21 bukan daftar']);
  });

  test('saat berjalan, penanda belum lengkap tidak tampil sebagai bintang', () {
    expect(_ringkas('Ini **pen', jalan: true), ['P:Ini [pen]']);
    expect(_ringkas('Ini **', jalan: true), ['P:Ini ']);
    expect(_ringkas('Ini *', jalan: true), ['P:Ini ']);
    expect(_ringkas('Ini **tebal*', jalan: true), ['P:Ini [tebal]']);
    expect(_ringkas('- a **b', jalan: true), ['D:a [b]']);
    expect(_ringkas('Level:\n-', jalan: true), ['P:Level:']);
  });

  test('sesudah selesai, penanda tak berpasangan tampil apa adanya', () {
    expect(_ringkas('2 ** 3'), ['P:2 ** 3']);
    expect(_ringkas('catatan *'), ['P:catatan *']);
  });

  test('judul, tautan, dan kode tampil sebagai teks biasa', () {
    expect(_ringkas('# Judul'), ['P:# Judul']);
    expect(_ringkas('[situs](https://x.y) `kode`'), [
      'P:[situs](https://x.y) `kode`',
    ]);
  });

  test('teks kosong tidak menghasilkan blok', () {
    expect(_ringkas(''), isEmpty);
    expect(_ringkas('\n\n'), isEmpty);
  });
}
