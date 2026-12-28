#!/bin/bash
# Build the free-signing variant and install it on a connected iPhone.
# Usage:
#   DEVELOPMENT_TEAM=ABCDE12345 DEVICE_UDID=00008140-... BUNDLE_ID=com.example.mobiledive \
#     bash Tools/free-install.sh
set -euo pipefail
cd "$(dirname "$0")/.."

: "${DEVELOPMENT_TEAM:?Set DEVELOPMENT_TEAM to your personal team ID from Xcode}"
: "${DEVICE_UDID:?Set DEVICE_UDID to the iPhone identifier from xcrun devicectl list devices}"
BUNDLE_ID="${BUNDLE_ID:-io.github.pallavag.skydive.live}"
SCHEME=MobileDive
CONFIG="${CONFIG:-Debug}"
DERIVED="${DERIVED:-$PWD/build/FreeSigning}"

export FLIGHT_FREE_SIGNING=1
bash Tools/prepare.sh

# Keep the paid identifiers in source. Override them only for this install.
python3 - "$BUNDLE_ID" <<'PY'
from pathlib import Path
import sys
bundle = sys.argv[1]
path = Path("build/TestFlight/src/project.yml")
text = path.read_text()
text = text.replace("io.github.pallavag.skydive.live.Controls", bundle + ".Controls")
text = text.replace("io.github.pallavag.skydive.live", bundle)
path.write_text(text)
PY
(cd build/TestFlight/src && xcodegen generate >/dev/null)

xcodebuild \
  -project build/TestFlight/src/MobileDive.xcodeproj \
  -scheme "$SCHEME" \
  -configuration "$CONFIG" \
  -destination "id=$DEVICE_UDID" \
  -derivedDataPath "$DERIVED" \
  DEVELOPMENT_TEAM="$DEVELOPMENT_TEAM" \
  CODE_SIGN_STYLE=Automatic \
  -allowProvisioningUpdates \
  build

app=$(find "$DERIVED/Build/Products" -name MobileDive.app -path "*iphoneos*" | head -n 1)
if [[ -z "$app" ]]; then
  echo "MobileDive.app was not produced" >&2
  exit 1
fi

xcrun devicectl device install app --device "$DEVICE_UDID" "$app"
echo "Installed $BUNDLE_ID on $DEVICE_UDID"
echo "On the iPhone: Settings → General → VPN & Device Management → trust the developer, then open Mobile Dive."
