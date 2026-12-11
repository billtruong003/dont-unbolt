"""Generate PSX-matched English (_EN.png) textures for all 3D props with baked Vietnamese text."""
from pathlib import Path
import random
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(r"D:\Project\ToaDoAm")


def load_font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    candidates = [
        r"C:\Windows\Fonts\arialbd.ttf" if bold else r"C:\Windows\Fonts\arial.ttf",
        r"C:\Windows\Fonts\consolab.ttf" if bold else r"C:\Windows\Fonts\consola.ttf",
    ]
    for path in candidates:
        if Path(path).exists():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def fill_with_sampled_paper(img: Image.Image, box: tuple[int, int, int, int], sample_xy: tuple[int, int], seed: int = 1) -> None:
    x0, y0, x1, y1 = box
    px = img.load()
    base = px[sample_xy[0], sample_xy[1]]
    rng = random.Random(seed)
    for y in range(y0, y1):
        for x in range(x0, x1):
            d = rng.randint(-6, 6)
            px[x, y] = (
                max(0, min(255, base[0] + d)),
                max(0, min(255, base[1] + d)),
                max(0, min(255, base[2] + d)),
            )


def paste_rotated_text(
    img: Image.Image,
    box: tuple[int, int, int, int],
    angle: int,
    lines: list[tuple[str, int, bool, tuple[int, int, int]]],
    sample_xy: tuple[int, int],
    seed: int = 7,
) -> None:
    fill_with_sampled_paper(img, box, sample_xy, seed)
    x0, y0, x1, y1 = box
    bw, bh = x1 - x0, y1 - y0
    # Draw upright in swapped dims if 90/270, then rotate
    cw, ch = (bh, bw) if angle in (90, 270, -90) else (bw, bh)
    layer = Image.new("RGBA", (cw, ch), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    total_h = sum(sz + 3 for _, sz, _, _ in lines)
    cy = max(2, (ch - total_h) // 2)
    for text, sz, bold, col in lines:
        font = load_font(sz, bold)
        bbox = draw.textbbox((0, 0), text, font=font)
        tw = bbox[2] - bbox[0]
        cx = max(2, (cw - tw) // 2)
        draw.text((cx, cy), text, font=font, fill=col + (235,))
        cy += sz + 3
    if angle != 0:
        layer = layer.rotate(angle, expand=True, resample=Image.NEAREST)
    layer = layer.resize((bw, bh), Image.NEAREST)
    img.paste(layer, (x0, y0), layer)


def build_all() -> list[tuple[str, Path, Path]]:
    ev_dir = ROOT / "assets/models_v4/props/evidence"
    sr_dir = ROOT / "assets/models_v4/props/saferoom"
    tx_dir = ROOT / "assets/models_v4/textures"
    results: list[tuple[str, Path, Path]] = []

    # 1. EV_04 Cassette (192x192, text rotated +90 deg CCW -> upright reading bottom-to-top)
    src = ev_dir / "EV_04_CassetteTape_EV_04_CassetteTape_BAKED_PSX.png"
    dst = src.with_name(src.stem + "_EN.png")
    im = Image.open(src).convert("RGB")
    paste_rotated_text(im, (6, 10, 25, 182), 90, [("TDK D60 * SIDE A", 12, True, (240, 232, 215))], (14, 16), 41)
    paste_rotated_text(
        im,
        (26, 10, 68, 182),
        90,
        [("B1 BASEMENT - NOV 13", 12, True, (42, 42, 48)), ("(DO NOT LISTEN ALONE)", 10, False, (95, 55, 45))],
        (45, 22),
        42,
    )
    im.save(dst)
    results.append(("EV_04", src, dst))

    # 2. EV_05 Cement Invoice (192x192, upside down 180 deg)
    src = ev_dir / "EV_05_CementInvoice_EV_05_CementInvoice_BAKED_PSX.png"
    dst = src.with_name(src.stem + "_EN.png")
    im = Image.open(src).convert("RGB")
    paste_rotated_text(
        im,
        (12, 16, 152, 182),
        180,
        [
            ("RETAIL INVOICE", 14, True, (45, 45, 50)),
            ("HUNG PHAT SUPPLY - D5", 9, False, (70, 70, 75)),
            ("40 BAGS OF CEMENT", 13, True, (168, 42, 38)),
            ("Drop: B1 BASEMENT", 9, False, (50, 50, 55)),
            ("PAID IN FULL", 10, True, (168, 52, 46)),
        ],
        (24, 24),
        51,
    )
    im.save(dst)
    results.append(("EV_05", src, dst))

    # 3. EV_06 Temp Contract (192x192, upside down 180 deg)
    src = ev_dir / "EV_06_TempContract_EV_06_TempContract_BAKED_PSX.png"
    dst = src.with_name(src.stem + "_EN.png")
    im = Image.open(src).convert("RGB")
    paste_rotated_text(
        im,
        (10, 12, 148, 182),
        180,
        [
            ("TEMP CONTRACT", 11, True, (42, 40, 36)),
            ("Party A: Mgmt Office", 9, False, (55, 52, 48)),
            ("Party B: N. M. Tuan", 9, True, (42, 40, 36)),
            ("Post: B1 Night Guard", 9, False, (55, 52, 48)),
            ("Term: 3 Months (1997)", 9, False, (55, 52, 48)),
        ],
        (20, 20),
        61,
    )
    im.save(dst)
    results.append(("EV_06", src, dst))

    # 4. EV_07 Coax Diagram (192x192, rotated +90 deg CCW)
    src = ev_dir / "EV_07_CoaxDiagram_EV_07_CoaxDiagram_BAKED_PSX.png"
    dst = src.with_name(src.stem + "_EN.png")
    im = Image.open(src).convert("RGB")
    paste_rotated_text(im, (4, 8, 22, 184), 90, [("BASEMENT CCTV COAXIAL DIAGRAM", 10, True, (45, 48, 52))], (12, 18), 71)
    im.save(dst)
    results.append(("EV_07", src, dst))

    # 5. EV_08 Hush Envelope (192x192, rotated +90 deg CCW)
    src = ev_dir / "EV_08_HushEnvelope_EV_08_HushEnvelope_BAKED_PSX.png"
    dst = src.with_name(src.stem + "_EN.png")
    im = Image.open(src).convert("RGB")
    paste_rotated_text(
        im,
        (26, 22, 74, 170),
        90,
        [("NIGHT ALLOWANCE", 13, True, (48, 34, 22)), ("(CONFIDENTIAL)", 10, True, (150, 36, 32))],
        (36, 36),
        81,
    )
    im.save(dst)
    results.append(("EV_08", src, dst))

    # 6. EV_09 Tuan Badge (192x192, upside down 180 deg)
    src = ev_dir / "EV_09_TuanBadge_EV_09_TuanBadge_BAKED_PSX.png"
    dst = src.with_name(src.stem + "_EN.png")
    im = Image.open(src).convert("RGB")
    paste_rotated_text(im, (14, 152, 140, 184), 180, [("SECURITY BADGE", 13, True, (238, 240, 244))], (24, 168), 91)
    paste_rotated_text(
        im,
        (12, 12, 142, 86),
        180,
        [("N.M. TUAN", 15, True, (34, 38, 46)), ("ID: BV-04 * B1 NIGHT", 10, True, (48, 66, 98))],
        (132, 74),
        92,
    )
    im.save(dst)
    results.append(("EV_09", src, dst))

    # 7. EV_11 Pill Tin (160x160, circular lid interior)
    src = ev_dir / "EV_11_PillTin_EV_11_PillTin_BAKED_PSX.png"
    dst = src.with_name(src.stem + "_EN.png")
    im = Image.open(src).convert("RGB")
    px = im.load()
    base = px[70, 56]
    rng = random.Random(111)
    for y in range(36, 128):
        for x in range(22, 118):
            if (x - 70) ** 2 + (y - 82) ** 2 <= 43 ** 2:
                d = rng.randint(-5, 5)
                px[x, y] = (max(0, min(255, base[0] + d)), max(0, min(255, base[1] + d)), max(0, min(255, base[2] + d)))
    paste_rotated_text(
        im,
        (40, 44, 100, 120),
        270,
        [("STAY AWAKE", 10, True, (165, 34, 30)), ("NIGHT * 1997", 8, True, (42, 42, 46))],
        (70, 56),
        112,
    )
    im.save(dst)
    results.append(("EV_11", src, dst))

    # 8. EV_12 Signed Flood Order (192x192, upside down 180 deg)
    src = ev_dir / "EV_12_SignedFloodOrder_EV_12_SignedFloodOrder_BAKED_PSX.png"
    dst = src.with_name(src.stem + "_EN.png")
    im = Image.open(src).convert("RGB")
    paste_rotated_text(im, (10, 154, 92, 184), 180, [("FLOOD ORDER", 9, True, (232, 224, 205))], (20, 168), 121)
    paste_rotated_text(im, (102, 154, 184, 184), 180, [("FLOOD ORDER", 9, True, (232, 224, 205))], (112, 168), 122)
    paste_rotated_text(im, (102, 128, 184, 150), 180, [("EMERGENCY LOG", 8, True, (152, 42, 36))], (144, 138), 123)
    im.save(dst)
    results.append(("EV_12", src, dst))

    # 9. H16 Evidence Shelf (512x512, rotated +90 deg CCW label on spine)
    src = sr_dir / "H16_EvidenceShelf_VN_H16_EvidenceShelf_BAKED_512.png"
    dst = src.with_name(src.stem + "_EN.png")
    im = Image.open(src).convert("RGB")
    paste_rotated_text(
        im,
        (150, 344, 180, 418),
        90,
        [("CASE FILES", 10, True, (36, 30, 24)), ("EVIDENCE", 8, False, (70, 56, 44))],
        (164, 360),
        161,
    )
    im.save(dst)
    results.append(("H16", src, dst))

    # 10. Atlas_02 SafeRoom Props (1024x1024: Rules Board + Calendar)
    src = tx_dir / "Atlas_02_SafeRoom_Props_PIXEL.png"
    dst = src.with_name(src.stem + "_EN.png")
    im = Image.open(src).convert("RGB")
    paste_rotated_text(im, (422, 286, 436, 352), 90, [("NIGHT RULES", 9, True, (226, 228, 212))], (428, 294), 201)
    paste_rotated_text(im, (438, 286, 488, 352), 90, [("CHECK TV", 8, False, (48, 48, 46)), ("KEEP INCENSE", 8, False, (48, 48, 46))], (455, 294), 202)
    paste_rotated_text(im, (682, 294, 712, 302), 180, [("FRIDAY", 8, True, (52, 46, 42))], (695, 297), 203)
    im.save(dst)
    results.append(("Atlas_02", src, dst))

    # 11. Atlas_03 Hallway Props (1024x1024: HV Sign + Breaker/Shrine labels)
    src = tx_dir / "Atlas_03_Hallway_DP_Props_PIXEL.png"
    dst = src.with_name(src.stem + "_EN.png")
    im = Image.open(src).convert("RGB")
    paste_rotated_text(im, (246, 134, 292, 144), 0, [("HIGH VOLTAGE", 8, True, (34, 28, 12))], (265, 138), 301)
    paste_rotated_text(im, (688, 222, 720, 256), 90, [("PEACE", 10, True, (200, 174, 88))], (704, 232), 302)
    im.save(dst)
    results.append(("Atlas_03", src, dst))

    return results


if __name__ == "__main__":
    out = build_all()
    print(f"GENERATED_EN_TEXTURES: {len(out)}")
    for tag, _s, d in out:
        print(f"  {tag}: {d.name}")
