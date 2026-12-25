#!/usr/bin/env python3
"""Slice chroma-keyed sprite sheets into transparent WebP assets.

Pure Python + Pillow (no numpy dependency). Tuned for Retro Kunio-kun 2D
arcade chibi art with crisp bold black outlines and warm 1956 Bangkok colors
(sepia, crimson, gold, teal).
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path
from typing import Tuple

from PIL import Image


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Slice a grid sprite sheet, remove chroma-key background with anti-spill, and export transparent .webp files."
    )
    parser.add_argument("--input", required=True, help="Path to raw sprite sheet image (PNG/WEBP/etc.)")
    parser.add_argument("--cols", required=True, type=int, help="Number of columns in the sprite sheet grid")
    parser.add_argument("--rows", required=True, type=int, help="Number of rows in the sprite sheet grid")
    parser.add_argument("--size", required=True, type=int, help="Target square output size in pixels (e.g. 128)")
    parser.add_argument(
        "--bg-color",
        required=True,
        choices=("green", "magenta"),
        help="Chroma-key background color: green (#00FF00) or magenta (#FF00FF)",
    )
    parser.add_argument("--output-dir", required=True, help="Directory to write exported .webp assets")
    parser.add_argument(
        "--names",
        required=True,
        help="Comma-separated output basenames without extension (row-major order; empty entry skips cell)",
    )
    parser.add_argument(
        "--mode",
        choices=("center", "preserve_align"),
        default="center",
        help="'center' trims & centers each sprite; 'preserve_align' keeps cell alignment for heads/hairs",
    )
    parser.add_argument(
        "--padding",
        type=int,
        default=None,
        help="Padding in pixels around trimmed sprites in 'center' mode (default: ~4%% of --size, min 2)",
    )
    parser.add_argument(
        "--quality",
        type=int,
        default=85,
        help="WebP quality (default: 85)",
    )
    return parser.parse_args()


def _key_pixel_green(r: int, g: int, b: int, a: int) -> Tuple[int, int, int, int]:
    """Remove #00FF00-like green background while preserving teal, gold, sepia, crimson, and black outlines."""
    if a == 0:
        return (0, 0, 0, 0)

    max_other = r if r >= b else b
    excess = g - max_other

    # Soft alpha ramp tuned to catch slightly noisy/shadowed AI green backgrounds
    # without touching teal (where g ≈ b so excess is near 0).
    key_low = 32.0
    key_high = 72.0

    if excess >= key_high and g >= 60:
        return (0, 0, 0, 0)

    if excess > key_low and g >= 40:
        t = (excess - key_low) / (key_high - key_low)
        new_a = int(round(a * (1.0 - t)))
        if new_a <= 4:
            return (0, 0, 0, 0)
        # Anti-spill: clamp green down toward max(r, b)
        new_g = min(g, max_other)
        return (r, new_g, b, new_a)

    # Mild pre-despill for near-outline pixels with faint green cast
    if excess > 16 and g >= 35:
        strength = min(1.0, (excess - 16.0) / 16.0)
        new_g = int(round(g - excess * strength * 0.85))
        return (r, new_g, b, a)

    return (r, g, b, a)


def _key_pixel_magenta(r: int, g: int, b: int, a: int) -> Tuple[int, int, int, int]:
    """Remove #FF00FF-like magenta background while preserving crimson, gold, sepia, teal, and black outlines."""
    if a == 0:
        return (0, 0, 0, 0)

    min_rb = r if r <= b else b
    excess = min_rb - g

    key_low = 32.0
    key_high = 72.0

    if excess >= key_high and min_rb >= 60:
        return (0, 0, 0, 0)

    if excess > key_low and min_rb >= 40:
        t = (excess - key_low) / (key_high - key_low)
        new_a = int(round(a * (1.0 - t)))
        if new_a <= 4:
            return (0, 0, 0, 0)
        # Anti-spill: reduce both r and b toward g so purple/pink halo disappears
        cap = g + max(0, int(round((1.0 - t) * 8)))
        new_r = min(r, cap) if r > g else r
        new_b = min(b, cap) if b > g else b
        return (new_r, g, new_b, new_a)

    if excess > 16 and min_rb >= 35:
        strength = min(1.0, (excess - 16.0) / 16.0)
        new_r = int(round(r - excess * strength * 0.85))
        new_b = int(round(b - excess * strength * 0.85))
        return (new_r, g, new_b, a)

    return (r, g, b, a)


def _get_pixels(img: Image.Image):
    return img.get_flattened_data() if hasattr(img, "get_flattened_data") else img.getdata()


def _edge_despill(img: Image.Image, bg_color: str, passes: int = 2) -> Image.Image:
    """Suppress residual chroma spill on pixels touching transparent background."""
    w, h = img.size
    src = list(_get_pixels(img))

    for _ in range(passes):
        dst = list(src)
        changed = False
        for y in range(h):
            row_off = y * w
            y0 = y - 1 if y > 0 else 0
            y1 = y + 1 if y + 1 < h else h - 1
            for x in range(w):
                idx = row_off + x
                r, g, b, a = src[idx]
                if a == 0:
                    continue

                # Check 8-neighborhood for transparency (edge pixel)
                x0 = x - 1 if x > 0 else 0
                x1 = x + 1 if x + 1 < w else w - 1
                touches_transparent = False
                for ny in range(y0, y1 + 1):
                    n_off = ny * w
                    for nx in range(x0, x1 + 1):
                        if nx == x and ny == y:
                            continue
                        if src[n_off + nx][3] < 200:
                            touches_transparent = True
                            break
                    if touches_transparent:
                        break

                if not touches_transparent:
                    continue

                if bg_color == "green":
                    max_other = r if r >= b else b
                    if g > max_other:
                        new_g = max_other
                        if new_g != g:
                            dst[idx] = (r, new_g, b, a)
                            changed = True
                else:
                    min_rb = r if r <= b else b
                    if min_rb > g:
                        excess = min_rb - g
                        new_r = max(g, r - excess)
                        new_b = max(g, b - excess)
                        if new_r != r or new_b != b:
                            dst[idx] = (new_r, g, new_b, a)
                            changed = True

        src = dst
        if not changed:
            break

    out = Image.new("RGBA", (w, h))
    out.putdata(src)
    return out


def remove_chroma_key(img: Image.Image, bg_color: str) -> Image.Image:
    """Apply chroma-key transparency removal and multi-pass edge anti-spill."""
    rgba = img.convert("RGBA")
    key_fn = _key_pixel_green if bg_color == "green" else _key_pixel_magenta
    pixels = [key_fn(r, g, b, a) for r, g, b, a in _get_pixels(rgba)]
    keyed = Image.new("RGBA", rgba.size)
    keyed.putdata(pixels)
    return _edge_despill(keyed, bg_color, passes=2)


def _clear_rgb_where_transparent(img: Image.Image) -> Image.Image:
    """Zero RGB channels on fully transparent pixels to prevent WebP color bleed."""
    data = [(0, 0, 0, 0) if a == 0 else (r, g, b, a) for r, g, b, a in _get_pixels(img)]
    out = Image.new("RGBA", img.size)
    out.putdata(data)
    return out


def fit_cell(cell: Image.Image, size: int, mode: str, padding: int) -> Image.Image:
    """Resize/place a keyed cell into a square transparent canvas."""
    canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))

    if mode == "center":
        alpha_mask = cell.getchannel("A").point(lambda a: 255 if a > 12 else 0)
        bbox = alpha_mask.getbbox()
        if bbox is None:
            return canvas
        cropped = cell.crop(bbox)
        target_box = max(1, size - 2 * padding)
        cw, ch = cropped.size
        scale = min(target_box / cw, target_box / ch)
        nw = max(1, int(round(cw * scale)))
        nh = max(1, int(round(ch * scale)))
        resized = cropped.resize((nw, nh), Image.Resampling.LANCZOS)
        ox = (size - nw) // 2
        oy = (size - nh) // 2
        canvas.paste(resized, (ox, oy), resized)
    else:
        # preserve_align: never crop to tight bbox; scale the whole cell uniformly
        cw, ch = cell.size
        scale = min(size / cw, size / ch)
        nw = max(1, int(round(cw * scale)))
        nh = max(1, int(round(ch * scale)))
        resized = cell.resize((nw, nh), Image.Resampling.LANCZOS)
        ox = (size - nw) // 2
        oy = (size - nh) // 2
        canvas.paste(resized, (ox, oy), resized)

    return _clear_rgb_where_transparent(canvas)


def main() -> int:
    args = parse_args()

    if args.cols <= 0 or args.rows <= 0:
        print("Error: --cols and --rows must be positive integers.", file=sys.stderr)
        return 2
    if args.size <= 0:
        print("Error: --size must be a positive integer.", file=sys.stderr)
        return 2

    input_path = Path(args.input)
    if not input_path.is_file():
        print(f"Error: input file not found: {input_path}", file=sys.stderr)
        return 2

    raw_names = [n.strip() for n in args.names.split(",")]
    total_cells = args.cols * args.rows
    if len(raw_names) > total_cells:
        print(
            f"Error: got {len(raw_names)} names for a {args.cols}x{args.rows} grid ({total_cells} cells).",
            file=sys.stderr,
        )
        return 2
    if len(raw_names) < total_cells:
        print(
            f"Warning: got {len(raw_names)} names for {total_cells} grid cells; remaining cells will be ignored.",
            file=sys.stderr,
        )

    padding = args.padding if args.padding is not None else max(2, int(round(args.size * 0.04)))
    output_dir = Path(args.output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    sheet = Image.open(input_path).convert("RGBA")
    sheet_w, sheet_h = sheet.size

    exported = 0
    for idx, name in enumerate(raw_names):
        if not name:
            continue
        row = idx // args.cols
        col = idx % args.cols
        x0 = int(round(col * sheet_w / args.cols))
        x1 = int(round((col + 1) * sheet_w / args.cols))
        y0 = int(round(row * sheet_h / args.rows))
        y1 = int(round((row + 1) * sheet_h / args.rows))

        cell = sheet.crop((x0, y0, x1, y1))
        keyed = remove_chroma_key(cell, args.bg_color)
        final = fit_cell(keyed, args.size, args.mode, padding)

        out_path = output_dir / f"{name}.webp"
        final.save(out_path, format="WEBP", quality=args.quality, method=6)
        exported += 1
        kb = out_path.stat().st_size / 1024.0
        print(f"[{idx + 1}/{len(raw_names)}] Saved {out_path} ({args.size}x{args.size}, {kb:.1f} KB, mode={args.mode})")

    print(f"Done: exported {exported} WebP asset(s) to {output_dir}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
