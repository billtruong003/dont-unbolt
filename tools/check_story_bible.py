"""Check the story bible's required sections and narrative anchors."""

import argparse
from pathlib import Path
import re


REQUIRED = {
    "Niên biểu 1997–1998": ("13/11/1997", "14/11/1997", "13–14/11/1998", "00:00–06:00"),
    "Số phận anh Tuấn": ("bỏ chạy vì sợ", "Chú Tư thấy anh chạy"),
    "Nhân vật và giọng nói": (
        "Dì Năm / Auntie Nam", "Hoàng / Hoang", "Chị Lan / Lan", "Hậu / Hau",
        "Chú Tư / Uncle Tu", "Minh / Minh", "Nam / Nam", "Anh Tuấn / Tuan",
        "Biết và có thể kể", "Giới hạn lời kể", "Giọng",
    ),
    "Đường cong cảm xúc của người trực": ("Chủ quan", "Nghi ngờ", "Bất an", "Kinh hoàng", "Kiệt sức"),
    "Camera và dấu hiệu nhận biết": (
        "CH-1", "CH-2", "CH-3", "CH-4", "ch2_phantom", "wrong_evidence", "doppelganger", "rule_violation",
    ),
    "Vật chứng và kết ca": ("Mô tả", "Chữ trên vật", "Suy nghĩ", "EV_12", "phá bê tông", "chờ xác minh"),
    "Thuật ngữ và từ lệch thời đại": (
        "gymer", "shipper", "shaker", "NDA", "moktak", "Bill The Dev Studio", "billthedevstudio.com",
    ),
    "Chửi thề": ("một đến hai chỗ", "cú hù đỉnh"),
}


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("bible", type=Path)
    args = parser.parse_args()

    try:
        parts = re.split(r"^## ([^\n]+)\n", args.bible.read_text(encoding="utf-8-sig"), flags=re.MULTILINE)
    except (OSError, UnicodeError) as error:
        parser.exit(1, f"BIBLE_INVALID: {error}\n")

    sections = dict(zip(parts[1::2], parts[2::2]))
    errors = []
    for section, anchors in REQUIRED.items():
        if section not in sections:
            errors.append(f"missing section: {section}")
            continue
        for anchor in anchors:
            if anchor.casefold() not in sections[section].casefold():
                errors.append(f"{section}: missing {anchor!r}")

    if errors:
        parser.exit(1, "BIBLE_INVALID\n" + "\n".join(errors) + "\n")
    print(f"BIBLE_OK: {len(REQUIRED)} required sections")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
