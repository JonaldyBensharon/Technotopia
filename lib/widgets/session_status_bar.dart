import 'package:flutter/material.dart';

import '../services/game_config.dart';
import '../utils/formatters.dart';
import 'stat_pill.dart';

// Baris status sesi: timer di kiri dan nomor putaran di kanan
class SessionStatusBar extends StatelessWidget {
  const SessionStatusBar({
    super.key,
    required this.timeLeft,
    required this.isTimed,
    required this.round,
    this.muted = false,
    this.timerKey,
    this.roundKey,
  });

  final Duration timeLeft;
  final bool isTimed;
  final int round;

  // Timer ditampilkan redup, misalnya setelah sesi ditutup
  final bool muted;

  // Penanda posisi masing-masing pill
  final Key? timerKey;
  final Key? roundKey;

  SessionStatusBar withPillKeys(Key timerKey, Key roundKey) => SessionStatusBar(
        key: key,
        timeLeft: timeLeft,
        isTimed: isTimed,
        round: round,
        muted: muted,
        timerKey: timerKey,
        roundKey: roundKey,
      );

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        StatPill(
          key: timerKey,
          value: AppFormatters.countdown(isTimed ? timeLeft : Duration.zero),
          minWidth: 76,
          muted: !isTimed || muted,
        ),
        const Spacer(),
        StatPill(key: roundKey, value: 'Putaran: $round/${GameConfig.maxRounds}'),
      ],
    );
  }
}