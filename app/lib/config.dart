import 'package:flutter/foundation.dart';

class AppConfig {
  /// Android emulator reaches the host machine through 10.0.2.2.
  /// Chrome / desktop use localhost. Change the port if you changed launchSettings.json.
  static String get baseUrl =>
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
          ? 'http://10.0.2.2:5080'
          : 'http://localhost:5080';
}
