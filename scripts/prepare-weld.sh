#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ANDROID="$ROOT/android"
BRAND="$ROOT/branding/weld-mark.xml"

if [[ ! -f "$ANDROID/settings.gradle.kts" || ! -f "$ANDROID/app/build.gradle.kts" ]]; then
  echo "Android submodule is missing. Clone with --recurse-submodules."
  exit 1
fi

python3 - "$ANDROID" <<'PY'
from pathlib import Path
import json
import re
import sys

root = Path(sys.argv[1])

def update(path: Path, transform):
    if not path.exists():
        return
    original = path.read_text(encoding="utf-8")
    changed = transform(original)
    if changed != original:
        path.write_text(changed, encoding="utf-8")

gradle = root / "app/build.gradle.kts"
def patch_gradle(text: str) -> str:
    text = text.replace('applicationId = "chat.revolt"', 'applicationId = "chat.weld"')
    if 'applicationId = "chat.weld"' not in text:
        raise SystemExit("Unable to set WELD applicationId in app/build.gradle.kts")
    return text
update(gradle, patch_gradle)

settings = root / "settings.gradle.kts"
update(settings, lambda s: s.replace('rootProject.name = "Stoat"', 'rootProject.name = "WELD"'))

# Replace the product name only in user-facing resource values. Keep canonical
# Stoat service URLs intact because this build still uses the Stoat network.
resource_roots = [
    root / "shared/src/commonMain/composeResources",
    root / "app/src/main/res",
]
for base in resource_roots:
    for path in base.glob("values*/strings.xml"):
        def patch_strings(s: str) -> str:
            s = s.replace("Stoat", "WELD")
            s = re.sub(
                r'(<string name="about_brought_to_you_by"[^>]*>).*?(</string>)',
                r'\1Built on the open-source Stoat Android client.\2',
                s,
                flags=re.DOTALL,
            )
            return s
        update(path, patch_strings)

# Keep the Android theme resource name consistent with the new application brand.
for path in (root / "app/src/main/res").rglob("*.xml"):
    if "values" in path.parts or path.name == "AndroidManifest.xml":
        update(path, lambda s: s.replace("Theme.Stoat", "Theme.WELD"))

# Configure the upstream Google Services Gradle plugin for the WELD package.
# The checked-in upstream example uses development-only dummy credentials; a
# real Firebase project is needed for production push delivery.
example = root / "app/google-services.json.example"
if example.exists():
    data = json.loads(example.read_text(encoding="utf-8"))
    clients = data.get("client", [])
    for client in clients:
        info = client.setdefault("client_info", {}).setdefault("android_client_info", {})
        package = info.get("package_name", "")
        if package.endswith(".debug"):
            info["package_name"] = "chat.weld.debug"
        else:
            info["package_name"] = "chat.weld"
    (root / "app/google-services.json").write_text(
        json.dumps(data, indent=2) + "\n", encoding="utf-8"
    )

# Debug variant app label is required by the upstream Gradle configuration.
(root / "stoatbuild.properties").write_text(
    "sentry.dsn=\n"
    "sentry.upload_mappings=false\n"
    "build.debug.app_name=WELD\n"
    "build.flavour_id=ZZUU\n",
    encoding="utf-8",
)
PY

mkdir -p "$ANDROID/app/src/main/res/drawable" "$ANDROID/app/src/debug/res/drawable"
cp "$BRAND" "$ANDROID/app/src/main/res/drawable/ic_launcher_foreground.xml"
cp "$BRAND" "$ANDROID/app/src/debug/res/drawable/ic_launcher_foreground.xml"
cp "$BRAND" "$ANDROID/app/src/main/res/drawable/splash_icon.xml"
cp "$BRAND" "$ANDROID/shared/src/commonMain/composeResources/drawable/stoat_logo_white.xml"
cp "$ROOT/branding/weld-mark-mono.xml" "$ANDROID/app/src/main/res/drawable/ic_notification_monochrome.xml"

cat > "$ANDROID/app/src/main/res/values/ic_launcher_background.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#050505</color>
</resources>
XML

echo "WELD branding prepared."
