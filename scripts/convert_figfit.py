#!/usr/bin/env python3
"""Converts FigFit foods.csv & food_units.csv into Spoonful's compact gzip seed asset.

Usage:
    python scripts/convert_figfit.py <path_to_figfit_dir> [output_gz_path]

Dataset credit: Fig Fit (https://figfit.ir) — CC BY-NC-SA 4.0
"""

from __future__ import annotations

import csv
import gzip
import json
import os
import re
import sys
from collections import defaultdict

DIACRITICS_RE = re.compile(r"[\u064B-\u0652\u0656-\u065F\u0670]")
WS_RE = re.compile(r"\s+")
BIDI_CONTROL_RE = re.compile(r"[\u200E\u200F\u202A-\u202E\u2066-\u2069\uFEFF]")
PERSIAN_CHAR_RE = re.compile(r"[\u0600-\u06FF]")
LATIN_CHAR_RE = re.compile(r"[A-Za-z]")
EDGE_JUNK_RE = re.compile(r"^[\s\u200C\u200D\-_.,،/:؛]+|[\s\u200C\u200D\-_.,،/:؛]+$")


def clean_display_name(text: str) -> str:
    if not text:
        return ""
    s = BIDI_CONTROL_RE.sub("", text)
    s = WS_RE.sub(" ", s).strip()
    s = EDGE_JUNK_RE.sub("", s).strip()
    return s


def is_valid_persian_food_name(name: str) -> bool:
    if not name or len(name) < 2:
        return False
    # Strictly exclude any English/Latin characters (per product requirement: Persian-only food bank)
    if LATIN_CHAR_RE.search(name):
        return False
    if len(PERSIAN_CHAR_RE.findall(name)) < 2:
        return False
    # Must start with a Persian letter (avoid numeric-only or symbol-prefixed junk)
    if not PERSIAN_CHAR_RE.match(name[0]):
        return False
    return True

CHAR_MAP = str.maketrans(
    {
        "\u064A": "\u06CC",  # ي -> ی
        "\u0649": "\u06CC",  # ى -> ی
        "\u0626": "\u06CC",  # ئ -> ی
        "\u0643": "\u06A9",  # ك -> ک
        "\u0622": "\u0627",  # آ -> ا
        "\u0623": "\u0627",  # أ -> ا
        "\u0625": "\u0627",  # إ -> ا
        "\u0671": "\u0627",  # ٱ -> ا
        "\u0629": "\u0647",  # ة -> ه
        "\u0624": "\u0648",  # ؤ -> و
        "۰": "0", "٠": "0",
        "۱": "1", "١": "1",
        "۲": "2", "٢": "2",
        "۳": "3", "٣": "3",
        "۴": "4", "٤": "4",
        "۵": "5", "٥": "5",
        "۶": "6", "٦": "6",
        "۷": "7", "٧": "7",
        "۸": "8", "٨": "8",
        "۹": "9", "٩": "9",
    }
)


def normalize_persian(text: str) -> str:
    if not text:
        return ""
    s = text.strip().lower()
    s = s.replace("\u0640", "").replace("\u200C", "").replace("\u200D", "")
    s = DIACRITICS_RE.sub("", s)
    s = s.translate(CHAR_MAP)
    return WS_RE.sub(" ", s).strip()


def map_category_and_emoji(name_norm: str) -> tuple[str, str]:
    def has(*words: str) -> bool:
        return any(w in name_norm for w in words)

    if has("نان ", "نان", "باگت", "بربری", "سنگک", "لواش", "تافتون", "تست", "کروسان", "چاباتا"):
        if not has("خامه", "پنیری", "شکلات", "خرما"):
            return "breads", "🥖"
    if has("برنج", "پلو", "چلو", "ماکارونی", "پاستا", "رشته", "جو دوسر", "بلغور", "کینوا", "گندم", "لازانیا", "نودل"):
        return "riceGrains", "🍚"
    if has("خورش", "خورشت", "قورمه", "قیمه", "فسنجان", "ابگوشت", "دیزی", "اش ", "اش رشته", "سوپ", "حلیم", "عدسی", "خوراک", "دلمه", "کوفته", "کوکو", "کتلت", "املت", "پیتزا", "برگر", "ساندویچ", "اسنک", "کباب", "فلافل", "سمبوسه"):
        return "khoreshMain", "🍲"
    if has("مرغ", "گوشت", "ماهی", "تن ماهی", "میگو", "تخم مرغ", "پنیر", "ماست", "شیر ", "کشک", "خامه", "دوغ", "وی ", "پروتئین", "بوقلمون", "گوسفند", "گوساله", "جگر"):
        if not has("بستنی", "شکلات", "بیسکویت", "کیک", "شیرینی", "شیر بادام", "شیر نارگیل"):
            return "proteinDairy", "🍳"
    if has("سالاد", "سبزی", "خیار", "گوجه", "کاهو", "کلم", "هویج", "قارچ", "بادمجان", "کدو", "ترشی", "زیتون", "روغن", "سس "):
        return "vegetablesSides", "🥗"
    if has("سیب ", "موز", "پرتقال", "نارنگی", "هندوانه", "خربزه", "انگور", "انار", "توت", "خرما", "انجیر", "گیلاس", "البالو", "هلو", "شلیل", "اناناس", "کیوی", "لیمو", "اووکادو", "میوه", "کمپوت"):
        return "fruits", "🍎"
    if has("اجیل", "بادام", "گردو", "پسته", "فندق", "بادام زمینی", "تخمه", "شکلات", "کیک", "شیرینی", "بیسکویت", "بستنی", "گز", "سوهان", "باقلوا", "عسل", "مربا", "چای", "قهوه", "نسکافه", "اسپرسو", "لته", "کاپوچینو", "نوشابه", "ابمیوه", "ماءالشعیر", "دلستر", "نوشیدنی", "انرژی زا", "چیپس", "پفک", "پاستیل"):
        return "nutsSweetsDrinks", "☕"
    return "custom", "🥄"


def map_unit_type(raw_unit: str) -> str | None:
    u = normalize_persian(raw_unit)
    if u in ("گرم", "1 گرم"):
        return "gram"
    if any(k in u for k in ("قاشق غذاخوری", "قاشق سوپ")):
        return "tablespoon"
    if any(k in u for k in ("قاشق چایخوری", "قاشق مرباخوری")):
        return "teaspoon"
    if any(k in u for k in ("کفگیر", "ملاقه", "قاشق سرو")):
        return "servingSpoon"
    if "کوچک" in u:
        return "sizeS"
    if "متوسط" in u:
        return "sizeM"
    if "بزرگ" in u:
        return "sizeL"
    if any(
        k in u
        for k in (
            "عدد", "قطعه", "برش", "تکه", "تیکه", "ورق", "سیخ",
            "کف دست", "قوطی کبریت", "ساشه", "اسکوپ", "بسته", "حبه", "دانه", "دونه",
        )
    ):
        return "piece"
    return None


def round1(val: float) -> float:
    return round(val, 1)


def main() -> int:
    if len(sys.argv) < 2:
        print("Usage: python scripts/convert_figfit.py <figfit_dir> [output_gz]", file=sys.stderr)
        return 1

    figfit_dir = sys.argv[1]
    out_path = sys.argv[2] if len(sys.argv) >= 3 else os.path.join("assets", "seed", "figfit_foods.json.gz")
    curated_path = os.path.join("assets", "seed", "foods.json")

    # Collect existing curated normalized names so we never duplicate them
    existing_norms: set[str] = set()
    if os.path.exists(curated_path):
        with open(curated_path, encoding="utf-8") as f:
            payload = json.load(f)
            items = payload.get("foods", payload) if isinstance(payload, dict) else payload
            for item in items:
                if isinstance(item, dict) and item.get("nameFa"):
                    existing_norms.add(normalize_persian(item["nameFa"]))

    # Load units grouped by food_id
    units_by_food: dict[str, dict[str, float]] = defaultdict(dict)
    with open(os.path.join(figfit_dir, "food_units.csv"), encoding="utf-8-sig") as f:
        for row in csv.DictReader(f):
            fid = (row.get("food_id") or "").strip()
            uname = (row.get("name") or "").strip()
            try:
                mult = float(row.get("multiplier") or 0)
            except ValueError:
                continue
            if mult <= 0:
                continue
            mapped = map_unit_type(uname)
            if mapped is None:
                continue
            grams = round1(mult * 100.0)
            if grams <= 0 or grams > 5000:
                continue
            # Prefer exact standard gram=1.0 and keep first valid match per unit type
            if mapped == "gram":
                units_by_food[fid][mapped] = 1.0
            elif mapped not in units_by_food[fid]:
                units_by_food[fid][mapped] = grams

    # Deduplicate FigFit entries by normalized name
    best_by_norm: dict[str, tuple[int, list]] = {}
    with open(os.path.join(figfit_dir, "foods.csv"), encoding="utf-8-sig") as f:
        for row in csv.DictReader(f):
            fid = (row.get("id") or "").strip()
            name = clean_display_name(row.get("name") or "")
            if not fid or not is_valid_persian_food_name(name):
                continue
            norm = normalize_persian(name)
            if not norm or norm in existing_norms:
                continue
            try:
                kcal = round1(float(row.get("calories") or 0))
                fat = round1(float(row.get("fat") or 0))
                carbs = round1(float(row.get("carbs") or 0))
                protein = round1(float(row.get("protein") or 0))
            except ValueError:
                continue
            if kcal < 0 or kcal > 950 or fat < 0 or carbs < 0 or protein < 0:
                continue
            if fat > 105 or carbs > 105 or protein > 105:
                continue

            umap = units_by_food.get(fid, {})
            if "gram" not in umap:
                umap = {"gram": 1.0, **umap}
            units_list = [[ut, g] for ut, g in umap.items()]

            # Pick sensible default unit
            default_unit = "gram"
            for candidate in ("piece", "tablespoon", "servingSpoon", "sizeM", "gram"):
                if candidate in umap:
                    default_unit = candidate
                    break

            barcodes = [
                b.strip()
                for b in (row.get("barcodes") or "").split(";")
                if b.strip().isdigit() and 6 <= len(b.strip()) <= 18
            ]
            source_raw = (row.get("source") or "").strip()
            source = f"FigFit ({source_raw})" if source_raw else "FigFit"

            cat, emoji = map_category_and_emoji(norm)
            quality = len(units_list) * 2 + (3 if barcodes else 0) + (1 if (protein + carbs + fat) > 0 else 0)

            record = [
                f"ff_{fid}",
                name,
                norm,
                cat,
                emoji,
                default_unit,
                kcal,
                protein,
                carbs,
                fat,
                source,
                units_list,
                barcodes,
            ]

            prev = best_by_norm.get(norm)
            if prev is None or quality > prev[0]:
                best_by_norm[norm] = (quality, record)

    records = [entry[1] for entry in best_by_norm.values()]
    records.sort(key=lambda r: r[2])

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    payload = {
        "version": 4,
        "license": "CC BY-NC-SA 4.0 — Fig Fit (https://figfit.ir)",
        "foods": records,
    }
    raw_bytes = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with gzip.open(out_path, "wb", compresslevel=9) as gz:
        gz.write(raw_bytes)

    raw_mb = len(raw_bytes) / (1024 * 1024)
    gz_kb = os.path.getsize(out_path) / 1024
    barcode_count = sum(len(r[12]) for r in records)
    unit_count = sum(len(r[11]) for r in records)
    print(f"Exported {len(records)} unique foods, {unit_count} units, {barcode_count} barcodes")
    print(f"Raw JSON: {raw_mb:.2f} MB -> Gzipped: {gz_kb:.1f} KB ({out_path})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
