"""Build the standalone Vietnamese and English itch.io launch kits."""

import argparse
from pathlib import Path
from textwrap import dedent

from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[1]
FONT = ROOT / "assets" / "fonts" / "segoeuib.ttf"
COVER_SIZE = (630, 500)
BANNER_SIZE = (960, 300)
CREAM = (246, 237, 218)
RED = (204, 69, 59)

CSS = """
body, .game_page {
  background: #0d0b0b;
  color: #f3ead9;
}
.game_page .inner_column {
  background: #171211;
  border-top: 3px solid #b7463d;
}
.game_page .formatted_description { max-width: 66ch; line-height: 1.68; }
.game_page h1, .game_page h2, .game_page h3 { color: #fff4df; }
.game_page a { color: #ffb9a5; text-decoration-thickness: 0.08em; }
.game_page a:focus-visible { outline: 2px solid #ffb9a5; outline-offset: 4px; }
.game_page .button { background: #9e352f; color: #fff4df; }
.game_page .button:hover { background: #b8443e; }
"""

KITS = {
    "VI": {
        "title": ("ĐỪNG MỞ CỬA", "CHO CHÚNG"),
        "cover": "bia.png",
        "banner": "anh-tieu-de.png",
        "description_file": "mo-ta.md",
        "readme_file": "huong-dan.md",
        "css_file": "giao-dien.css",
        "description": """
            # ĐỪNG MỞ CỬA CHO CHÚNG

            Nửa đêm ở chung cư Hoàng Hôn, Sài Gòn, năm 1998. Bạn nhận ca bảo vệ Lô C. Người ngoài cửa gọi đúng tên bạn và nói đúng số phòng. Họ có thể đang nói thật.

            Soi lỗ cửa, dò tần số của bốn kênh camera và dành các cuộc gọi lên căn hộ cho những lượt khó đoán nhất. Cư dân thật có thể để lại nhang, cầu chì hay cà phê. Mở nhầm cửa có thể khiến bạn mất những thứ đó, đúng lúc cần chúng nhất.

            - Một ca trực kéo dài khoảng 24 phút, từ nửa đêm đến bình minh.
            - Sáu kết cục, cùng vật chứng về vụ ngập hầm B1.
            - Đồ họa 3D phong cách máy chơi game thập niên 1990 và âm thanh hành lang.
            - Bàn phím, chuột, tay cầm, chỉnh góc nhìn, giảm nhấp nháy và phụ đề âm thanh.

            **Windows 64 bit.** Giải nén rồi chạy DontUnbolt.exe. Giữ tệp dữ liệu .pck cạnh tệp chạy.

            **Phát triển và phát hành bởi Bill Studio.**
        """,
        "readme": """
            # Bộ tư liệu phát hành

            - bia.png là ảnh bìa 630 × 500.
            - anh-tieu-de.png là ảnh đầu trang 960 × 300.
            - mo-ta.md là nội dung giới thiệu bằng tiếng Việt.
            - giao-dien.css là mẫu định dạng trang.
        """,
    },
    "EN": {
        "title": ("DON'T", "UNBOLT"),
        "cover": "cover.png",
        "banner": "banner.png",
        "description_file": "description.md",
        "readme_file": "readme.md",
        "css_file": "itch-theme.css",
        "description": """
            # DON'T UNBOLT

            Saigon, 1998. You take the midnight watch at Twilight Apartments, Block C. The person at the door knows your name and gives you a room number. They might be telling the truth.

            Look through the peephole, tune four CCTV feeds, and save your apartment calls for the visitors you can't place. A real resident might bring incense, a spare fuse, or coffee. Let the wrong person in and those supplies may disappear exactly when you need them.

            - One night watch lasts about 24 minutes, from midnight to dawn.
            - Six endings and physical evidence from the Basement B1 flood.
            - 1990s-inspired 3D visuals and sounds that travel along the corridor.
            - Keyboard, mouse, and controller input, adjustable field of view, reduced flashing, and sound captions.

            **Windows 64-bit.** Extract the archive and launch DontUnbolt.exe. Keep the .pck beside the executable.

            **Developed and published by Bill Studio.**
        """,
        "readme": """
            # Launch assets

            - cover.png is the 630 × 500 cover image.
            - banner.png is the 960 × 300 page banner.
            - description.md contains the English store description.
            - itch-theme.css contains page styling.
        """,
    },
}


def fit_title(lines, width, start_size):
    for size in range(start_size, 20, -1):
        font = ImageFont.truetype(str(FONT), size)
        if max(font.getlength(line) for line in lines) <= width:
            return font
    return ImageFont.truetype(str(FONT), 20)


def composite(source, dimensions, is_cover):
    with Image.open(source) as picture:
        background = ImageOps.fit(picture.convert("RGB"), dimensions, Image.Resampling.LANCZOS)
    overlay = Image.new("RGBA", dimensions)
    fade = ImageDraw.Draw(overlay)
    width, height = dimensions
    if is_cover:
        for y in range(height):
            strength = int(25 + 200 * (y / height) ** 2.6)
            fade.line((0, y, width, y), fill=(12, 5, 6, strength))
    else:
        for x in range(width):
            strength = int(35 + 200 * (1.0 - x / width) ** 1.5)
            fade.line((x, 0, x, height), fill=(12, 5, 6, strength))
    return Image.alpha_composite(background.convert("RGBA"), overlay).convert("RGB")


def write_art(source, output, lines, dimensions, is_cover):
    artwork = composite(source, dimensions, is_cover)
    draw = ImageDraw.Draw(artwork)
    font = fit_title(lines, dimensions[0] - 100 if is_cover else 465, 77 if is_cover else 62)
    studio_font = ImageFont.truetype(str(FONT), 19 if is_cover else 16)
    x = 41
    y = 275 if is_cover else 65
    draw.rectangle((x, y - 14, x + 58, y - 10), fill=RED)
    for index, line in enumerate(lines):
        draw.text((x, y + index * (font.size + 1)), line, font=font, fill=CREAM, stroke_width=1, stroke_fill=(25, 13, 12))
    draw.text((x + 2, dimensions[1] - 44), "Bill Studio", font=studio_font, fill=CREAM)
    artwork.save(output, optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, default=ROOT / "qa_artifacts" / "raw_frames" / "p16")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()

    for lang, spec in KITS.items():
        folder = args.output / lang
        folder.mkdir(parents=True, exist_ok=True)
        write_art(args.source / "cover_art.png", folder / spec["cover"], spec["title"], COVER_SIZE, True)
        write_art(args.source / "banner_art.png", folder / spec["banner"], spec["title"], BANNER_SIZE, False)
        (folder / spec["description_file"]).write_text(dedent(spec["description"]).lstrip(), encoding="utf-8")
        (folder / spec["readme_file"]).write_text(dedent(spec["readme"]).lstrip(), encoding="utf-8")
        (folder / spec["css_file"]).write_text(CSS.lstrip(), encoding="utf-8")
        print(f"{lang}: {folder}")


if __name__ == "__main__":
    main()
