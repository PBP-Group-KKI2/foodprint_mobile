import 'package:flutter/foundation.dart';

/// The deployed FoodPrint website.
const String deployedUrl = 'https://delitha-theodora-foodprint.pws.cs.ui.ac.id';

/// Release builds (the APK) use the deployed website, while debug runs use a
/// local Django server. Override either with --dart-define, e.g.
/// API_BASE_URL=http://10.0.2.2:8000 for the Android emulator.
const String baseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: kReleaseMode ? deployedUrl : 'http://localhost:8000',
);
