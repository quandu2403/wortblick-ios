#!/usr/bin/env python3
"""End-to-end validator for WortBlick 1,600+ word dataset, Sideloadly $0 safety, Swift checks, and assets."""

import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

REQUIRED_DECKS = {
    "goethe_a1_review",
    "goethe_a2_core",
    "housing_furniture_a1_a2",
    "food_shopping_a1_a2",
    "travel_transport_a1_a2",
    "health_body_a1_a2",
    "work_school_a1_a2",
    "leisure_media_a1_a2",
    "separable_verbs_a1_a2",
    "gender_traps_a1_a2",
    "adjectives_connectors_a1_a2",
    "bridge_b1",
}

REQUIRED_SWIFT_FILES = [
    "Shared/Models/VocabModels.swift",
    "Shared/Models/WortBlickActivityAttributes.swift",
    "Shared/Data/VocabCatalog.swift",
    "Shared/Theme/KarteiTheme.swift",
    "Shared/Intents/WortBlickIntents.swift",
    "App/WortBlickApp.swift",
    "App/Store/StudyStore.swift",
    "App/Store/LiveActivityManager.swift",
    "App/Views/MainTabView.swift",
    "App/Views/TodayFlashcardView.swift",
    "App/Views/DecksLibraryView.swift",
    "App/Views/CustomWordSheetView.swift",
    "App/Views/ArticleReflexQuizView.swift",
    "App/Views/WidgetStudioView.swift",
    "Widgets/WortBlickWidgetsBundle.swift",
    "Widgets/LockScreenLiveActivityWidget.swift",
    "Widgets/KarteiHomeWidget.swift",
    "Widgets/ArticleQuizHomeWidget.swift",
]

FORBIDDEN_SIDELOAD_PATTERNS = [
    "com.apple.security.application-groups",
    "UserDefaults(suiteName:",
    "aps-environment",
]

FORBIDDEN_STUB_MARKERS = [
    "TODO",
    "FIXME",
    "fatalError(\"Not implemented",
]


def check_balanced_delimiters(text: str, rel_path: str, errors: list[str]) -> None:
    """Verify {}, (), [] balance ignoring single-line, multi-line, and multiline triple-quoted strings."""
    stack: list[tuple[str, int]] = []
    pairs = {"{": "}", "(": ")", "[": "]"}
    closing = {v: k for k, v in pairs.items()}
    i = 0
    n = len(text)
    line = 1
    in_line_comment = False
    in_block_comment = False
    in_string = False
    in_multiline_string = False
    in_raw_regex = False

    while i < n:
        ch = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        nxt2 = text[i + 2] if i + 2 < n else ""

        if ch == "\n":
            line += 1
            in_line_comment = False
            in_raw_regex = False
            i += 1
            continue
        if in_line_comment:
            i += 1
            continue
        if in_block_comment:
            if ch == "*" and nxt == "/":
                in_block_comment = False
                i += 2
            else:
                i += 1
            continue
        if in_multiline_string:
            if ch == "\\" :
                i += 2
                continue
            if ch == '"' and nxt == '"' and nxt2 == '"':
                in_multiline_string = False
                i += 3
                continue
            i += 1
            continue
        if in_raw_regex:
            if ch == '"' and nxt == "#":
                in_raw_regex = False
                i += 2
                continue
            i += 1
            continue
        if in_string:
            if ch == "\\":
                i += 2
                continue
            if ch == '"':
                in_string = False
            i += 1
            continue

        if ch == "/" and nxt == "/":
            in_line_comment = True
            i += 2
            continue
        if ch == "/" and nxt == "*":
            in_block_comment = True
            i += 2
            continue
        if ch == "#" and nxt == '"':
            in_raw_regex = True
            i += 2
            continue
        if ch == '"' and nxt == '"' and nxt2 == '"':
            in_multiline_string = True
            i += 3
            continue
        if ch == '"':
            in_string = True
            i += 1
            continue

        if ch in pairs:
            stack.append((ch, line))
        elif ch in closing:
            if not stack or stack[-1][0] != closing[ch]:
                errors.append(f"{rel_path}:{line}: unmatched '{ch}'")
                return
            stack.pop()
        i += 1

    if stack:
        ch, ln = stack[-1]
        errors.append(f"{rel_path}:{ln}: unclosed '{ch}'")


def validate_vocab(errors: list[str]) -> None:
    vocab_path = ROOT / "Shared" / "Resources" / "vocab_bundle.json"
    if not vocab_path.exists():
        errors.append("Missing Shared/Resources/vocab_bundle.json")
        return

    raw = vocab_path.read_text(encoding="utf-8")
    data = json.loads(raw)
    decks = data.get("decks", [])
    words = data.get("words", [])

    deck_ids = {d["id"] for d in decks}
    if not REQUIRED_DECKS.issubset(deck_ids):
        errors.append(f"Missing required decks: {REQUIRED_DECKS - deck_ids}")

    if len(words) < 1500:
        errors.append(f"Expected >= 1500 words, found {len(words)}")

    seen_ids: set[str] = set()
    deck_counts = {d: 0 for d in REQUIRED_DECKS}
    german_specials = set("äöüßÄÖÜ")
    has_german_umlaut = False
    has_vietnamese = False

    for idx, w in enumerate(words):
        wid = w.get("id", f"index_{idx}")
        if wid in seen_ids:
            errors.append(f"Duplicate word id: {wid}")
        seen_ids.add(wid)

        did = w.get("deckId")
        if did not in deck_ids:
            errors.append(f"{wid}: unknown deckId '{did}'")
        elif did in deck_counts:
            deck_counts[did] += 1

        pos = w.get("pos")
        head = w.get("headword", "")
        article = w.get("article")
        plural = w.get("plural")
        verb_forms = w.get("verbForms")
        comp = w.get("comparative")
        meaning_vi = w.get("meaningVi", "")
        def_de = w.get("definitionDe", "")
        ex_de = w.get("exampleDe", "")
        ex_vi = w.get("exampleVi", "")

        if pos == "n":
            if article not in {"der", "die", "das"}:
                errors.append(f"{wid}: noun has invalid article '{article}'")
            if not plural:
                errors.append(f"{wid}: noun missing plural")
        elif pos == "v":
            if article is not None:
                errors.append(f"{wid}: verb must have null article")
            if not verb_forms:
                errors.append(f"{wid}: verb missing verbForms")
        elif pos == "adj":
            if article is not None:
                errors.append(f"{wid}: adj must have null article")
            if not comp:
                errors.append(f"{wid}: adj missing comparative")
        else:
            errors.append(f"{wid}: invalid pos '{pos}'")

        if not meaning_vi or not ex_vi:
            errors.append(f"{wid}: empty Vietnamese meaning or example")
        if not def_de or not def_de[-1] in {".", "!", "?"}:
            errors.append(f"{wid}: definitionDe must be non-empty sentence ending with punctuation")
        if not ex_de:
            errors.append(f"{wid}: empty exampleDe")

        if any(c in german_specials for c in head + def_de + ex_de):
            has_german_umlaut = True
        if any(ord(c) > 127 for c in meaning_vi + ex_vi):
            has_vietnamese = True

    if not has_german_umlaut:
        errors.append("Corpus missing German umlaut/eszett characters")
    if not has_vietnamese:
        errors.append("Corpus missing Vietnamese diacritic characters")

    for did, cnt in deck_counts.items():
        if cnt < 45:
            errors.append(f"Deck '{did}' has too few words: {cnt}")


def validate_sideload_and_swift(errors: list[str]) -> None:
    entitlements = list(ROOT.rglob("*.entitlements"))
    if entitlements:
        errors.append(f"Forbidden .entitlements files present for free Sideloadly: {entitlements}")

    for rel in REQUIRED_SWIFT_FILES:
        p = ROOT / rel
        if not p.exists():
            errors.append(f"Missing Swift file: {rel}")
            continue
        txt = p.read_text(encoding="utf-8")
        check_balanced_delimiters(txt, rel, errors)
        for pat in FORBIDDEN_SIDELOAD_PATTERNS:
            if pat in txt:
                errors.append(f"{rel}: contains forbidden App Group/push pattern '{pat}'")
        for marker in FORBIDDEN_STUB_MARKERS:
            if marker in txt:
                errors.append(f"{rel}: contains stub marker '{marker}'")

    lock_txt = (ROOT / "Widgets/LockScreenLiveActivityWidget.swift").read_text(encoding="utf-8")
    if ".activityBackgroundTint(.clear)" not in lock_txt:
        errors.append("LockScreenLiveActivityWidget.swift must apply .activityBackgroundTint(.clear)")

    for hw in ["Widgets/KarteiHomeWidget.swift", "Widgets/ArticleQuizHomeWidget.swift"]:
        hw_txt = (ROOT / hw).read_text(encoding="utf-8")
        if ".containerBackground(for: .widget)" not in hw_txt:
            errors.append(f"{hw}: must apply .containerBackground(for: .widget)")

    for shared_swift in (ROOT / "Shared").rglob("*.swift"):
        stxt = shared_swift.read_text(encoding="utf-8")
        if "import UIKit" in stxt or "import AVFoundation" in stxt:
            errors.append(f"{shared_swift.relative_to(ROOT)}: Shared/ must not import UIKit/AVFoundation")

    proj_path = ROOT / "project.yml"
    if not proj_path.exists():
        errors.append("Missing project.yml")
    else:
        ptxt = proj_path.read_text(encoding="utf-8")
        for req in [
            "com.wortblick.app",
            "com.wortblick.app.widgets",
            "NSSupportsLiveActivities: true",
            "com.apple.widgetkit-extension",
            "Shared/Resources/vocab_bundle.json",
        ]:
            if req not in ptxt:
                errors.append(f"project.yml missing required setting: {req}")
        for pat in FORBIDDEN_SIDELOAD_PATTERNS:
            if pat in ptxt:
                errors.append(f"project.yml contains forbidden entitlement pattern '{pat}'")

    wf_path = ROOT / ".github" / "workflows" / "build-ipa.yml"
    if not wf_path.exists():
        errors.append("Missing .github/workflows/build-ipa.yml")


def validate_assets(errors: list[str]) -> None:
    icon = ROOT / "App" / "Assets.xcassets" / "AppIcon.appiconset" / "AppIcon.png"
    if not icon.exists():
        errors.append("Missing AppIcon.png")
        return
    raw = icon.read_bytes()
    if len(raw) < 26 or raw[:8] != b"\x89PNG\r\n\x1a\n" or raw[12:16] != b"IHDR":
        errors.append("AppIcon.png is not a valid PNG file")
        return
    width, height, bit_depth, color_type = struct.unpack(">IIBB", raw[16:26])
    if (width, height) != (1024, 1024):
        errors.append(f"AppIcon.png must be 1024x1024, got {(width, height)}")
    if color_type != 2:
        errors.append(f"AppIcon.png must be RGB (color_type=2, no alpha channel), got color_type={color_type}")


def main() -> int:
    errors: list[str] = []
    validate_vocab(errors)
    validate_sideload_and_swift(errors)
    validate_assets(errors)

    if errors:
        print(f"VALIDATION FAILED ({len(errors)} errors):")
        for err in errors[:30]:
            print("  -", err)
        return 1

    vocab = json.loads((ROOT / "Shared/Resources/vocab_bundle.json").read_text(encoding="utf-8"))
    print(f"VALIDATION PASSED: {len(vocab['words'])} words, {len(vocab['decks'])} decks, {len(REQUIRED_SWIFT_FILES)} Swift files, Sideloadly $0 clean.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
