#!/usr/bin/env python3
"""Shared helpers, German IPA approximator, and noun gender-rule enricher for WortBlick shards."""

import re
from typing import Optional


def slugify_german(text: str) -> str:
    s = text.strip().lower().replace("·", "")
    for k, v in [("ä", "ae"), ("ö", "oe"), ("ü", "ue"), ("ß", "ss")]:
        s = s.replace(k, v)
    s = re.sub(r"[^a-z0-9]+", "_", s).strip("_")
    return s or "wort"


def auto_ipa(headword: str) -> str:
    """Clean High-German broad phonetic transcription when explicit IPA is omitted."""
    w = headword.strip().replace("·", "")
    # Work on lowercase while preserving standard German digraph rules
    s = w.lower()
    # Handle common suffixes/clusters first
    replacements = [
        ("tsch", "tʃ"),
        ("sch", "ʃ"),
        ("ch", "x"),
        ("ck", "k"),
        ("ph", "f"),
        ("qu", "kv"),
        ("tion", "tsjoːn"),
        ("äu", "ɔɪ̯"),
        ("eu", "ɔɪ̯"),
        ("ei", "aɪ̯"),
        ("ai", "aɪ̯"),
        ("au", "aʊ̯"),
        ("ie", "iː"),
        ("aa", "aː"),
        ("ee", "eː"),
        ("oo", "oː"),
        ("ah", "aː"),
        ("eh", "eː"),
        ("ih", "iː"),
        ("oh", "oː"),
        ("uh", "uː"),
        ("äh", "ɛː"),
        ("öh", "øː"),
        ("üh", "yː"),
        ("ng", "ŋ"),
        ("nk", "ŋk"),
        ("pf", "pf"),
        ("tz", "ts"),
        ("ß", "s"),
    ]
    # Word-initial sp / st -> ʃp / ʃt
    s = re.sub(r"\bsp", "ʃp", s)
    s = re.sub(r"\bst", "ʃt", s)
    for old, new in replacements:
        s = s.replace(old, new)
    # Palatal ich-Laut after front vowels/consonants
    s = re.sub(r"(?<=[ieɛäöüʏølnr])x", "ç", s)
    s = re.sub(r"ɪx$", "ɪç", s)
    s = re.sub(r"ig$", "ɪç", s)
    s = re.sub(r"er$", "ɐ", s)
    char_map = {
        "z": "ts",
        "w": "v",
        "v": "f",
        "j": "j",
        "y": "y",
        "ä": "ɛ",
        "ö": "ø",
        "ü": "ʏ",
        "c": "k",
        "r": "ʁ",
    }
    out = "".join(char_map.get(ch, ch) for ch in s)
    return f"/ˈ{out}/"


def auto_gender_tip(article: str, headword: str) -> Optional[str]:
    clean = headword.replace("·", "").strip()
    low = clean.lower()
    if article == "die":
        for suf, msg in [
            ("ung", "100% danh từ tận cùng bằng -ung mang giống cái (die)."),
            ("heit", "100% danh từ tận cùng bằng -heit mang giống cái (die)."),
            ("keit", "100% danh từ tận cùng bằng -keit mang giống cái (die)."),
            ("schaft", "100% danh từ tận cùng bằng -schaft mang giống cái (die)."),
            ("ion", "Danh từ mượn tận cùng bằng -ion luôn mang giống cái (die)."),
            ("tät", "Danh từ tận cùng bằng -tät luôn mang giống cái (die)."),
            ("ik", "Hầu hết danh từ tận cùng bằng -ik mang giống cái (die)."),
            ("ei", "Danh từ chỉ nơi chốn/ngành nghề đuôi -ei luôn là giống cái (die)."),
            ("enz", "Danh từ tận cùng bằng -enz luôn mang giống cái (die)."),
            ("anz", "Danh từ tận cùng bằng -anz luôn mang giống cái (die)."),
            ("ur", "Phần lớn danh từ đuôi -ur mang giống cái (die)."),
            ("in", "Danh từ chỉ người nữ đuôi -in luôn mang giống cái (die)."),
        ]:
            if low.endswith(suf):
                return msg
        if low.endswith("e"):
            return "Khoảng 90% danh từ tiếng Đức kết thúc bằng -e mang giống cái (die)."
    elif article == "das":
        for suf, msg in [
            ("chen", "100% danh từ giảm nhẹ đuôi -chen mang giống trung (das)."),
            ("lein", "100% danh từ giảm nhẹ đuôi -lein mang giống trung (das)."),
            ("ment", "Phần lớn danh từ tận cùng bằng -ment mang giống trung (das)."),
            ("um", "Danh từ gốc Latinh tận cùng bằng -um luôn mang giống trung (das)."),
            ("ma", "Nhiều danh từ gốc Hy Lạp đuôi -ma mang giống trung (das)."),
            ("nis", "Khoảng 75% danh từ kết thúc bằng -nis mang giống trung (das)."),
        ]:
            if low.endswith(suf):
                return msg
        if low.startswith("ge") and len(low) > 4:
            return "Nhiều danh từ tập hợp bắt đầu bằng tiền tố Ge- mang giống trung (das)."
    elif article == "der":
        for suf, msg in [
            ("ling", "100% danh từ tận cùng bằng -ling mang giống đực (der)."),
            ("ismus", "100% danh từ tận cùng bằng -ismus mang giống đực (der)."),
            ("ig", "Danh từ kết thúc bằng -ig thường mang giống đực (der)."),
            ("or", "Danh từ tận cùng bằng -or thường mang giống đực (der)."),
            ("er", "Phần lớn danh từ chỉ tác nhân/dụng cụ đuôi -er mang giống đực (der)."),
        ]:
            if low.endswith(suf):
                return msg
    return None


def make_noun(
    deck_id: str,
    cefr: str,
    article: str,
    headword: str,
    plural: str,
    meaning_vi: str,
    definition_de: str,
    example_de: str,
    example_vi: str,
    ipa: str = "",
    synonym: Optional[str] = None,
    antonym: Optional[str] = None,
    gender_rule_tip: Optional[str] = None,
    structure_note: Optional[str] = None,
    wid: Optional[str] = None,
) -> dict:
    def_clean = definition_de.strip()
    if def_clean and not def_clean.endswith("."):
        def_clean += "."
    pl = plural.strip()
    if pl and pl != "kein Pl." and not pl.startswith("die "):
        pl = f"die {pl}"
    return {
        "id": wid or f"{cefr.lower()}_{slugify_german(headword)}_n",
        "deckId": deck_id,
        "cefr": cefr,
        "pos": "n",
        "article": article,
        "headword": headword.strip(),
        "ipa": ipa.strip() if ipa.strip() else auto_ipa(headword),
        "plural": pl or "kein Pl.",
        "verbForms": None,
        "comparative": None,
        "meaningVi": meaning_vi.strip(),
        "definitionDe": def_clean,
        "synonym": synonym,
        "antonym": antonym,
        "exampleDe": example_de.strip(),
        "exampleVi": example_vi.strip(),
        "genderRuleTip": gender_rule_tip or auto_gender_tip(article, headword),
        "structureNote": structure_note,
    }


def make_verb(
    deck_id: str,
    cefr: str,
    headword: str,
    verb_forms: str,
    meaning_vi: str,
    definition_de: str,
    example_de: str,
    example_vi: str,
    ipa: str = "",
    synonym: Optional[str] = None,
    antonym: Optional[str] = None,
    structure_note: Optional[str] = None,
    wid: Optional[str] = None,
) -> dict:
    def_clean = definition_de.strip()
    if def_clean and not def_clean.endswith("."):
        def_clean += "."
    note = structure_note
    if note is None and "·" in headword:
        parts = headword.split("·", 1)
        note = f"Động từ tách (trennbar): tiền tố „{parts[0]}-“ đứng cuối câu đơn ở hiện tại."
    return {
        "id": wid or f"{cefr.lower()}_{slugify_german(headword)}_v",
        "deckId": deck_id,
        "cefr": cefr,
        "pos": "v",
        "article": None,
        "headword": headword.strip(),
        "ipa": ipa.strip() if ipa.strip() else auto_ipa(headword),
        "plural": None,
        "verbForms": verb_forms.strip(),
        "comparative": None,
        "meaningVi": meaning_vi.strip(),
        "definitionDe": def_clean,
        "synonym": synonym,
        "antonym": antonym,
        "exampleDe": example_de.strip(),
        "exampleVi": example_vi.strip(),
        "genderRuleTip": None,
        "structureNote": note,
    }


def make_adj(
    deck_id: str,
    cefr: str,
    headword: str,
    comparative: str,
    meaning_vi: str,
    definition_de: str,
    example_de: str,
    example_vi: str,
    ipa: str = "",
    synonym: Optional[str] = None,
    antonym: Optional[str] = None,
    structure_note: Optional[str] = None,
    wid: Optional[str] = None,
) -> dict:
    def_clean = definition_de.strip()
    if def_clean and not def_clean.endswith("."):
        def_clean += "."
    return {
        "id": wid or f"{cefr.lower()}_{slugify_german(headword)}_adj",
        "deckId": deck_id,
        "cefr": cefr,
        "pos": "adj",
        "article": None,
        "headword": headword.strip(),
        "ipa": ipa.strip() if ipa.strip() else auto_ipa(headword),
        "plural": None,
        "verbForms": None,
        "comparative": comparative.strip(),
        "meaningVi": meaning_vi.strip(),
        "definitionDe": def_clean,
        "synonym": synonym,
        "antonym": antonym,
        "exampleDe": example_de.strip(),
        "exampleVi": example_vi.strip(),
        "genderRuleTip": None,
        "structureNote": structure_note,
    }
