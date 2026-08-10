import '../models/models.dart';

class SettingsService {
  AudioQuality _quality = AudioQuality.high;
  AudioQuality get quality => _quality;
  set quality(AudioQuality q) => _quality = q;

  /// 定时关闭：0 = 关闭
  int _sleepMinutes = 0;
  int get sleepMinutes => _sleepMinutes;
  set sleepMinutes(int m) => _sleepMinutes = m;

  DateTime? _sleepDeadline;
  DateTime? get sleepDeadline => _sleepDeadline;

  void setSleepTimer(int minutes) {
    _sleepMinutes = minutes;
    _sleepDeadline = minutes <= 0
        ? null
        : DateTime.now().add(Duration(minutes: minutes));
  }
}
