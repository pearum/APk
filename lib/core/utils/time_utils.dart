class TimeUtils {
  TimeUtils._();

  static String formatTimecode(double seconds) {
    final int totalMs = (seconds * 1000).round();
    final int hours = totalMs ~/ 3600000;
    final int minutes = (totalMs % 3600000) ~/ 60000;
    final int sec = (totalMs % 60000) ~/ 1000;
    final int ms = totalMs % 1000;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}.${ms.toString().padLeft(3, '0')}';
  }

  static double secondsToFrames(double seconds, double fps) {
    return seconds * fps;
  }

  static double framesToSeconds(int frames, double fps) {
    return frames / fps;
  }

  static String formatTimecodeFrames(int frameNumber, double fps) {
    final seconds = frameNumber / fps;
    return formatTimecode(seconds);
  }
}
