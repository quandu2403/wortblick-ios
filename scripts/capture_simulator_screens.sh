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

# 1-4: Tab Hôm nay (Danh từ A1, Động từ tách, Tính từ A2, Che nghĩa tự nhẩm)
capture_route "01_today_noun_a1.png" "wortblick://word/a1_kuehlschrank"
capture_route "02_today_separable_verb.png" "wortblick://word/sv_anfangen"
capture_route "03_today_adjective_a2.png" "wortblick://word/a2_fleissig"
capture_route "04_today_hidden_meaning.png" "wortblick://word/a2_erfolg" "-qaHideMeaning"

# 5-7: Tab Kho từ (Phần trên, Phần cuộn đáy 5 bộ + Sổ tay sao, Danh sách từ trong bộ A2)
capture_route "05_decks_top.png" "wortblick://decks"
capture_route "06_decks_bottom.png" "wortblick://decks" "-qaScrollBottom"
capture_route "07_deck_word_list.png" "wortblick://decks" "-qaOpenDeckA2"

# 8-9: Tab Phản xạ 60s (Đang hỏi & Đã chọn đúng hiện Mẹo quy tắc giống)
capture_route "08_quiz_prompt.png" "wortblick://quiz" "-qaQuizDeterministic"
capture_route "09_quiz_answered_tip.png" "wortblick://quiz" "-qaQuizDeterministic" "-qaQuizAnswered"

# 10-14: Tab Widget Studio (3 kiểu Lock Screen: Việt trau chuốt der Erfolg, Thuần Đức DaF, Song ngữ gọn + Home Widgets 4x2/2x2 + Cấu hình Bộ từ)
capture_route "10_widgets_lock_erfolg_vi.png" "wortblick://pinlock?word=a2_erfolg&mode=vietnamese&wallpaper=cosmosAlpine"
capture_route "11_widgets_lock_antwort_daf.png" "wortblick://pinlock?word=a2_antwort&mode=germanDaF&wallpaper=velvetPlum"
capture_route "12_widgets_lock_fleissig_bi.png" "wortblick://pinlock?word=a2_fleissig&mode=bilingual&wallpaper=nordicAurora"
capture_route "13_widgets_home_bottom.png" "wortblick://widgets" "-qaScrollBottom"
capture_route "14_widgets_tab2_config.png" "wortblick://widgets" "-qaStudioTab1"

# 15: Tùy chỉnh học tập (Settings Sheet)
capture_route "15_settings_sheet.png" "wortblick://today" "-qaOpenSettings"

xcrun simctl status_bar "$UDID" clear || true
ls -lh "$OUT_DIR"
