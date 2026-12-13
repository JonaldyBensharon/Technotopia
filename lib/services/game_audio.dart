import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

// Efek suara permainan. Satu AudioPlayer per SFX agar pemutaran berulang
// tidak menumpuk dan latensi tetap rendah.
enum GameSfx {
  click('sounds/click.wav');

  const GameSfx(this.assetPath);

  final String assetPath;
}

class GameAudio {
  GameAudio._();

  static final GameAudio instance = GameAudio._();

  final Map<GameSfx, AudioPlayer> _players = {};
  bool _warmedUp = false;

  // Pra-muat sumber agar pemutaran pertama tidak delay
  Future<void> warmUp() async {
    if (_warmedUp) return;
    for (final sfx in GameSfx.values) {
      final player = AudioPlayer();
      try {
        await player.setSource(AssetSource(sfx.assetPath));
        await player.setReleaseMode(ReleaseMode.stop);
        _players[sfx] = player;
      } catch (error, stackTrace) {
        debugPrint('Gagal memuat SFX ${sfx.name}: $error');
        debugPrintStack(stackTrace: stackTrace);
      }
    }
    _warmedUp = true;
  }

  Future<void> play(GameSfx sfx) async {
    final player = _players[sfx];
    if (player == null) {
      await warmUp();
    }
    final target = _players[sfx];
    if (target == null) return;
    try {
      await target.stop();
      await target.seek(Duration.zero);
      await target.resume();
    } catch (error, stackTrace) {
      debugPrint('Gagal memutar SFX ${sfx.name}: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
