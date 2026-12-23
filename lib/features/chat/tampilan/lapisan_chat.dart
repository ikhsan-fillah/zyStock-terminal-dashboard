/// Lapisan chat di atas isi halaman (CH17): letak, animasi, dan geser.
/// Hanya desktop; dipasang `ShellPage`, jadi tidak ada di layar login.
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../bersama/saham_terpilih.dart';
import '../../../core/chat/letak_chat.dart';
import '../../../core/idx/kode_saham.dart';
import '../../../data/analisa_b/deteksi_claude.dart';
import '../../shell/bar_status.dart';
import '../../shell/rute.dart';
import '../chat_notifier.dart';
import 'keadaan_tampilan_chat.dart';
import 'kotak_chat.dart';
import 'tombol_chat.dart';

const Curve _kurva = Cubic(.2, 0, 0, 1);

/// Lapisan selebar halaman; di luar tombol dan kotak, klik tetap tembus.
class LapisanChat extends ConsumerStatefulWidget {
  /// Membuat lapisan untuk rute [lokasi].
  const LapisanChat({required this.lokasi, super.key});

  final String lokasi;

  @override
  ConsumerState<LapisanChat> createState() => _LapisanChatState();
}

class _LapisanChatState extends ConsumerState<LapisanChat>
    with SingleTickerProviderStateMixin {
  late final AnimationController _gerak;
  final _fokusTombol = FocusNode(debugLabel: 'tombol chat');
  final _fokusKotak = FocusScopeNode(debugLabel: 'kotak chat');

  // Geser: titik tekan, letak tombol saat ditekan, dan letak sementaranya.
  Offset? _tekan;
  Offset _asal = Offset.zero;
  Offset? _seret;
  Size _layar = Size.zero;

  @override
  void initState() {
    super.initState();
    _gerak = AnimationController(
      vsync: this,
      duration: durasiAnimasiChat,
      value: ref.read(tampilanChatProvider).terbuka ? 1 : 0,
    );
  }

  @override
  void dispose() {
    _gerak.dispose();
    _fokusTombol.dispose();
    _fokusKotak.dispose();
    super.dispose();
  }

  void _animasikan(bool buka) {
    final tujuan = buka ? 1.0 : 0.0;
    // CH17: gerak dikurangi berarti tanpa animasi.
    if (MediaQuery.disableAnimationsOf(context)) {
      _gerak.value = tujuan;
    } else {
      unawaited(buka ? _gerak.forward() : _gerak.reverse());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Kolom tulis mengambil fokus sendiri; ini untuk saat ia mati.
      if (buka) {
        if (!_fokusKotak.hasFocus) _fokusKotak.requestFocus();
      } else {
        // CH17: fokus kembali ke tombol.
        _fokusTombol.requestFocus();
      }
    });
  }

  Offset _lokal(Offset global) =>
      (context.findRenderObject()! as RenderBox).globalToLocal(global);

  void _onTekan(PointerDownEvent e, KotakChat tombol) {
    if (e.buttons != kPrimaryButton) return;
    _tekan = _lokal(e.position);
    _asal = Offset(tombol.kiri, tombol.bawah);
  }

  void _onGerak(PointerMoveEvent e) {
    final awal = _tekan;
    if (awal == null) return;
    final d = _lokal(e.position) - awal;
    // CH17: geser baru dihitung sesudah 5 px.
    if (_seret == null && d.distance < ambangGeserChat) return;
    const tepi = jarakTepiChat + ukuranTombolChat;
    setState(() {
      _seret = Offset(
        math.max(jarakTepiChat, math.min(_asal.dx + d.dx, _layar.width - tepi)),
        math.max(
          BarStatus.tinggi + jarakTepiChat,
          math.min(_asal.dy - d.dy, _layar.height - tepi),
        ),
      );
    });
  }

  void _onLepas(PointerUpEvent e) {
    if (_tekan == null) return;
    _tekan = null;
    final seret = _seret;
    if (seret == null) return _buka();
    // CH17: menempel ke sisi terdekat, posisinya diingat.
    ref
        .read(letakChatProvider.notifier)
        .pasang(
          letakDilepas(
            kiri: seret.dx,
            bawah: seret.dy,
            lebarLayar: _layar.width,
            tinggiLayar: _layar.height,
            alas: BarStatus.tinggi,
            sebelumnya: ref.read(letakChatProvider),
          ),
        );
    setState(() => _seret = null);
  }

  void _onBatal() {
    _tekan = null;
    setState(() => _seret = null);
  }

  void _buka() => ref.read(tampilanChatProvider.notifier).buka();

  @override
  Widget build(BuildContext context) {
    ref.listen(
      tampilanChatProvider.select((t) => t.terbuka),
      (_, buka) => _animasikan(buka),
    );
    // Lencana "1 jawaban": selesai selagi kotak tertutup.
    ref.listen(chatProvider.select((k) => k.kodeMenjawab), (lama, baru) {
      if (lama != null &&
          baru == null &&
          !ref.read(tampilanChatProvider).terbuka) {
        ref.read(tampilanChatProvider.notifier).tandaiSelesai();
      }
      // Jawaban baru: data di baris atas dibaca ulang.
      if (lama != null && baru == null) {
        ref.invalidate(pratinjauKonteksChatProvider(lama));
      }
    });

    final tampilan = ref.watch(tampilanChatProvider);
    final letak = ref.watch(letakChatProvider);
    final menjawab = ref.watch(
      chatProvider.select((k) => k.kodeMenjawab != null),
    );
    // CH8: di tab IHSG membahas IHSG, di halaman lain saham terpilih.
    final kode = widget.lokasi == rutIhsg
        ? kodeIhsgYahoo
        : ref.watch(sahamTerpilihProvider);
    final mati = ref.watch(infoClaudeProvider).asData?.value.ada == false;

    // Buka chat terakhir saham yang sedang dibahas.
    final perluDimuat =
        tampilan.terbuka &&
        ref.watch(chatProvider.select((k) => !k.dipilih.containsKey(kode)));
    if (perluDimuat) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(ref.read(chatProvider.notifier).pindah(kode));
      });
    }

    return LayoutBuilder(
      builder: (context, batas) {
        _layar = batas.biggest;
        var tombol = kotakTombolChat(
          lebarLayar: _layar.width,
          tinggiLayar: _layar.height,
          alas: BarStatus.tinggi,
          letak: letak,
        );
        final seret = _seret;
        if (seret != null) {
          tombol = KotakChat(
            kiri: seret.dx,
            bawah: seret.dy,
            lebar: tombol.lebar,
            tinggi: tombol.tinggi,
          );
        }
        final penuh = kotakIsiChat(
          lebarLayar: _layar.width,
          tinggiLayar: _layar.height,
          alas: BarStatus.tinggi,
          letak: letak,
        );
        return AnimatedBuilder(
          animation: _gerak,
          builder: (context, _) {
            final w = _gerak.value;
            final menutup = _gerak.status == AnimationStatus.reverse;
            final t = menutup
                ? _kurva.flipped.transform(w)
                : _kurva.transform(w);
            final ada = tampilan.terbuka || w > 0;
            return Stack(
              children: [
                Positioned(
                  key: const ValueKey('letak-chat'),
                  left: lerpDouble(tombol.kiri, penuh.kiri, t),
                  bottom: lerpDouble(tombol.bawah, penuh.bawah, t),
                  width: lerpDouble(tombol.lebar, penuh.lebar, t),
                  height: lerpDouble(tombol.tinggi, penuh.tinggi, t),
                  child: WadahChat(
                    key: const Key('wadah-chat'),
                    t: t,
                    w: w,
                    menutup: menutup,
                    mati: mati,
                    kiri: letak.kiri,
                    ukuranIsi: Size(penuh.lebar, penuh.tinggi),
                    tombol: ExcludeFocus(
                      excluding: tampilan.terbuka,
                      child: ExcludeSemantics(
                        excluding: tampilan.terbuka,
                        child: TombolChat(
                          fokus: _fokusTombol,
                          mati: mati,
                          onBuka: _buka,
                          onTekan: (e) => _onTekan(e, tombol),
                          onGerak: _onGerak,
                          onLepas: _onLepas,
                          onBatal: _onBatal,
                        ),
                      ),
                    ),
                    isi: ada
                        ? ExcludeFocus(
                            excluding: !tampilan.terbuka,
                            child: IsiKotakChat(
                              kode: kode,
                              claudeMati: mati,
                              fokus: _fokusKotak,
                            ),
                          )
                        : null,
                  ),
                ),
                if (!ada && (menjawab || tampilan.jawabanBaru))
                  Positioned(
                    left: letak.kiri ? jarakTepiChat + 30 : null,
                    right: letak.kiri ? null : jarakTepiChat + 30,
                    bottom: tombol.bawah + 44,
                    child: IgnorePointer(
                      child: LencanaChat(menjawab: menjawab),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}
