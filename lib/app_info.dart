/// Información de la app para distribución directa (sin tienda).
///
/// Mantener en sync con `pubspec.yaml` version.
class AppInfo {
  static const String appName = 'Workout Yoga Stretch';
  // Developer: yoixo (internal credit).
  static const String developer = 'yoixo';
  static const String versionName = '1.0.0';
  static const int versionCode = 1;

  /// URL base configurable para servicios propios (sin implementar pagos/IA).
  /// Cambiar por el dominio real antes de publicar.
  static const String serverBaseUrl = String.fromEnvironment(
    'APP_SERVER_BASE_URL',
    defaultValue: 'https://example.com',
  );

  /// JSON de actualización: {versionCode, versionName, apkUrl, notes, sha256}
  static const String updateManifestUrl = String.fromEnvironment(
    'APP_UPDATE_MANIFEST_URL',
    defaultValue: 'https://example.com/workout-app/update.json',
  );

  static const String websiteUrl = String.fromEnvironment(
    'APP_WEBSITE_URL',
    defaultValue: 'https://example.com/workout-app',
  );

  static const String privacyPolicyUrl = String.fromEnvironment(
    'APP_PRIVACY_POLICY_URL',
    defaultValue: 'https://example.com/workout-app/privacy',
  );

  /// Firma SHA-256 esperada del certificado (pin informativo; no bloquea).
  static const String signingCertSha256 = String.fromEnvironment(
    'APP_SIGNING_CERT_SHA256',
    defaultValue: '',
  );
}
