#!/usr/bin/env python3
"""Audit assets referenced in data/game_config.json and enforce the 12 MB budget."""

from __future__ import annotations

import argparse
import json
import sys
from collections import defaultdict
from pathlib import Path
from typing import Any, List, Optional, Tuple

MAX_BUDGET_BYTES = 12 * 1024 * 1024  # 12 MiB


def parse_args() -> argparse.Namespace:
    repo_root = Path(__file__).resolve().parent.parent
    parser = argparse.ArgumentParser(
        description="Check every asset path referenced in data/game_config.json and verify assets/ stays under 12 MB."
    )
    parser.add_argument(
        "--config",
        default=str(repo_root / "data" / "game_config.json"),
        help="Path to game_config.json",
    )
    parser.add_argument(
        "--root",
        default=str(repo_root),
        help="Project root corresponding to res://",
    )
    parser.add_argument(
        "--max-mb",
        type=float,
        default=12.0,
        help="Maximum allowed total size for assets/ in MB (default: 12.0 MiB)",
    )
    return parser.parse_args()


def collect_asset_refs(
    node: Any,
    json_path: str = "$",
    category: Optional[str] = None,
) -> List[Tuple[str, str, Optional[str]]]:
    """Recursively collect (json_path, res_path, item_category) for all res://assets/ strings."""
    refs: List[Tuple[str, str, Optional[str]]] = []
    if isinstance(node, dict):
        local_cat = node.get("category") if isinstance(node.get("category"), str) else category
        for key, value in node.items():
            child_path = f"{json_path}.{key}"
            if isinstance(value, str) and value.startswith("res://assets/"):
                refs.append((child_path, value, local_cat))
            else:
                refs.extend(collect_asset_refs(value, child_path, local_cat))
    elif isinstance(node, list):
        for idx, item in enumerate(node):
            refs.extend(collect_asset_refs(item, f"{json_path}[{idx}]", category))
    return refs


def fmt_size(num_bytes: int) -> str:
    mb = num_bytes / (1024.0 * 1024.0)
    if mb >= 1.0:
        return f"{mb:.2f} MB ({num_bytes:,} bytes)"
    kb = num_bytes / 1024.0
    return f"{kb:.1f} KB ({num_bytes:,} bytes)"


def main() -> int:
    args = parse_args()
    root = Path(args.root).resolve()
    config_path = Path(args.config).resolve()
    assets_dir = root / "assets"
    max_bytes = int(round(args.max_mb * 1024 * 1024))

    if not config_path.is_file():
        print(f"Error: config file not found: {config_path}", file=sys.stderr)
        return 2

    with config_path.open("r", encoding="utf-8") as f:
        config = json.load(f)

    refs = collect_asset_refs(config)
    missing: List[Tuple[str, str, Optional[str]]] = []
    present_count = 0

    for json_path, res_path, category in refs:
        rel = res_path[len("res://") :]
        disk_path = root / rel
        if disk_path.is_file():
            present_count += 1
        else:
            missing.append((json_path, res_path, category))

    # Measure total assets/ size on disk
    total_bytes = 0
    non_import_bytes = 0
    folder_bytes: dict[str, int] = defaultdict(int)
    file_count = 0

    if assets_dir.is_dir():
        for p in sorted(assets_dir.rglob("*")):
            if not p.is_file():
                continue
            sz = p.stat().st_size
            total_bytes += sz
            file_count += 1
            if p.suffix != ".import":
                non_import_bytes += sz
            rel_parts = p.relative_to(assets_dir).parts
            top_bucket = rel_parts[0] if len(rel_parts) > 1 else "(root)"
            folder_bytes[top_bucket] += sz

    print("=== 2499 Asset Audit ===")
    print(f"Config: {config_path}")
    print(f"Referenced assets in config: {len(refs)} (present: {present_count}, missing: {len(missing)})")

    if missing:
        print("\nMissing files:")
        for json_path, res_path, category in missing:
            note = ""
            if res_path.startswith("res://assets/equip/") and category:
                filename = Path(res_path).name
                alt_rel = f"assets/items/{category}/{filename}"
                if (root / alt_rel).is_file():
                    note = f" [NOTE: exists at res://{alt_rel}]"
            print(f"  - MISSING: {res_path} ({json_path}){note}")

    print(f"\nAssets folder: {assets_dir}")
    print(f"Files: {file_count}")
    for bucket, b_size in sorted(folder_bytes.items()):
        print(f"  {bucket + '/':<16} {fmt_size(b_size)}")

    print(f"Total size: {fmt_size(total_bytes)} / {args.max_mb:.2f} MB budget")
    if non_import_bytes != total_bytes:
        print(f"Excluding .import: {fmt_size(non_import_bytes)}")

    over_budget = total_bytes > max_bytes
    if over_budget:
        print(f"\nFAIL: assets/ exceeds {args.max_mb:.2f} MB budget!")
    else:
        remaining = max_bytes - total_bytes
        print(f"\nSIZE OK: {fmt_size(remaining)} remaining under {args.max_mb:.2f} MB budget.")

    # Inform about equip/ vs items/<category>/ mismatch if present in missing refs
    equip_missing = [r for _, r, c in missing if r.startswith("res://assets/equip/") and c]
    if equip_missing:
        print(
            f"\nNote: {len(equip_missing)} config icon_path entries still point to res://assets/equip/*.webp "
            f"(new Phase 2 folders are res://assets/items/{{weapon,amulet,drip,flex}}/)."
        )

    if missing or over_budget:
        return 1
    print("\nPASS: All referenced assets present and within budget.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
