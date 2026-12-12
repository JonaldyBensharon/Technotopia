import 'dart:async';

import 'package:flutter/material.dart';

import '../services/game_session.dart';
import '../services/session_countdown.dart';
import '../widgets/game_dialog.dart';

// Sumber utama layar sesi
// timer, siklus hidup aplikasi, penyimpanan progres, dan keluar dari sesi melalui dialog validasi
// Dipakai bersama WidgetsBindingObserver pada State layar sesi.
mixin SessionScreenMixin<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  GameSession get session;

  // null pada putaran tanpa batas waktu dan pada layar tanpa timer
  SessionCountdown? countdown;
  Duration timeLeft = Duration.zero;

  // Layar sedang keluar atau berpindah ke layar berikutnya; timer tidak dijalankan
  bool isLeaving = false;

  // Sesi layar sudah selesai sehingga timer tidak boleh dilanjutkan
  bool get isSessionFinished;

  // Menyimpan input layar yang belum dikonfirmasi lalu menyimpan progres
  Future<void> persistProgress();

  // Dipanggil sekali ketika timer habis
  void onTimeout() {}

  // Dipanggil sebelum dialog keluar ditampilkan, misalnya mengonfirmasi input
  void onBeforeLeaveDialog() {}

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    session.exitRequested.addListener(handlePendingExit);
    // Dialog keluar bisa saja sudah dikonfirmasi sebelum layar ini tampil
    WidgetsBinding.instance.addPostFrameCallback((_) => handlePendingExit());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    session.exitRequested.removeListener(handlePendingExit);
    countdown?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    switch (state) {
      case AppLifecycleState.resumed:
        resumeCountdown();
      case AppLifecycleState.inactive:
        persistSilently();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        // Aplikasi ditinggalkan: timer dihentikan dan sisa waktunya disimpan
        countdown?.pause();
        persistSilently();
    }
  }

  // Putaran pertama tidak menggunakan timer
  // Mulai putaran kedua, sisa waktu yang tersimpan digunakan kembali 
  // agar permainan berlanjut tepat seperti saat ditinggalkan.
  void setUpCountdown(Duration fullDuration) {
    if (!session.game.isTimedRound) return;

    final initial = session.game.timerStartFor(fullDuration);
    timeLeft = initial;
    countdown = SessionCountdown(
      initial: initial,
      onTick: (remaining) {
        if (mounted) setState(() => timeLeft = remaining);
      },
      onFinished: onTimeout,
    );

    // Timer baru berjalan setelah layar selesai ditampilkan
    WidgetsBinding.instance.addPostFrameCallback((_) => resumeCountdown());
  }

  void resumeCountdown() {
    if (!mounted || isLeaving || isSessionFinished) return;
    countdown?.start();
  }

  // Menyimpan progres beserta sisa waktu timer
  Future<void> saveSession() async {
    final timer = countdown;
    if (timer != null) {
      session.game.remainingTimerMilliseconds = timer.remaining.inMilliseconds;
    }
    await session.save();
  }

  void persistSilently() {
    unawaited(persistProgress().catchError((_) {}));
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // Tombol kembali menampilkan dialog validasi
  // Dialog tidak menghentikan timer dan tetap terbuka walaupun layar berpindah.
  Future<void> requestLeave() async {
    if (isLeaving) return;
    FocusScope.of(context).unfocus();
    onBeforeLeaveDialog();
    await showLeaveSessionDialog(
      context,
      session,
      timerRunning: countdown != null && !isSessionFinished,
    );
  }

  // Menjalankan permintaan keluar yang sudah dikonfirmasi pada dialog
  void handlePendingExit() {
    if (!mounted || !session.exitRequested.value) return;
    unawaited(_performExit());
  }

  Future<void> _performExit() async {
    // Layar sedang berpindah: layar berikutnya yang menangani permintaan ini
    if (isLeaving) return;
    session.exitRequested.value = false;

    // Timer dihentikan sebelum sisa waktunya disimpan
    isLeaving = true;
    countdown?.pause();
    try {
      await persistProgress();
    } catch (_) {
      isLeaving = false;
      if (mounted) {
        resumeCountdown();
        showMessage('Progres gagal disimpan. Coba keluar kembali.');
      }
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }
}