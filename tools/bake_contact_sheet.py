"""Bake a labeled Contact Sheet PNG or 12-frame Filmstrip PNG from captured frames."""
import argparse
import glob
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFont


def load_font(size: int = 16):
    try:
        return ImageFont.truetype("arial.ttf", size)
    except Exception:
        return ImageFont.load_default()


def bake_grid(image_paths, labels, out_path: str, cols: int = 3, cell_w: int = 426, cell_h: int = 240):
    if not image_paths:
        raise RuntimeError("No images found to bake!")
    rows = math.ceil(len(image_paths) / cols)
    header_h = 28
    pad = 8
    sheet_w = cols * cell_w + (cols + 1) * pad
    sheet_h = rows * (cell_h + header_h) + (rows + 1) * pad
    sheet = Image.new("RGB", (sheet_w, sheet_h), (16, 18, 22))
    draw = ImageDraw.Draw(sheet)
    font = load_font(15)

    for idx, img_path in enumerate(image_paths):
        r = idx // cols
        c = idx % cols
        x0 = pad + c * (cell_w + pad)
        y0 = pad + r * (cell_h + header_h + pad)
        label = labels[idx] if idx < len(labels) else os.path.basename(img_path)
        draw.rectangle([x0, y0, x0 + cell_w, y0 + header_h], fill=(32, 36, 44))
        draw.text((x0 + 8, y0 + 6), label, fill=(235, 240, 245), font=font)
        with Image.open(img_path) as im:
            resized = im.convert("RGB").resize((cell_w, cell_h), Image.Resampling.NEAREST)
            sheet.paste(resized, (x0, y0 + header_h))

    os.makedirs(os.path.dirname(os.path.abspath(out_path)), exist_ok=True)
    sheet.save(out_path)
    print(f"CONTACT_SHEET_SAVED: {out_path} ({len(image_paths)} frames)")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--input-dir", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--cols", type=int, default=3)
    parser.add_argument("--filmstrip", type=int, default=0, help="Pick N evenly spaced frames")
    parser.add_argument("--labels", default="", help="Comma-separated labels")
    args = parser.parse_args()

    files = sorted(glob.glob(os.path.join(args.input_dir, "*.png")))
    if args.filmstrip > 0 and len(files) > args.filmstrip:
        step = (len(files) - 1) / max(1, args.filmstrip - 1)
        files = [files[round(i * step)] for i in range(args.filmstrip)]
    labels = [s.strip() for s in args.labels.split(",") if s.strip()] if args.labels else []
    bake_grid(files, labels, args.out, cols=args.cols)


if __name__ == "__main__":
    main()
