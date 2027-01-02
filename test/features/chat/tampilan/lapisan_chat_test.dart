import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/features/shell/bar_status.dart';
import 'package:zystock/core/chat/konstanta_chat.dart';
import 'package:zystock/core/chat/letak_chat.dart';
import 'package:zystock/core/chat/model_chat.dart';
import 'package:zystock/core/chat/pembaca_stream.dart';
import 'package:zystock/core/swing/analisa_b/penyebab_gagal.dart';
import 'package:zystock/features/swing/analisa_b/dialog_path_claude.dart';
import 'package:zystock/ui/tema/zy_zoom.dart';
import 'package:zystock/features/chat/tampilan/keadaan_tampilan_chat.dart';

import 'rakitan_chat.dart';

void main() {
  testWidgets('CH17: tombol 56 px, 16 dari kanan dan dari bar status', (
    tester,
  ) async {
    final r = RakitanChat();
    await r.pasang(tester);
    final kotak = tester.getRect(wadahChat);
    expect(kotak.size, const Size(56, 56));
    expect(kotak.right, 1440 - 16);
    expect(kotak.bottom, 900 - BarStatus.tinggi - 16);
    expect(isianChat, findsNothing);
  });

  testWidgets('klik membuka kotak 380 x 560 dengan sudut yang sama, lewat '
      'animasi', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await tester.tap(tombolChat);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final tengah = tester.getRect(wadahChat);
    expect(tengah.width, inExclusiveRange(56, 380));
    expect(tengah.right, 1440 - 16);
    expect(tengah.bottom, 900 - BarStatus.tinggi - 16);
    // Isinya sudah disusun pada ukuran akhir, hanya dipotong.
    expect(tester.getSize(find.byKey(const Key('isi-chat'))).width, 376);
    await tester.pumpAndSettle();
    expect(tester.getSize(wadahChat), const Size(380, 560));
    expect(find.text('Tanya Claude'), findsOneWidget);
    expect(find.text('Mau tanya apa soal saham?'), findsOneWidget);
    expect(fokusChat, 'isian chat');
  });

  testWidgets('gerak dikurangi: kotak langsung tampil', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester, tanpaGerak: true);
    await tester.tap(tombolChat);
    await tester.pump();
    expect(tester.getSize(wadahChat), const Size(380, 560));
  });

  testWidgets('tombol mengambang membuka chat umum, tidak terikat saham', (
    tester,
  ) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.ketukTombol(tester);
    expect(find.text('Mau tanya apa soal saham?'), findsOneWidget);
    expect(find.text('Tanya apa saja soal saham'), findsOneWidget);
    expect(find.text('Data BBCA'), findsNothing);
    expect(aksiChat('Kembali ke chat umum'), findsNothing);
    // Tanpa tombol pilihan saham: kodenya diketik sendiri.
    expect(find.text('BBCA'), findsNothing);
    expect(find.text('IHSG'), findsNothing);
    await r.tulis(tester, 'Apa itu RSI?');
    expect(r.penjalan.permintaan.single.teks, isNot(contains('data BBCA')));
    await r.jawab(tester, 'Indikator.');
  });

  testWidgets('chip saham di judul mengembalikan ke chat umum', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    expect(find.text('Data BBCA'), findsOneWidget);
    await tester.tap(aksiChat('Kembali ke chat umum'));
    await tester.pumpAndSettle();
    expect(find.text('Mau tanya apa soal saham?'), findsOneWidget);
    expect(find.text('Data BBCA'), findsNothing);
  });

  testWidgets('ditutup di chat saham, dibuka lagi: kembali ke chat umum', (
    tester,
  ) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.tap(aksiChat('Tutup (Esc)'));
    await tester.pumpAndSettle();
    await r.ketukTombol(tester);
    expect(find.text('Mau tanya apa soal saham?'), findsOneWidget);
  });

  testWidgets(
    'jawaban saham selesai selagi tertutup: tombol membuka chat itu',
    (tester) async {
      final r = RakitanChat();
      await r.pasang(tester);
      await r.buka(tester);
      await r.tulis(tester, 'harga?');
      await tester.tap(aksiChat('Tutup (Esc)'));
      await tester.pumpAndSettle();
      await r.jawab(tester, 'Selesai.');
      await r.ketukTombol(tester);
      expect(memuat('Selesai.'), findsOneWidget);
      expect(find.text('Data BBCA'), findsOneWidget);
    },
  );

  testWidgets('model dipilih di bawah kolom tulis, disimpan, dan dipakai', (
    tester,
  ) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.ketukTombol(tester);
    expect(aksiChat('Model Sonnet, sedang dipakai'), findsOneWidget);
    await tester.tap(aksiChat('Pakai model Haiku'));
    await tester.pumpAndSettle();
    expect(aksiChat('Model Haiku, sedang dipakai'), findsOneWidget);
    expect(r.modelTersimpan, [ModelClaudeChat.haiku]);
    await r.tulis(tester, 'Apa itu RSI?');
    expect(r.penjalan.permintaan.single.model, ModelClaudeChat.haiku);
    await r.jawab(tester, 'Indikator.');
  });

  testWidgets('Esc menutup dan fokus kembali ke tombol', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(tester.getSize(wadahChat), const Size(56, 56));
    expect(isianChat, findsNothing);
    expect(fokusChat, 'tombol chat');
  });

  testWidgets('Esc tetap menutup sesudah mengklik di dalam kotak', (
    tester,
  ) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.tap(
      find.text('Mau tanya apa soal BBCA?'),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(isianChat, findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  testWidgets('Esc menutup juga saat kolom tulis mati', (tester) async {
    final r = RakitanChat(claudeAda: false);
    await r.pasang(tester);
    await r.buka(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(isianChat, findsNothing);
  });

  testWidgets('Enter mengirim; Shift+Enter tidak', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.enterText(isianChat, 'halo');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pumpAndSettle();
    expect(r.penjalan.permintaan, isEmpty);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(r.penjalan.permintaan.single.teks, endsWith('halo'));
    expect(tester.widget<TextField>(isianChat).controller!.text, isEmpty);
  });

  testWidgets('saran pertanyaan langsung terkirim', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.tap(find.text('Ringkas kondisi teknikal BBCA'));
    await tester.pumpAndSettle();
    expect(
      r.penjalan.permintaan.single.teks,
      endsWith('Ringkas kondisi teknikal BBCA'),
    );
  });

  testWidgets('menjawab: menunggu, teks bertahap, tombol hentikan, lalu label '
      'data', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'harga?');
    expect(find.textContaining('Membaca data BBCA'), findsOneWidget);
    expect(aksiChat('Hentikan jawaban'), findsOneWidget);
    expect(aksiChat('Kirim (Enter)'), findsNothing);
    await r.kirim(tester, const ChatPotongan('Harga **naik'));
    expect(memuat('Harga naik'), findsOneWidget);
    expect(memuat('*'), findsNothing);
    expect(find.textContaining('Menulis jawaban'), findsOneWidget);
    await r.jawab(tester, 'Harga **naik** sekarang.');
    expect(memuat('Harga naik sekarang.'), findsOneWidget);
    expect(
      find.text('Data penutupan 17 Nov 2026 · angka ada di data'),
      findsOneWidget,
    );
    expect(aksiChat('Hentikan jawaban'), findsNothing);
    expect(aksiChat('Salin jawaban'), findsOneWidget);
  });

  testWidgets('hentikan: potongan disimpan dan diberi tanda', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'harga?');
    await r.kirim(tester, const ChatPotongan('Baru separuh'));
    await tester.tap(aksiChat('Hentikan jawaban'));
    await tester.pumpAndSettle();
    expect(memuat('Baru separuh'), findsOneWidget);
    expect(
      find.text('Dihentikan. Jawaban di atas belum lengkap.'),
      findsOneWidget,
    );
  });

  testWidgets('CH9: angka yang tidak ada di data diberi "?" dan peringatan', (
    tester,
  ) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'gimana?');
    await r.jawab(tester, 'Area berikutnya sekitar 7.650.');
    expect(memuat('7.650 ?'), findsOneWidget);
    expect(
      find.text(
        'Cek dulu: 7.650 tidak ada di data app. Bisa jadi hasil hitungan '
        'Claude.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('angka ada di data'), findsNothing);
  });

  testWidgets('tutup saat menjawab: jawaban jalan terus, lencana "menjawab…" '
      'lalu "1 jawaban"', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'harga?');
    await tester.tap(aksiChat('Tutup (Esc)'));
    await tester.pumpAndSettle();
    expect(find.text('menjawab…'), findsOneWidget);
    await r.jawab(tester, 'Selesai.');
    expect(find.text('menjawab…'), findsNothing);
    expect(find.text('1 jawaban'), findsOneWidget);
    await r.buka(tester);
    expect(find.text('1 jawaban'), findsNothing);
    expect(memuat('Selesai.'), findsOneWidget);
  });

  testWidgets('CH4: di chat saham lain kirim nonaktif dengan keterangan', (
    tester,
  ) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'harga?');
    r.wadah.read(tampilanChatProvider.notifier).bahas('BBRI');
    await tester.pumpAndSettle();
    expect(find.text('Mau tanya apa soal BBRI?'), findsOneWidget);
    expect(find.text('Masih menjawab chat BBCA'), findsOneWidget);
    await r.tulis(tester, 'kalau ini?');
    expect(r.penjalan.permintaan, hasLength(1));
    expect(tester.widget<TextField>(isianChat).controller!.text, 'kalau ini?');
    // Draf tiap saham terpisah.
    r.wadah.read(tampilanChatProvider.notifier).bahas('BBCA');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(isianChat).controller!.text, isEmpty);
    expect(memuat('harga?'), findsOneWidget);
  });

  testWidgets('draf tidak hilang saat kotak ditutup', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.enterText(isianChat, 'belum dikirim');
    await tester.tap(aksiChat('Tutup (Esc)'));
    await tester.pumpAndSettle();
    await r.buka(tester);
    expect(
      tester.widget<TextField>(isianChat).controller!.text,
      'belum dikirim',
    );
  });

  testWidgets('gagal: tag penyebab dan "Kirim ulang"', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'harga?');
    await r.kirim(
      tester,
      const ChatGagal(rincian: 'mentah', penyebab: PenyebabGagal.langganan),
    );
    expect(find.text('BATAS LANGGANAN PENUH'), findsOneWidget);
    expect(
      find.text(rincianGagalChat(PenyebabGagal.langganan)),
      findsOneWidget,
    );
    await tester.tap(find.text('Kirim ulang'));
    await tester.pumpAndSettle();
    expect(r.penjalan.permintaan, hasLength(2));
    expect(find.text('BATAS LANGGANAN PENUH'), findsNothing);
  });

  testWidgets('dimatikan: claude.exe tidak ada, kolom mati, "Buka pengaturan" '
      'membuka dialog', (tester) async {
    final r = RakitanChat(claudeAda: false);
    await r.pasang(tester);
    expect(
      aksiChat('Chat Claude dimatikan, buka untuk melihat sebabnya'),
      findsOneWidget,
    );
    await r.buka(tester);
    expect(find.text('CLAUDE CODE TIDAK DITEMUKAN'), findsOneWidget);
    expect(tester.widget<TextField>(isianChat).enabled, isFalse);
    expect(
      find.text('Chat dimatikan sampai Claude Code ditemukan'),
      findsOneWidget,
    );
    await tester.tap(find.text('Buka pengaturan'));
    await tester.pumpAndSettle();
    expect(find.byType(DialogPathClaude), findsOneWidget);
  });

  testWidgets('baris data: status, lalu buka tutup daftar sumbernya', (
    tester,
  ) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    expect(find.text('Data BBCA'), findsOneWidget);
    expect(find.text('● SEGAR'), findsOneWidget);
    expect(find.text('penutupan 17 Nov 2026'), findsOneWidget);
    expect(find.text('Berita'), findsNothing);
    await tester.tap(find.text('Data BBCA'));
    await tester.pumpAndSettle();
    expect(find.text('Berita'), findsOneWidget);
    expect(find.text('○ DIMATIKAN'), findsOneWidget);
    expect(find.text('tidak ikut ke chat'), findsOneWidget);
    await tester.tap(find.text('Data BBCA'));
    await tester.pumpAndSettle();
    expect(find.text('Berita'), findsNothing);
  });

  testWidgets('CH8: data basi disebut BASI di baris atas chat', (tester) async {
    final r = RakitanChat()..basi = true;
    await r.pasang(tester);
    await r.buka(tester);
    expect(find.text('◔ BASI'), findsOneWidget);
    expect(find.text('bar terakhir 17 Nov 2026'), findsOneWidget);
  });

  testWidgets('riwayat: daftar, ukuran "-", buka chat lama', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'pertanyaan lama');
    await r.jawab(tester, 'jawaban lama');
    await tester.tap(aksiChat('Chat baru'));
    await tester.pumpAndSettle();
    expect(memuat('jawaban lama'), findsNothing);
    await tester.tap(aksiChat('Riwayat chat'));
    await tester.pumpAndSettle();
    expect(find.text('Riwayat chat'), findsOneWidget);
    expect(find.text('1 chat · -'), findsOneWidget);
    expect(find.text('17 Nov 20.00 · 2 pesan'), findsOneWidget);
    expect(
      find.text('Hanya chat tentang BBCA. Riwayatnya disimpan di laptop ini.'),
      findsOneWidget,
    );
    await tester.tap(find.text('pertanyaan lama'));
    await tester.pumpAndSettle();
    expect(memuat('jawaban lama'), findsOneWidget);
    expect(find.text('Tanya Claude'), findsOneWidget);
  });

  testWidgets('CH14: hapus selalu lewat konfirmasi', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'satu');
    await r.jawab(tester, 'ok');
    await tester.tap(aksiChat('Riwayat chat'));
    await tester.pumpAndSettle();
    await tester.tap(aksiChat('Hapus chat ini'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus "satu"?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(await r.riwayat.daftar('BBCA'), hasLength(1));
    await tester.tap(find.text('Hapus semua'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus semua chat BBCA?'), findsOneWidget);
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(await r.riwayat.daftar('BBCA'), isEmpty);
    expect(find.text('Belum ada chat tentang BBCA.'), findsOneWidget);
    expect(find.text('Hapus semua'), findsNothing);
  });

  testWidgets('CH14: hapus yang gagal sebagian menyebut apa yang tersisa', (
    tester,
  ) async {
    final r = RakitanChat(riwayat: RiwayatTerkunci());
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'satu');
    await r.jawab(tester, 'ok');
    await tester.tap(aksiChat('Riwayat chat'));
    await tester.pumpAndSettle();
    await tester.tap(aksiChat('Hapus chat ini'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus'));
    await tester.pumpAndSettle();
    expect(
      find.text('Sebagian belum terhapus: sesi abc. Coba hapus lagi.'),
      findsOneWidget,
    );
  });

  testWidgets('perbesar 640 x 720, disimpan, dan bisa dikecilkan', (
    tester,
  ) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.tap(aksiChat('Perbesar'));
    await tester.pumpAndSettle();
    expect(tester.getSize(wadahChat), const Size(640, 720));
    expect(r.tersimpan.single.besar, isTrue);
    await tester.tap(aksiChat('Kecilkan'));
    await tester.pumpAndSettle();
    expect(tester.getSize(wadahChat), const Size(380, 560));
  });

  testWidgets('jendela kecil: kotak tidak keluar layar', (tester) async {
    final r = RakitanChat(letak: const LetakChat(besar: true));
    await r.pasang(tester, ukuran: const Size(520, 480));
    await r.buka(tester);
    final k = tester.getRect(wadahChat);
    expect(k.left, greaterThanOrEqualTo(16));
    expect(k.top, greaterThanOrEqualTo(16));
    expect(k.right, lessThanOrEqualTo(520 - 16));
    expect(k.bottom, lessThanOrEqualTo(480 - BarStatus.tinggi - 16));
    expect(tester.takeException(), isNull);
  });

  testWidgets('1280 x 720 pada zoom terbesar: semua keadaan tanpa overflow', (
    tester,
  ) async {
    final r = RakitanChat(letak: const LetakChat(besar: true));
    final zoom = pilihanZoom.last;
    await r.pasang(tester, ukuran: Size(1280 / zoom, 720 / zoom));
    await r.buka(tester);
    expect(tester.takeException(), isNull);
    await r.tulis(tester, 'harga?');
    await r.jawab(tester, 'Ditutup **8.000**, area 7.650.');
    await tester.tap(find.text('Data BBCA'));
    await tester.tap(aksiChat('Riwayat chat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus semua'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('geser kurang dari 5 px tetap dianggap klik', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    final g = await tester.startGesture(
      tester.getCenter(tombolChat),
      kind: PointerDeviceKind.mouse,
    );
    await g.moveBy(const Offset(-3, 0));
    await g.up();
    await tester.pumpAndSettle();
    expect(isianChat, findsOneWidget);
    expect(r.tersimpan, isEmpty);
  });

  testWidgets('geser: menempel ke sisi terdekat, posisinya disimpan, kotak '
      'membuka di sisi itu', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    final g = await tester.startGesture(
      tester.getCenter(tombolChat),
      kind: PointerDeviceKind.mouse,
    );
    await g.moveBy(const Offset(-900, -200));
    await tester.pump();
    expect(tester.getRect(wadahChat).left, 1440 - 16 - 56 - 900);
    await g.up();
    await tester.pumpAndSettle();
    expect(isianChat, findsNothing, reason: 'geser bukan klik');
    final k = tester.getRect(wadahChat);
    expect(k.left, 16);
    expect(k.bottom, 900 - BarStatus.tinggi - 16 - 200);
    expect(r.tersimpan.single, const LetakChat(kiri: true, naik: 200));
    await r.buka(tester);
    expect(tester.getRect(wadahChat).left, 16);
  });

  testWidgets('tombol bisa dibuka dengan keyboard', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(isianChat, findsOneWidget);
  });

  testWidgets('daftar pesan mengikuti teks baru hanya bila di bagian bawah', (
    tester,
  ) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'panjang?');
    ScrollPosition posisi() =>
        tester.widget<SingleChildScrollView>(gulirChat).controller!.position;
    final panjang = List.filled(60, 'baris panjang').join('\n\n');
    await r.kirim(tester, ChatPotongan(panjang));
    expect(posisi().maxScrollExtent, greaterThan(0));
    expect(posisi().pixels, posisi().maxScrollExtent);
    posisi().jumpTo(0);
    await tester.pump();
    await r.kirim(tester, const ChatPotongan('\n\nlagi'));
    expect(posisi().pixels, 0);
    posisi().jumpTo(posisi().maxScrollExtent);
    await tester.pump();
    await r.kirim(tester, const ChatPotongan('\n\nterus'));
    expect(posisi().pixels, posisi().maxScrollExtent);
  });

  testWidgets('area pesan menyempit: tetap di bagian bawah', (tester) async {
    final r = RakitanChat();
    await r.pasang(tester);
    await r.buka(tester);
    await r.tulis(tester, 'panjang?');
    await r.jawab(tester, List.filled(60, 'baris panjang').join('\n\n'));
    ScrollPosition posisi() =>
        tester.widget<SingleChildScrollView>(gulirChat).controller!.position;
    expect(posisi().pixels, posisi().maxScrollExtent);
    await tester.tap(find.text('Data BBCA'));
    await tester.pumpAndSettle();
    expect(posisi().pixels, posisi().maxScrollExtent);
  });
}
