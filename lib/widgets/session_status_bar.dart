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
  });

  final Duration timeLeft;
  final bool isTimed;
  final int round;

  // Timer ditampilkan redup, misalnya setelah sesi ditutup
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        StatPill(
          value: AppFormatters.countdown(isTimed ? timeLeft : Duration.zero),
          minWidth: 76,
          muted: !isTimed || muted,
        ),
        const Spacer(),
        StatPill(value: 'Putaran: $round/${GameConfig.maxRounds}'),
      ],
    );
  }
}