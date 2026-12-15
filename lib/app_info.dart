/// Información de la app para distribución directa (sin tienda).
///
/// Mantener en sync con `pubspec.yaml` version.
class AppInfo {
  static const String appName = 'Workout Yoga Stretch';
  // Developer: Frecuencia (internal credit).
  static const String developer = 'Frecuencia';
  static const String versionName = '1.0.1';
  static const int versionCode = 2;

  /// URL base configurable para servicios propios (sin implementar pagos/IA).
  static const String serverBaseUrl = String.fromEnvironment(
    'APP_SERVER_BASE_URL',
    defaultValue: 'https://frecuenza.one',
  );

  /// JSON de actualización: {versionCode, versionName, apkUrl, notes, sha256}
  static const String updateManifestUrl = String.fromEnvironment(
    'APP_UPDATE_MANIFEST_URL',
    defaultValue: 'https://raw.githubusercontent.com/Frecuenza/workout-yoga-stretch/main/update.json',
  );

  static const String websiteUrl = String.fromEnvironment(
    'APP_WEBSITE_URL',
    defaultValue: 'https://frecuenza.one',
  );

  static const String privacyPolicyUrl = String.fromEnvironment(
    'APP_PRIVACY_POLICY_URL',
    defaultValue: 'https://frecuenza.one/privacy',
  );

  /// Firma SHA-256 esperada del certificado (pin informativo; no bloquea).
  static const String signingCertSha256 = String.fromEnvironment(
    'APP_SIGNING_CERT_SHA256',
    defaultValue: '',
  );
}
