#!/usr/bin/env python3
"""Assemble full ~1,600+ word Goethe A1–A2–B1 vocabulary bundle from curated thematic shards."""

import importlib
import json
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SHARDS_DIR = Path(__file__).resolve().parent / "vocab_shards"
OUT_PATH = ROOT / "Shared" / "Resources" / "vocab_bundle.json"

sys.path.insert(0, str(SHARDS_DIR))

DECKS = [
    {
        "id": "goethe_a1_review",
        "title": "Con người, Gia đình & Nền tảng A1",
        "subtitle": "Gia đình, thông tin cá nhân, thời gian, cảm xúc & giao tiếp A1 hay quên",
        "cefrRange": "A1–A2",
        "badgeText": "Nền tảng",
        "defaultEnabled": True,
    },
    {
        "id": "goethe_a2_core",
        "title": "Hành chính, Ngân hàng & Giao tiếp A2",
        "subtitle": "Giấy tờ, bưu điện, tài khoản ngân hàng, dịch vụ & tình huống thi nói/viết A2",
        "cefrRange": "A2",
        "badgeText": "Trọng tâm thi",
        "defaultEnabled": True,
    },
    {
        "id": "housing_furniture_a1_a2",
        "title": "Nhà cửa, Nội thất & Sinh hoạt",
        "subtitle": "Thuê nhà, hợp đồng, đồ gia dụng, sửa chữa & công việc hằng ngày trong nhà",
        "cefrRange": "A1–A2",
        "badgeText": "Chủ đề thi",
        "defaultEnabled": True,
    },
    {
        "id": "food_shopping_a1_a2",
        "title": "Ẩm thực, Siêu thị & Mua sắm",
        "subtitle": "Thực phẩm, nấu ăn, gọi món nhà hàng, bao bì, cân đo & thanh toán",
        "cefrRange": "A1–A2",
        "badgeText": "Chủ đề thi",
        "defaultEnabled": True,
    },
    {
        "id": "travel_transport_a1_a2",
        "title": "Đi lại, Tàu xe & Khách sạn",
        "subtitle": "Nhà ga, sân bay, giao thông đường bộ, đặt phòng khách sạn & chỉ đường",
        "cefrRange": "A1–A2",
        "badgeText": "Chủ đề thi",
        "defaultEnabled": True,
    },
    {
        "id": "health_body_a1_a2",
        "title": "Cơ thể, Bác sĩ & Sức khỏe",
        "subtitle": "Bộ phận cơ thể, triệu chứng bệnh, phòng khám, hiệu thuốc & chăm sóc cá nhân",
        "cefrRange": "A1–A2",
        "badgeText": "Chủ đề thi",
        "defaultEnabled": True,
    },
    {
        "id": "work_school_a1_a2",
        "title": "Trường học, Đào tạo & Công việc",
        "subtitle": "Lớp học, đại học, nghề nghiệp, hồ sơ xin việc, hợp đồng & môi trường công sở",
        "cefrRange": "A1–A2",
        "badgeText": "Chủ đề thi",
        "defaultEnabled": True,
    },
    {
        "id": "leisure_media_a1_a2",
        "title": "Giải trí, Trang phục, Thời tiết & Media",
        "subtitle": "Quần áo, thời tiết, thiên nhiên, thể thao, âm nhạc, máy tính & Internet",
        "cefrRange": "A1–A2",
        "badgeText": "Chủ đề thi",
        "defaultEnabled": True,
    },
    {
        "id": "separable_verbs_a1_a2",
        "title": "Động từ Tách & Phản thân Trọng tâm",
        "subtitle": "Động từ tách có dấu · (an·fangen, um·steigen...) & động từ bất quy tắc hay gặp",
        "cefrRange": "A1–A2",
        "badgeText": "Ngữ pháp",
        "defaultEnabled": True,
    },
    {
        "id": "gender_traps_a1_a2",
        "title": "Bẫy Mạo từ der / die / das",
        "subtitle": "Danh từ dễ nhầm giống nhất đối với người Việt kèm mẹo hậu tố ghi nhớ nhanh",
        "cefrRange": "A1–A2",
        "badgeText": "Bẫy thi",
        "defaultEnabled": True,
    },
    {
        "id": "adjectives_connectors_a1_a2",
        "title": "Tính từ & Cặp Trái nghĩa Cốt lõi",
        "subtitle": "Tính từ miêu tả, trạng thái & các cặp đối lập giúp tăng điểm bài Viết/Nói A2",
        "cefrRange": "A1–A2",
        "badgeText": "Từ vựng ăn điểm",
        "defaultEnabled": True,
    },
    {
        "id": "bridge_b1",
        "title": "Bước đệm Goethe B1 (~300 từ)",
        "subtitle": "Tranh luận, xã hội, pháp luật, môi trường, khí hậu & công nghệ chuẩn B1",
        "cefrRange": "B1",
        "badgeText": "Nâng cao",
        "defaultEnabled": False,
    },
]

SHARD_MODULES = [
    "shard_01",
    "shard_02",
    "shard_03",
    "shard_04",
    "shard_05",
    "shard_06",
    "shard_07",
    "shard_08",
    "shard_09",
]


def norm_key(w: dict) -> str:
    stem = w["headword"].replace("·", "").strip().lower()
    # Distinguish homonyms with different noun genders (e.g. der See vs die See, der Teil vs das Teil)
    art = (w.get("article") or "").lower()
    return f"{stem}:{w['pos']}:{art}"


def main() -> None:
    from helpers import auto_gender_tip, auto_ipa
    import shard_base160

    valid_deck_ids = {d["id"] for d in DECKS}
    seen_keys: set[str] = set()
    seen_ids: set[str] = set()
    merged: list[dict] = []

    # 1. Preserve all 160 original curated entries & exact IDs first
    for w in shard_base160.WORDS:
        item = dict(w)
        if item["pos"] == "n" and not item.get("genderRuleTip"):
            item["genderRuleTip"] = auto_gender_tip(item["article"], item["headword"])
        seen_keys.add(norm_key(item))
        seen_ids.add(item["id"])
        merged.append(item)

    # 2. Load and deduplicate all 8 thematic shards
    for mod_name in SHARD_MODULES:
        mod = importlib.import_module(mod_name)
        shard_words = getattr(mod, "SHARD_WORDS", [])
        added_from_shard = 0
        for raw_w in shard_words:
            w = dict(raw_w)
            assert w["deckId"] in valid_deck_ids, f"{mod_name}: invalid deckId {w['deckId']}"
            k = norm_key(w)
            if k in seen_keys:
                continue
            seen_keys.add(k)

            # Ensure unique ID
            base_id = w["id"]
            uid = base_id
            suffix = 2
            while uid in seen_ids:
                uid = f"{base_id}_{suffix}"
                suffix += 1
            w["id"] = uid
            seen_ids.add(uid)

            if not w.get("ipa"):
                w["ipa"] = auto_ipa(w["headword"])
            if w["pos"] == "n" and not w.get("genderRuleTip"):
                w["genderRuleTip"] = auto_gender_tip(w["article"], w["headword"])

            merged.append(w)
            added_from_shard += 1
        print(f"  + {mod_name}: {added_from_shard}/{len(shard_words)} unique words added")

    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    bundle = {
        "version": 2,
        "title": "WortBlick Goethe A1–A2–B1 Full Thematic Bundle",
        "decks": DECKS,
        "words": merged,
    }
    OUT_PATH.write_text(
        json.dumps(bundle, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )

    by_cefr = Counter(w["cefr"] for w in merged)
    by_deck = Counter(w["deckId"] for w in merged)
    print(f"\nWrote {len(merged)} total unique words across {len(DECKS)} decks to {OUT_PATH}")
    print("By CEFR:", dict(by_cefr))
    for d in DECKS:
        print(f"  - {d['id']}: {by_deck[d['id']]} words ({d['title']})")


if __name__ == "__main__":
    main()
