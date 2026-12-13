/// Layar masuk HP (artboard 1). Perilaku sama dengan desktop dan memakai
/// controller yang sama: tombol aktif bila kedua kolom terisi, tidak ada
/// pendaftaran. Email dan kata sandi tidak disimpan dan tidak dicatat.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bersama/login_controller.dart';
import '../../data/repositories/auth_repository.dart';
import '../../ui/tema_seluler/bentuk_seluler.dart';
import '../../ui/tema_seluler/huruf_seluler.dart';
import '../../ui/tema_seluler/ikon_seluler.dart';
import '../../ui/tema_seluler/komponen_seluler.dart';
import '../../ui/tema_seluler/logo_seluler.dart';
import '../../ui/tema_seluler/warna_seluler.dart';
import 'hiasan_candle.dart';

/// Pesan galat di layar HP.
String pesanGalatMasuk(GalatLogin galat) => galat == GalatLogin.kredensialSalah
    ? 'Email atau kata sandi tidak cocok. Periksa lagi, lalu masuk.'
    : pesanGalatLogin(galat);

/// Layar masuk.
class LayarMasuk extends ConsumerStatefulWidget {
  /// Membuat layar.
  const LayarMasuk({super.key});

  @override
  ConsumerState<LayarMasuk> createState() => _LayarMasukState();
}

class _LayarMasukState extends ConsumerState<LayarMasuk> {
  final _email = TextEditingController();
  final _kataSandi = TextEditingController();
  final _fokusKataSandi = FocusNode();
  bool _terlihat = false;

  @override
  void initState() {
    super.initState();
    _email.addListener(_perbarui);
    _kataSandi.addListener(_perbarui);
  }

  void _perbarui() => setState(() {});

  @override
  void dispose() {
    _email.dispose();
    _kataSandi.dispose();
    _fokusKataSandi.dispose();
    super.dispose();
  }

  bool get _bolehMasuk =>
      _email.text.trim().isNotEmpty && _kataSandi.text.isNotEmpty;

  void _masuk() {
    if (!_bolehMasuk || ref.read(loginControllerProvider).sedangProses) return;
    // Tidak di-await: hasilnya masuk ke state controller dan router.
    ref
        .read(loginControllerProvider.notifier)
        .masuk(email: _email.text, kataSandi: _kataSandi.text);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginControllerProvider);
    final galat = state.galat;
    return Scaffold(
      body: SafeArea(
        // Bukan ListView: kolom isian tidak boleh terbuang saat digulir.
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _BlokHero(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Align: kolom ini meregangkan anaknya, logo harus tetap
                    // persegi.
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: LogoSeluler(),
                    ),
                    const SizedBox(height: 16),
                    Semantics(
                      header: true,
                      child: Text(
                        'Masuk',
                        style: HurufSeluler.judul(24, berat: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pakai akun yang sama dengan app di laptop.',
                      style: HurufSeluler.isi(15, warna: WarnaSeluler.teks2),
                    ),
                    const SizedBox(height: 16),
                    _Kolom(
                      label: 'Email',
                      controller: _email,
                      aktif: !state.sedangProses,
                      galat: false,
                      jenisPapanTik: TextInputType.emailAddress,
                      aksi: TextInputAction.next,
                      onSelesai: _fokusKataSandi.requestFocus,
                    ),
                    const SizedBox(height: 16),
                    _Kolom(
                      label: 'Kata sandi',
                      controller: _kataSandi,
                      fokus: _fokusKataSandi,
                      aktif: !state.sedangProses,
                      galat: galat == GalatLogin.kredensialSalah,
                      tersembunyi: !_terlihat,
                      aksi: TextInputAction.done,
                      onSelesai: _masuk,
                      akhiran: _TombolMata(
                        terlihat: _terlihat,
                        onTekan: () => setState(() => _terlihat = !_terlihat),
                      ),
                    ),
                    if (galat != null) ...[
                      const SizedBox(height: 16),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          pesanGalatMasuk(galat),
                          style: HurufSeluler.isi(
                            15,
                            berat: FontWeight.w600,
                            warna: WarnaSeluler.turun,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    TombolPil(
                      label: state.sedangProses ? 'Memproses…' : 'Masuk',
                      tinggi: 58,
                      lebarPenuh: true,
                      onTekan: _bolehMasuk && !state.sedangProses
                          ? _masuk
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Sesi disimpan di penyimpanan aman HP sampai kamu keluar. '
                      'Kata sandi tidak disimpan. Di HP, app hanya membaca data.',
                      textAlign: TextAlign.center,
                      style: HurufSeluler.isi(13, warna: WarnaSeluler.teks3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BlokHero extends StatelessWidget {
  const _BlokHero();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(22, 28, 22, 26),
    decoration: const BoxDecoration(
      color: WarnaSeluler.lavender,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(44)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 8,
          runSpacing: 8,
          children: [
            TagSeluler(
              'Riset pribadi',
              latar: WarnaSeluler.dasar,
              warna: WarnaSeluler.teks,
            ),
            TagSeluler(
              'Data akhir hari',
              latar: WarnaSeluler.lavender,
              warna: WarnaSeluler.dasar,
              garis: WarnaSeluler.garisDiLavender,
            ),
          ],
        ),
        const SizedBox(height: 18),
        const HiasanCandle(),
        const SizedBox(height: 18),
        // Tanda nama, bukan teks isi: boleh diperkecil agar muat.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'zyStock',
            style: HurufSeluler.judul(
              64,
              warna: WarnaSeluler.dasar,
              tinggi: 0.9,
            ).copyWith(letterSpacing: -0.045 * 64),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Saham IDX kamu, dibaca tiap malam setelah bursa tutup.',
          style: HurufSeluler.isi(
            17,
            berat: FontWeight.w600,
            warna: WarnaSeluler.dasar,
          ),
        ),
      ],
    ),
  );
}

class _Kolom extends StatelessWidget {
  const _Kolom({
    required this.label,
    required this.controller,
    required this.aktif,
    required this.galat,
    required this.aksi,
    required this.onSelesai,
    this.fokus,
    this.tersembunyi = false,
    this.jenisPapanTik,
    this.akhiran,
  });

  final String label;
  final TextEditingController controller;
  final FocusNode? fokus;
  final bool aktif;
  final bool galat;
  final bool tersembunyi;
  final TextInputType? jenisPapanTik;
  final TextInputAction aksi;
  final VoidCallback onSelesai;
  final Widget? akhiran;

  OutlineInputBorder _tepi(Color warna) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(BentukSeluler.radiusDalam),
    borderSide: BorderSide(color: warna, width: 2),
  );

  @override
  Widget build(BuildContext context) {
    final warnaDiam = galat ? WarnaSeluler.turun : Colors.transparent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Label dibacakan lewat Semantics kolomnya, bukan dua kali.
        ExcludeSemantics(
          child: Text(
            label,
            style: HurufSeluler.isi(15, berat: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          label: label,
          child: TextField(
            controller: controller,
            focusNode: fokus,
            enabled: aktif,
            obscureText: tersembunyi,
            keyboardType: jenisPapanTik,
            textInputAction: aksi,
            onSubmitted: (_) => onSelesai(),
            autocorrect: false,
            enableSuggestions: false,
            style: HurufSeluler.isi(17, warna: WarnaSeluler.teks),
            decoration: InputDecoration(
              filled: true,
              fillColor: WarnaSeluler.permukaan,
              constraints: const BoxConstraints(minHeight: 56),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 14,
              ),
              suffixIcon: akhiran,
              border: _tepi(warnaDiam),
              enabledBorder: _tepi(warnaDiam),
              disabledBorder: _tepi(warnaDiam),
              focusedBorder: _tepi(
                galat ? WarnaSeluler.turun : WarnaSeluler.lavender,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TombolMata extends StatelessWidget {
  const _TombolMata({required this.terlihat, required this.onTekan});

  final bool terlihat;
  final VoidCallback onTekan;

  @override
  Widget build(BuildContext context) {
    final nama = terlihat ? 'Sembunyikan kata sandi' : 'Tampilkan kata sandi';
    return Semantics(
      container: true,
      button: true,
      label: nama,
      excludeSemantics: true,
      onTap: onTekan,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTekan,
        child: SizedBox.square(
          dimension: BentukSeluler.sentuhMinimum,
          child: Center(
            child: IkonSeluler(
              terlihat ? JenisIkon.mataTutup : JenisIkon.mata,
              warna: WarnaSeluler.teks,
            ),
          ),
        ),
      ),
    );
  }
}
