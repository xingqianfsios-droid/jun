/// Sound-effect manager for the military chess game.
///
/// Currently a no-op stub – sound asset files are not bundled.
/// Replace each method body with real audio playback once assets are added.
class GameSounds {
  GameSounds._();

  static bool enabled = true;

  /// Short click sound for flipping a piece.
  static Future<void> playFlip() async {}

  /// Soft tap sound for moving a piece.
  static Future<void> playMove() async {}

  /// Impact sound for capturing / battle.
  static Future<void> playCapture() async {}

  /// Fanfare for victory.
  static Future<void> playVictory() async {}

  /// Release any audio resources.
  static Future<void> dispose() async {}
}
