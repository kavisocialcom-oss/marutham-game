#!/usr/bin/env python3
"""Convert Marutham Crops_Balance.csv into validated Godot data/crops.json."""
from __future__ import annotations
import argparse
import csv
import json
import sys
from pathlib import Path

REQUIRED_COLUMNS = (
    "id", "tanglish_name", "en_name", "tier", "unlock_act", "seed_cost_inr",
    "base_yield_inr", "growth_days", "max_regrows", "regrow_days",
    "water_need", "best_season", "thiruvizha_spike_mult", "mesh_path",
)
VALID_WATER_NEEDS = {"low", "low_med", "medium", "med_high", "high"}
VALID_SEASONS = {"kodai", "mazhai", "panikkaalam"}


def parse_int(row_num: int, field: str, raw: str, min_val: int = 0) -> int:
    try:
        value = int(float(raw.strip()))
    except (ValueError, AttributeError) as exc:
        raise ValueError(f"Row {row_num}: '{field}' must be an int (got {raw!r})") from exc
    if value < min_val:
        raise ValueError(f"Row {row_num}: '{field}' must be >= {min_val}")
    return value


def parse_float(row_num: int, field: str, raw: str, min_val: float = 0.0) -> float:
    try:
        value = float(raw.strip())
    except (ValueError, AttributeError) as exc:
        raise ValueError(f"Row {row_num}: '{field}' must be a float (got {raw!r})") from exc
    if value < min_val:
        raise ValueError(f"Row {row_num}: '{field}' must be >= {min_val}")
    return value


def load_existing_tamil_slots(out_path: Path) -> dict[str, str]:
    if not out_path.exists():
        return {}
    try:
        data = json.loads(out_path.read_text(encoding="utf-8"))
        slots: dict[str, str] = {}
        for crop in data.get("crops", []):
            cid = str(crop.get("id", "")).strip()
            ta = str(crop.get("name", {}).get("ta_unicode_slot", "")).strip()
            if cid and ta and ta != "paste_unicode_tamil_here":
                slots[cid] = ta
        return slots
    except (OSError, json.JSONDecodeError):
        return {}


def convert_csv_to_json(csv_path: Path, out_path: Path, strict: bool = False) -> int:
    if not csv_path.exists():
        print(f"ERROR: Missing CSV {csv_path}", file=sys.stderr)
        return 1
    preserved_ta = load_existing_tamil_slots(out_path)
    crops, seen_ids, warnings = [], set(), []
    with csv_path.open("r", encoding="utf-8-sig", newline="") as handle:
        reader = csv.DictReader(handle)
        if not reader.fieldnames:
            print("ERROR: Empty CSV", file=sys.stderr)
            return 1
        missing = [c for c in REQUIRED_COLUMNS if c not in [h.strip() for h in reader.fieldnames if h]]
        if missing:
            print(f"ERROR: Missing columns: {', '.join(missing)}", file=sys.stderr)
            return 1
        for rnum, row in enumerate(reader, start=2):
            if not any((v or "").strip() for v in row.values()):
                continue
            cid = row["id"].strip().lower()
            if not cid or cid in seen_ids:
                raise ValueError(f"Row {rnum}: empty/duplicate id '{cid}'")
            seen_ids.add(cid)
            seed_cost = parse_int(rnum, "seed_cost_inr", row["seed_cost_inr"], 0)
            base_yield = parse_int(rnum, "base_yield_inr", row["base_yield_inr"], 1)
            max_regrows = parse_int(rnum, "max_regrows", row["max_regrows"], 0)
            regrow_days = parse_int(rnum, "regrow_days", row["regrow_days"], 0)
            if max_regrows > 0 and regrow_days <= 0:
                raise ValueError(f"Row {rnum} ({cid}): regrow_days must be > 0")
            water_need = row["water_need"].strip().lower()
            best_season = row["best_season"].strip().lower()
            if water_need not in VALID_WATER_NEEDS:
                raise ValueError(f"Row {rnum} ({cid}): invalid water_need '{water_need}'")
            if best_season not in VALID_SEASONS:
                raise ValueError(f"Row {rnum} ({cid}): invalid best_season '{best_season}'")
            if base_yield * (1 + max_regrows) <= seed_cost:
                warnings.append(f"Row {rnum} ({cid}): non-positive profit")
            ta_val = row.get("ta_unicode_slot", "").strip()
            if not ta_val or ta_val == "paste_unicode_tamil_here":
                ta_val = preserved_ta.get(cid, "paste_unicode_tamil_here")
            crops.append({
                "id": cid,
                "name": {
                    "tanglish": row["tanglish_name"].strip(),
                    "en": row["en_name"].strip(),
                    "ta_unicode_slot": ta_val,
                },
                "tier": parse_int(rnum, "tier", row["tier"], 1),
                "unlock_act": parse_int(rnum, "unlock_act", row["unlock_act"], 1),
                "seed_cost_inr": seed_cost,
                "base_yield_inr": base_yield,
                "growth_days": parse_int(rnum, "growth_days", row["growth_days"], 1),
                "max_regrows": max_regrows,
                "regrow_days": regrow_days,
                "water_need": water_need,
                "best_season": best_season,
                "thiruvizha_spike_mult": round(parse_float(rnum, "thiruvizha_spike_mult", row["thiruvizha_spike_mult"], 0.5), 2),
                "mesh_path": row["mesh_path"].strip(),
            })
    for w in warnings:
        print(f"WARNING: {w}", file=sys.stderr)
    if strict and warnings:
        return 2
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(
        json.dumps({"schema_version": "1.0", "currency": "INR", "crops": crops}, indent=2, ensure_ascii=False) + "\n",
        encoding="utf-8",
    )
    print(f"SUCCESS: Exported {len(crops)} crops -> {out_path}")
    return 0


def main() -> int:
    p = argparse.ArgumentParser()
    p.add_argument("--input", "-i", default="tools/crops_balance.csv")
    p.add_argument("--output", "-o", default="data/crops.json")
    p.add_argument("--strict", action="store_true")
    a = p.parse_args()
    return convert_csv_to_json(Path(a.input), Path(a.output), a.strict)


if __name__ == "__main__":
    raise SystemExit(main())
