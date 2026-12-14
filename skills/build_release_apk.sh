#!/usr/bin/env bash
set -euo pipefail

# Genera un APK release firmado para distribución directa.
# Requiere firma configurada por variables de entorno o android/key.properties:
#   ANDROID_KEYSTORE_PATH / storeFile
#   ANDROID_KEYSTORE_PASSWORD / storePassword
#   ANDROID_KEY_ALIAS / keyAlias
#   ANDROID_KEY_PASSWORD / keyPassword
#
# Después de compilar, actualiza automáticamente:
#   - lib/app_info.dart (versionName / versionCode, desde pubspec.yaml)
#   - update.json (raíz del repo Git: versionCode, versionName, apkUrl, sha256, notes)
#
# Uso:
#   ./skills/build_release_apk.sh
#   UPDATE_NOTES="Cambios de esta versión" ./skills/build_release_apk.sh
#   ./skills/build_release_apk.sh --flavor prod   (si se agregan flavors)

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "==> Leer versión desde pubspec.yaml"
read -r VERSION_NAME VERSION_CODE < <(
  python3 - <<'PY'
import re
from pathlib import Path

text = Path('pubspec.yaml').read_text()
match = re.search(r'^version:\s*([^\s#]+)', text, re.MULTILINE)
if not match:
    raise SystemExit('No se encontró la clave version en pubspec.yaml')
version = match.group(1).strip().strip('"\'')
name, _, code = version.partition('+')
print(name, code or '1')
PY
)
echo "   $VERSION_NAME+$VERSION_CODE"

echo "==> Sincronizar AppInfo con la versión"
python3 - "$VERSION_NAME" "$VERSION_CODE" <<'PY'
import re
import sys
from pathlib import Path

version_name, version_code = sys.argv[1], sys.argv[2]
path = Path('lib/app_info.dart')
text = path.read_text()
updated = re.sub(
    r"static const String versionName = '[^']*';",
    f"static const String versionName = '{version_name}';",
    text,
    count=1,
)
updated = re.sub(
    r"static const int versionCode = \d+;",
    f"static const int versionCode = {version_code};",
    updated,
    count=1,
)
if updated == text:
    print('Advertencia: no se encontraron las constantes de versión en AppInfo', file=sys.stderr)
path.write_text(updated)
PY

echo "==> Flutter pub get"
flutter pub get

echo "==> Build APK release"
flutter build apk --release "$@"

APK="build/app/outputs/flutter-apk/app-release.apk"
if [[ ! -f "$APK" ]]; then
  echo "No se encontró $APK" >&2
  exit 1
fi

APK_SHA=""
if command -v sha256sum >/dev/null 2>&1; then
  APK_SHA="$(sha256sum "$APK" | awk '{print $1}')"
elif command -v shasum >/dev/null 2>&1; then
  APK_SHA="$(shasum -a 256 "$APK" | awk '{print $1}')"
fi
if [[ -z "$APK_SHA" ]]; then
  echo "No hay sha256sum/shasum instalado" >&2
  exit 1
fi

echo
echo "==> SHA-256 del APK"
echo "$APK_SHA  $APK"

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
echo "==> Actualizar update.json"
python3 - "$VERSION_CODE" "$VERSION_NAME" "$APK_SHA" "${UPDATE_NOTES:-}" <<'PY'
import json
import sys
from pathlib import Path

version_code = int(sys.argv[1])
version_name = sys.argv[2]
sha256 = sys.argv[3]
notes_env = sys.argv[4]

path = Path('update.json')
previous = {}
if path.exists():
    try:
        previous = json.loads(path.read_text())
    except (ValueError, OSError):
        previous = {}

notes = notes_env
if not notes and previous.get('versionName') == version_name and previous.get('notes'):
    notes = previous['notes']
if not notes:
    notes = f'Versión {version_name}.'

data = {
    'versionCode': version_code,
    'versionName': version_name,
    'apkUrl': (
        'https://github.com/Frecuenza/workout-yoga-stretch/releases/'
        f'download/v{version_name}/Workout-Yoga-Stretch-v{version_name}.apk'
    ),
    'sha256': sha256,
    'notes': notes,
}
path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
print(f"   versionCode={data['versionCode']}  versionName={data['versionName']}")
print(f"   apkUrl={data['apkUrl']}")
print(f"   sha256={data['sha256']}")
PY

echo
echo "==> APK listo: $APK"
echo "   update.json quedó actualizado automáticamente en update.json (raíz del repo)."
echo "   Publicá el tag v$VERSION_NAME y subí este APK al Release de GitHub."
