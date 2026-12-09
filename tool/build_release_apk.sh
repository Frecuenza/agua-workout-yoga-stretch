#!/usr/bin/env bash
set -euo pipefail

# Genera un APK release firmado para distribución directa.
# Requiere firma configurada por variables de entorno o android/key.properties:
#   ANDROID_KEYSTORE_PATH / storeFile
#   ANDROID_KEYSTORE_PASSWORD / storePassword
#   ANDROID_KEY_ALIAS / keyAlias
#   ANDROID_KEY_PASSWORD / keyPassword
#
# Uso:
#   ./tool/build_release_apk.sh
#   ./tool/build_release_apk.sh --flavor prod   (si se agregan flavors)

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "==> Flutter pub get"
flutter pub get

echo "==> Build APK release"
flutter build apk --release "$@"

APK="build/app/outputs/flutter-apk/app-release.apk"
if [[ ! -f "$APK" ]]; then
  echo "No se encontró $APK" >&2
  exit 1
fi

echo
echo "==> SHA-256 del APK"
if command -v sha256sum >/dev/null 2>&1; then
  sha256sum "$APK"
elif command -v shasum >/dev/null 2>&1; then
  shasum -a 256 "$APK"
else
  echo "No hay sha256sum/shasum instalado" >&2
fi

echo
echo "==> Huella SHA-256 del CERTIFICADO de firma (apksigner)"
APKSIGNER=""
if [[ -n "${ANDROID_HOME:-}" ]]; then
  APKSIGNER="$(find "$ANDROID_HOME/build-tools" -name apksigner -type f 2>/dev/null | sort -V | tail -n 1 || true)"
fi
if [[ -z "$APKSIGNER" ]]; then
  APKSIGNER="$(command -v apksigner || true)"
fi

if [[ -n "$APKSIGNER" ]]; then
  "$APKSIGNER" verify --print-certs "$APK" | sed -n '1,40p'
else
  echo "apksigner no encontrado (instalá Android build-tools o configurá ANDROID_HOME)."
  echo "Alternativa: keytool -printcert -jarfile $APK"
fi

echo
echo "==> APK listo: $APK"
echo "   Subí este APK y publicá un update.json con versionCode/versionName/apkUrl/sha256."
