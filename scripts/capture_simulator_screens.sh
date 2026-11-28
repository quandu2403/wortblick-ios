#!/bin/bash
set -euo pipefail

BUNDLE_ID="com.wortblick.app"
SIM_APP_PATH="${SIM_APP_PATH:-build-sim/Build/Products/Debug-iphonesimulator/WortBlick.app}"
OUT_DIR="simulator-screenshots"

if [ ! -d "$SIM_APP_PATH" ]; then
  echo "Error: Simulator app not found at $SIM_APP_PATH"
  exit 1
fi

UDID=$(python3 - <<'PY'
import json, subprocess, sys

raw = subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"], text=True)
data = json.loads(raw)
preferred = ["iPhone 16 Pro", "iPhone 16", "iPhone 15 Pro", "iPhone 15", "iPhone 14 Pro"]

candidates = []
for runtime, devices in data.get("devices", {}).items():
    if "iOS" not in runtime:
        continue
    for d in devices:
        if d.get("isAvailable", False) and "iPhone" in d.get("name", ""):
            candidates.append((runtime, d["name"], d["udid"]))

for pref in preferred:
    for runtime, name, udid in reversed(sorted(candidates)):
        if name == pref:
            print(udid)
            sys.exit(0)

if candidates:
    print(sorted(candidates)[-1][2])
    sys.exit(0)

sys.exit(1)
PY
)

if [ -z "$UDID" ]; then
  echo "Error: No available iPhone Simulator found."
  exit 1
fi

echo "==> Selected iPhone Simulator UDID: $UDID"
xcrun simctl boot "$UDID" || true
xcrun simctl bootstatus "$UDID" -b

xcrun simctl status_bar "$UDID" override \
  --time "9:41" \
  --dataNetwork wifi \
  --wifiMode active \
  --wifiBars 3 \
  --cellularMode active \
  --cellularBars 4 \
  --batteryState charged \
  --batteryLevel 100 || true

echo "==> Installing $SIM_APP_PATH..."
xcrun simctl install "$UDID" "$SIM_APP_PATH"
mkdir -p "$OUT_DIR"

capture_route() {
  local file="$1"
  local url="$2"
  shift 2
  echo "==> Capturing $file ($url $*)"
  xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE_ID" -qaUrl "$url" "$@"
  sleep 2
  xcrun simctl io "$UDID" screenshot "$OUT_DIR/$file"
}

capture_route "01_spoiler_blurred_erfolg.png" "wortblick://pinlock?word=a2_erfolg&mode=bilingual&wallpaper=cosmosAlpine"
capture_route "02_spoiler_revealed_erfolg.png" "wortblick://pinlock?word=a2_erfolg&mode=bilingual&wallpaper=cosmosAlpine" "-qaLockRevealed"
capture_route "03_spoiler_blurred_fleissig.png" "wortblick://pinlock?word=a2_fleissig&mode=bilingual&wallpaper=nordicAurora"
capture_route "04_spoiler_blurred_antwort_vi.png" "wortblick://pinlock?word=a2_antwort&mode=vietnamese&wallpaper=velvetPlum"

xcrun simctl status_bar "$UDID" clear || true
ls -lh "$OUT_DIR"
