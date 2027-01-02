import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/model_chat.dart';
import 'package:zystock/core/chat/panel_chat.dart';
import 'package:zystock/core/chat/perubahan_data.dart';

void main() {
  test('tiap panel punya tepat 3 saran pertanyaan', () {
    for (final p in PanelChat.values) {
      expect(p.saran('^JKSE'), hasLength(3), reason: p.nama);
      expect(p.saran('^JKSE').toSet(), hasLength(3), reason: p.nama);
    }
  });

  test('pesan dari panel menyebut nama panel sebelum pertanyaan', () {
    final teks = susunPesanChat(
      pertanyaan: 'apa ini?',
      panel: 'Broker summary',
    );
    expect(
      teks,
      'Pertanyaan tentang panel: Broker summary\n\nPertanyaan:\napa ini?',
    );
  });

  test('isi panel ikut, di atas keterangan panel', () {
    final teks = susunPesanChat(
      pertanyaan: 'apa ini?',
      panel: 'Status data hari ini',
      isiPanel: 'Harga: segar',
    );
    expect(teks.indexOf('Harga: segar'), 0);
    expect(teks.indexOf('Pertanyaan tentang panel:'), greaterThan(0));
  });

  test('panel dan sertakan data tersimpan di riwayat', () {
    final p = PesanChat(
      jenis: JenisPesanChat.pengguna,
      status: StatusPesanChat.selesai,
      teks: 'apa ini?',
      waktu: DateTime(2026, 11, 17),
      gambar: 'a.png',
      panel: 'Teknikal',
      denganData: false,
    );
    final balik = PesanChat.fromJson(p.toJson());
    expect(balik.panel, 'Teknikal');
    expect(balik.denganData, isFalse);
  });
}
