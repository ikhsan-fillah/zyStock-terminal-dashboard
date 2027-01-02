/// Tag status dan penghitung waktu permintaan analisa.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/seluler/analisa_otomatis.dart';
import '../../data/models/permintaan_analisa.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';

/// Tag berteks; warna bukan satu-satunya penanda.
class TagPermintaan extends StatelessWidget {
  /// Membuat tag. [teks] mengganti label status (mis. "Tidak lolos").
  const TagPermintaan(this.p, {this.teks, super.key});

  /// Permintaan.
  final PermintaanAnalisa p;

  /// Label pengganti.
  final String? teks;

  @override
  Widget build(BuildContext context) {
    final (latar, warna) = switch (p.status) {
      StatusPermintaan.antre || StatusPermintaan.berjalan => (
        WarnaSeluler.lavender,
        WarnaSeluler.dasar,
      ),
      StatusPermintaan.selesai => (WarnaSeluler.naikTipis, WarnaSeluler.naik),
      StatusPermintaan.gagal => (WarnaSeluler.turunTipis, WarnaSeluler.turun),
      StatusPermintaan.ditolak => (
        WarnaSeluler.kunyitTipis,
        WarnaSeluler.kunyit,
      ),
      StatusPermintaan.batal => (WarnaSeluler.permukaan2, WarnaSeluler.teks2),
    };
    return TagSeluler(
      teks ?? labelStatusPermintaan(p),
      latar: latar,
      warna: warna,
    );
  }
}

/// "1:12" sejak [sejak], diperbarui tiap detik.
class WaktuBerjalan extends StatefulWidget {
  /// Membuat penghitung.
  const WaktuBerjalan(this.sejak, {required this.bangun, super.key});

  /// Awal hitungan.
  final DateTime sejak;

  /// Tampilan untuk teks waktu.
  final Widget Function(String) bangun;

  @override
  State<WaktuBerjalan> createState() => _WaktuBerjalanState();
}

class _WaktuBerjalanState extends State<WaktuBerjalan> {
  late final Timer _pewaktu;

  @override
  void initState() {
    super.initState();
    _pewaktu = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _pewaktu.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = DateTime.now().difference(widget.sejak).inSeconds;
    final detik = d < 0 ? 0 : d;
    return widget.bangun(
      '${detik ~/ 60}:${(detik % 60).toString().padLeft(2, '0')}',
    );
  }
}
