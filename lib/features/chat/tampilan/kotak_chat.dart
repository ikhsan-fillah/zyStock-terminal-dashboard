/// Kotak chat: wadah beranimasi (tombol menjadi kotak) dan isinya.
library;

import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/chat/teks_tampilan_chat.dart';
import '../../../core/chat/letak_chat.dart';
import '../../../ui/tema/zy_colors.dart';
import 'baris_data_chat.dart';
import 'daftar_pesan_chat.dart';
import 'keadaan_tampilan_chat.dart';
import 'kepala_chat.dart';
import 'kolom_tulis_chat.dart';
import 'riwayat_tampil_chat.dart';

/// Tebal border gradasi (CH18).
const double _bingkai = 2;

/// Satu wadah untuk tombol bulat dan kotak. [t] 0 = tombol, 1 = kotak (sudah
/// diberi kurva); [w] nilai lurus yang sama, untuk memudarkan isi.
class WadahChat extends StatelessWidget {
  /// Membuat wadah.
  const WadahChat({
    required this.t,
    required this.w,
    required this.menutup,
    required this.mati,
    required this.kiri,
    required this.ukuranIsi,
    required this.tombol,
    this.isi,
    super.key,
  });

  final double t;
  final double w;
  final bool menutup;
  final bool mati;

  /// Menempel di sisi kiri.
  final bool kiri;

  /// Ukuran kotak penuh; isi disusun sebesar ini selama animasi, supaya teks
  /// tidak melipat ulang tiap frame.
  final Size ukuranIsi;
  final Widget tombol;
  final Widget? isi;

  // Menurut artboard 8: isi muncul sesudah bentuknya hampir jadi, dan hilang
  // duluan saat menutup; tombol kebalikannya.
  double get _alfaIsi =>
      menutup ? ((w - 0.7) / 0.3).clamp(0, 1) : ((w - 0.4) / 0.43).clamp(0, 1);

  double get _alfaTombol =>
      menutup ? ((0.5 - w) / 0.4).clamp(0, 1) : (1 - w / 0.25).clamp(0, 1);

  @override
  Widget build(BuildContext context) {
    final sudut = lerpDouble(ukuranTombolChat / 2, 8, t)!;
    final tepi = _bingkai * t;
    final warnaTombol = mati ? ZyColors.lineControl : ZyColors.chatTombol;
    final sisi = kiri ? Alignment.bottomLeft : Alignment.bottomRight;
    final lebarIsi = math.max(0.0, ukuranIsi.width - 2 * _bingkai);
    final tinggiIsi = math.max(0.0, ukuranIsi.height - 2 * _bingkai);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(sudut),
        color: t == 0 ? warnaTombol : null,
        // CH18: border gradasi 2 px dan cahaya.
        gradient: t == 0
            ? null
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: ZyColors.chatBingkai,
                stops: ZyColors.chatBingkaiLetak,
              ),
        boxShadow: mati && t == 0
            ? null
            : const [
                BoxShadow(
                  color: ZyColors.chatCahaya,
                  blurRadius: 22,
                  spreadRadius: 2,
                ),
              ],
      ),
      child: Padding(
        padding: EdgeInsets.all(tepi),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(math.max(0, sudut - tepi)),
          child: ColoredBox(
            color: Color.lerp(warnaTombol, ZyColors.chatBadan, t)!,
            child: Stack(
              children: [
                if (isi != null)
                  Positioned.fill(
                    child: OverflowBox(
                      alignment: sisi,
                      minWidth: lebarIsi,
                      maxWidth: lebarIsi,
                      minHeight: tinggiIsi,
                      maxHeight: tinggiIsi,
                      child: Opacity(
                        opacity: _alfaIsi,
                        child: SizedBox(
                          key: const Key('isi-chat'),
                          width: lebarIsi,
                          height: tinggiIsi,
                          child: isi,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  bottom: 0,
                  left: kiri ? 0 : null,
                  right: kiri ? null : 0,
                  child: IgnorePointer(
                    ignoring: t > 0,
                    child: Opacity(opacity: _alfaTombol, child: tombol),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Isi kotak untuk saham [kode].
class IsiKotakChat extends ConsumerWidget {
  /// Membuat isi.
  const IsiKotakChat({
    required this.kode,
    required this.claudeMati,
    required this.fokus,
    super.key,
  });

  final String kode;
  final bool claudeMati;

  /// Lingkup fokus kotak: fokus yang lepas dari kolom tulis (mis. klik di
  /// area pesan) tetap di dalamnya, supaya Esc tetap bekerja.
  final FocusScopeNode fokus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final riwayat = ref.watch(tampilanChatProvider.select((t) => t.riwayat));
    return CallbackShortcuts(
      bindings: {
        // CH17: Esc menutup.
        const SingleActivator(LogicalKeyboardKey.escape): ref
            .read(tampilanChatProvider.notifier)
            .tutup,
      },
      child: FocusScope(
        node: fokus,
        child: Material(
          type: MaterialType.transparency,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KepalaChat(kode: kode),
              if (kode != kodeChatUmum)
                BarisDataChat(key: ValueKey('data-$kode'), kode: kode),
              Expanded(
                child: riwayat
                    ? RiwayatTampilChat(kode: kode)
                    : DaftarPesanChat(kode: kode, claudeMati: claudeMati),
              ),
              KolomTulisChat(kode: kode, claudeMati: claudeMati),
            ],
          ),
        ),
      ),
    );
  }
}
