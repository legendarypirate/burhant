/// Build-time configuration.
///
/// Override per environment, e.g.
/// `flutter run --dart-define=API_URL=https://api.burhant.mn`
class AppConfig {
  const AppConfig._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_URL',
    // Android emulators reach the host machine at 10.0.2.2, not localhost.
    defaultValue: 'https://api.nandinmeat.mn',
  );

  static const String appName = 'Nandin meat';

  /// How far ahead of expiry a token is proactively refreshed.
  static const Duration refreshLeeway = Duration(minutes: 2);
}
