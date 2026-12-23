import 'package:flutter_test/flutter_test.dart';
import 'package:zystock/core/chat/konstanta_chat.dart';
import 'package:zystock/core/chat/penyusun_data_chat.dart';
import 'package:zystock/core/chat/perubahan_data.dart';

DataChatTersusun _data({
  String awal = 'kepala',
  String? level = 'level 90',
  String akhir = 'sisanya',
  String tanggal = '2026-12-14',
}) => DataChatTersusun(
  awal: awal,
  level: level,
  akhir: akhir,
  tanggalAcuan: tanggal,
);

KeputusanData _kirim(
  DataChatTersusun baru, {
  DataChatTersusun? lama,
  bool sesiBaru = false,
}) => tentukanKirimData(
  data: baru,
  terakhir: lama == null ? null : sidikData(lama),
  sesiBaru: sesiBaru,
);

void main() {
  test('pesan pertama selalu membawa data, tanpa pemisah (CH8a)', () {
    final k = _kirim(_data(), sesiBaru: true);
    expect(k.jenis, JenisKirimData.penuh);
    expect(k.teks, 'kepala\n\nlevel 90\n\nsisanya');
    expect(k.pemisah, isFalse);
  });

  test('sesi baru pada chat lama: data penuh lagi', () {
    final k = _kirim(_data(), lama: _data(), sesiBaru: true);
    expect(k.jenis, JenisKirimData.penuh);
    expect(k.pemisah, isFalse);
  });

  test('tidak berubah: tidak dikirim', () {
    final k = _kirim(_data(), lama: _data());
    expect(k.jenis, JenisKirimData.tidakAda);
    expect(k.teks, isNull);
  });

  test('isi berubah, tanggal sama: DATA DIPERBARUI tanpa pemisah', () {
    final k = _kirim(_data(akhir: 'baru'), lama: _data());
    expect(k.jenis, JenisKirimData.diperbarui);
    expect(k.teks, 'DATA DIPERBARUI\n\nkepala\n\nlevel 90\n\nbaru');
    expect(k.pemisah, isFalse);
  });

  test('tanggal acuan berubah: pemisah muncul', () {
    final k = _kirim(
      _data(awal: 'kepala 15', tanggal: '2026-12-15'),
      lama: _data(),
    );
    expect(k.pemisah, isTrue);
    expect(k.sidik.tanggalAcuan, '2026-12-15');
  });

  test('hanya level berubah: kirim bagian level saja', () {
    final k = _kirim(_data(level: 'level 30'), lama: _data());
    expect(k.jenis, JenisKirimData.hanyaLevel);
    expect(k.teks, 'DATA DIPERBARUI\n\nlevel 30');
    expect(k.pemisah, isFalse);
  });

  test('sidik tahan disimpan dan dibaca lagi', () {
    final s = sidikData(_data());
    final t = SidikData.fromJson(s.toJson());
    expect([t.inti, t.level, t.tanggalAcuan], [s.inti, s.level, '2026-12-14']);
    expect(s.inti, isNot(sidikData(_data(akhir: 'x')).inti));
    expect(s.level, isNot(sidikData(_data(level: 'x')).level));
  });

  test('pertanyaan selalu di akhir, sesudah "Pertanyaan:" (CH8b)', () {
    final k = _kirim(_data(), sesiBaru: true);
    expect(
      susunPesanChat(pertanyaan: '  Tunggu?  ', data: k, riwayat: 'LAMA'),
      'kepala\n\nlevel 90\n\nsisanya\n\nLAMA\n\nPertanyaan:\nTunggu?',
    );
    expect(susunPesanChat(pertanyaan: 'Lanjut'), 'Pertanyaan:\nLanjut');
  });

  test('pertanyaan kosong atau lewat 4.000 karakter ditolak', () {
    expect(pertanyaanSah('   '), isFalse);
    expect(pertanyaanSah('a' * batasHurufPertanyaan), isTrue);
    expect(pertanyaanSah('a' * (batasHurufPertanyaan + 1)), isFalse);
    expect(() => susunPesanChat(pertanyaan: ' '), throwsArgumentError);
  });
}
