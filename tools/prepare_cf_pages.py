#!/usr/bin/env python3
"""Prepare a Godot 4 Web export directory for Cloudflare Pages (<= 25 MiB/file).

Cloudflare Pages enforces a strict 25 MiB per-file limit on static assets.
Godot 4.8 release `index.wasm` is ~30.5 MiB raw, so this script:
1. Copies the Godot export directory into the target output directory.
2. Gzip-compresses `index.wasm` -> `index.wasm.gz` (~9.1 MiB) and removes raw `index.wasm`.
3. Activates the opt-in DecompressionStream loader shim in `index.html`.
4. Updates `index.service.worker.js` to cache `index.wasm.gz` instead of `index.wasm`.
5. Copies `cloudflare/_headers` into the output directory (no `_redirects` loop rule;
   Cloudflare Pages handles SPA fallback natively when no `404.html` exists).
6. Fails loudly if any single file in the output directory exceeds 25 MiB.
"""

from __future__ import annotations

import argparse
import gzip
import json
import shutil
import sys
from pathlib import Path

CF_MAX_FILE_BYTES = 25 * 1024 * 1024  # 25 MiB Cloudflare Pages hard limit
SHIM_MARKER = "/*__CF_WASM_GZ_CONFIG__*/null"


def parse_args() -> argparse.Namespace:
    repo_root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(
        description="Package a Godot 4 Web export for Cloudflare Pages."
    )
    parser.add_argument(
        "src",
        nargs="?",
        default=str(repo_root / "build" / "web"),
        help="Source Godot Web export directory (default: build/web)",
    )
    parser.add_argument(
        "dst",
        nargs="?",
        default=str(repo_root / "build" / "cf-pages"),
        help="Destination Cloudflare Pages directory (default: build/cf-pages)",
    )
    parser.add_argument(
        "--headers",
        default=str(repo_root / "cloudflare" / "_headers"),
        help="Path to Cloudflare Pages _headers template",
    )
    parser.add_argument(
        "--force-gz",
        action="store_true",
        help="Always gzip index.wasm even if already under 25 MiB (recommended for faster Telegram loading)",
    )
    return parser.parse_args()


def compress_file_gzip(src: Path, dst: Path) -> int:
    with src.open("rb") as f_in, dst.open("wb") as f_raw:
        with gzip.GzipFile(filename="", mode="wb", fileobj=f_raw, compresslevel=9, mtime=0) as gz:
            shutil.copyfileobj(f_in, gz, length=1024 * 1024)
    return dst.stat().st_size


def main() -> int:
    args = parse_args()
    src = Path(args.src).resolve()
    dst = Path(args.dst).resolve()
    headers_src = Path(args.headers).resolve()

    if not src.is_dir():
        print(f"Error: source directory not found: {src}", file=sys.stderr)
        return 2
    if src == dst:
        print("Error: source and destination must be different directories.", file=sys.stderr)
        return 2
    if not headers_src.is_file():
        print(f"Error: headers template not found: {headers_src}", file=sys.stderr)
        return 2

    if dst.exists():
        shutil.rmtree(dst)
    shutil.copytree(src, dst)

    wasm_path = dst / "index.wasm"
    index_html = dst / "index.html"
    sw_path = dst / "index.service.worker.js"

    if wasm_path.is_file():
        raw_size = wasm_path.stat().st_size
        should_gz = args.force_gz or raw_size >= CF_MAX_FILE_BYTES
        if should_gz:
            gz_path = dst / "index.wasm.gz"
            print(f"Compressing index.wasm ({raw_size / 1048576:.2f} MiB) -> index.wasm.gz ...")
            gz_size = compress_file_gzip(wasm_path, gz_path)
            wasm_path.unlink()
            print(f"Compressed: {gz_size / 1048576:.2f} MiB (saved {(1 - gz_size / raw_size) * 100:.1f}%)")

            if not index_html.is_file():
                print(f"Error: missing {index_html}", file=sys.stderr)
                return 2
            html_text = index_html.read_text(encoding="utf-8")
            if SHIM_MARKER not in html_text:
                print(
                    f"Error: marker '{SHIM_MARKER}' not found in {index_html}. "
                    "Make sure custom_shell.html includes the Cloudflare WASM gzip loader hook.",
                    file=sys.stderr,
                )
                return 2
            cfg_json = json.dumps({"url": "index.wasm.gz", "rawSize": raw_size})
            index_html.write_text(html_text.replace(SHIM_MARKER, cfg_json, 1), encoding="utf-8")

            if sw_path.is_file():
                sw_text = sw_path.read_text(encoding="utf-8")
                updated_sw = sw_text.replace('"index.wasm"', '"index.wasm.gz"')
                if updated_sw != sw_text:
                    sw_path.write_text(updated_sw, encoding="utf-8")
                    print("Updated index.service.worker.js cache list: index.wasm -> index.wasm.gz")
                else:
                    print("Warning: 'index.wasm' not found in index.service.worker.js", file=sys.stderr)
        else:
            print(f"index.wasm is {raw_size / 1048576:.2f} MiB (< 25 MiB); leaving uncompressed.")

    # Copy Cloudflare Pages _headers
    shutil.copy2(headers_src, dst / "_headers")
    print(f"Copied _headers -> {dst / '_headers'}")

    # Verify Cloudflare Pages per-file limit
    oversized = []
    total_bytes = 0
    file_count = 0
    for p in sorted(dst.rglob("*")):
        if not p.is_file():
            continue
        sz = p.stat().st_size
        total_bytes += sz
        file_count += 1
        if sz > CF_MAX_FILE_BYTES:
            oversized.append((p.relative_to(dst), sz))

    print(f"\nCloudflare Pages package ready: {dst}")
    print(f"Files: {file_count}, Total size: {total_bytes / 1048576:.2f} MiB")

    if oversized:
        print("\nERROR: The following file(s) exceed Cloudflare Pages' 25 MiB per-file limit:", file=sys.stderr)
        for rel, sz in oversized:
            print(f"  - {rel}: {sz / 1048576:.2f} MiB ({sz:,} bytes)", file=sys.stderr)
        return 1

    print("PASS: Every file is under the 25 MiB Cloudflare Pages limit.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
