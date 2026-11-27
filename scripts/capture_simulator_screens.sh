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

# Clean Apple promo status bar
xcrun simctl status_bar "$UDID" override \
  --time "9:41" \
  --dataNetwork wifi \
  --wifiMode active \
  --wifiBars 3 \
  --cellularMode active \
  --cellularBars 4 \
  --batteryState charged \
  --batteryLevel 100 || true

echo "==> Installing $SIM_APP_PATH (with embedded WidgetKit extension)..."
xcrun simctl install "$UDID" "$SIM_APP_PATH"

mkdir -p "$OUT_DIR"

echo "==> Launching app on Today Flashcard screen..."
xcrun simctl launch "$UDID" "$BUNDLE_ID"
sleep 4
xcrun simctl io "$UDID" screenshot "$OUT_DIR/01_today_flashcard.png"

capture_deeplink() {
  local url="$1"
  local file="$2"
  echo "==> Launching with -qaUrl $url -> $file"
  xcrun simctl launch --terminate-running-process "$UDID" "$BUNDLE_ID" -qaUrl "$url"
  sleep 3
  xcrun simctl io "$UDID" screenshot "$OUT_DIR/$file"
}

capture_deeplink "wortblick://word/sv_anfangen" "02_today_separable_verb.png"
capture_deeplink "wortblick://decks" "03_decks_library.png"
capture_deeplink "wortblick://quiz" "04_article_reflex_quiz.png"
capture_deeplink "wortblick://pinlock?word=a2_fleissig&mode=bilingual&wallpaper=nordicAurora" "05_widgets_bilingual_lock.png"
capture_deeplink "wortblick://pinlock?word=a2_antwort&mode=germanDaF&wallpaper=velvetPlum" "06_widgets_german_daf_lock.png"

xcrun simctl status_bar "$UDID" clear || true
ls -lh "$OUT_DIR"
