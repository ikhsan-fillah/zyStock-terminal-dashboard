import 'package:zystock/core/seluler/notifikasi_bursa.dart';
import 'package:zystock/core/seluler/ringkasan_malam.dart';
import 'package:zystock/data/seluler/pengirim_notifikasi.dart';
import 'package:zystock/data/seluler/tugas_latar.dart';

/// Pengirim notifikasi tiruan yang mencatat panggilan.
class PengirimTiruan implements PengirimNotifikasi {
  PengirimTiruan({this.izin = true, this.setujuSaatDiminta = true});

  bool izin;
  final bool setujuSaatDiminta;
  int dimintaIzin = 0;
  int masuk = 0;
  int dihapus = 0;
  final List<RingkasanMalam> terkirim = [];
  void Function(TujuanNotifikasi)? saatDitekan;

  @override
  Future<bool> diizinkan() async => izin;

  @override
  Future<bool> mintaIzin() async {
    dimintaIzin++;
    return izin = setujuSaatDiminta;
  }

  @override
  Future<void> bukaPengaturan() async {}

  @override
  Future<void> ringkasan(RingkasanMalam r, {bool uji = false}) async {
    terkirim.add(r);
  }

  @override
  Future<void> masukUlang() async => masuk++;

  final List<NotifikasiBursa> bursaTerkirim = [];
  bool gagalBursa = false;

  @override
  Future<void> bursa(NotifikasiBursa n) async {
    if (gagalBursa) throw StateError('gagal tampil');
    bursaTerkirim.add(n);
  }

  final List<({String kode, String judul, String isi})> analisaTerkirim = [];

  @override
  Future<void> analisa(
    String kode, {
    required String judul,
    required String isi,
  }) async => analisaTerkirim.add((kode: kode, judul: judul, isi: isi));

  @override
  Future<void> hapusSemua() async => dihapus++;

  @override
  Future<TujuanNotifikasi?> dengarkan(
    void Function(TujuanNotifikasi) saatDitekan,
  ) async {
    this.saatDitekan = saatDitekan;
    return null;
  }
}

/// Penjadwal tiruan.
class PenjadwalTiruan implements PenjadwalLatar {
  final List<String> catatan = [];

  @override
  Future<void> jadwalkan() async => catatan.add('jadwalkan');

  @override
  Future<void> batalkan() async => catatan.add('batalkan');

  @override
  Future<void> ujiSekarang() async => catatan.add('uji');

  @override
  Future<void> pantauAnalisa() async => catatan.add('pantau analisa');

  @override
  Future<void> batalkanPantauAnalisa() async => catatan.add('batal pantau');
}
