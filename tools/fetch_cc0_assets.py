#!/usr/bin/env python3
"""Fetch CC0 Quaternius skeletal human GLBs, nature/street GLBs, and Poly Haven 1k PBR textures."""
import json
import os
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CHAR_DIR = ROOT / "assets" / "models" / "char"
ENV_DIR = ROOT / "assets" / "models" / "env"
PBR_DIR = ROOT / "assets" / "textures" / "pbr"
for d in (CHAR_DIR, ENV_DIR, PBR_DIR):
    d.mkdir(parents=True, exist_ok=True)

HEADERS = {"User-Agent": "Mozilla/5.0 (BharatBusSimulator/2.0)"}

def fetch(url: str, timeout: int = 35) -> bytes:
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read()

def save(path: Path, data: bytes):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)

def download_quaternius():
    base = "https://raw.githubusercontent.com/trebeljahr/quaternius-showcase/main/public/glb"
    items = [
        ("modular_men/Casual.glb", CHAR_DIR / "pax_man_1.glb"),
        ("modular_men/Casual2.glb", CHAR_DIR / "pax_man_2.glb"),
        ("modular_men/Farmer.glb", CHAR_DIR / "pax_farmer.glb"),
        ("modular_men/Suit.glb", CHAR_DIR / "pax_suit.glb"),
        ("modular_women/Casual.glb", CHAR_DIR / "pax_woman_1.glb"),
        ("modular_women/Formal.glb", CHAR_DIR / "pax_woman_2.glb"),
        ("nature_pack/CommonTree_1.glb", ENV_DIR / "tree_neem_1.glb"),
        ("nature_pack/CommonTree_2.glb", ENV_DIR / "tree_neem_2.glb"),
        ("nature_pack/PalmTree_1.glb", ENV_DIR / "tree_palm_1.glb"),
        ("nature_pack/Bush_1.glb", ENV_DIR / "bush_1.glb"),
        ("street_pack/Streetlight_Double.glb", ENV_DIR / "streetlight_double.glb"),
    ]
    for rel, dst in items:
        if dst.exists() and dst.stat().st_size > 2000:
            print(f"[skip] {dst.name}")
            continue
        try:
            data = fetch(f"{base}/{rel}")
            save(dst, data)
            print(f"[ok] {dst.name} ({len(data)/1024:.1f} KB)")
        except Exception as e:
            print(f"[ERR] {rel}: {e}")

def download_polyhaven_pbr():
    # Fetch 1k JPG (smaller & mobile-friendly!) diffuse + normal + roughness
    sets = [
        ("asphalt_02", "pbr_asphalt"),
        ("concrete_floor_worn_001", "pbr_concrete"),
        ("gravel_road", "pbr_dirt"),
        ("grass_path_2", "pbr_grass"),
        ("large_sandstone_blocks_01", "pbr_sandstone"),
    ]
    for ph_id, out_name in sets:
        try:
            meta = json.loads(fetch(f"https://api.polyhaven.com/files/{ph_id}").decode("utf-8"))
            for slot, suf in [("Diffuse", "diff"), ("nor_gl", "nor"), ("Rough", "rough")]:
                dst = PBR_DIR / f"{out_name}_{suf}.jpg"
                if dst.exists() and dst.stat().st_size > 10000:
                    continue
                if slot in meta and "1k" in meta[slot] and "jpg" in meta[slot]["1k"]:
                    url = meta[slot]["1k"]["jpg"]["url"]
                    data = fetch(url)
                    save(dst, data)
                    print(f"[ok] {dst.name} ({len(data)/1024:.0f} KB)")
        except Exception as e:
            print(f"[ERR] {ph_id}: {e}")

if __name__ == "__main__":
    download_quaternius()
    download_polyhaven_pbr()
    print("=== CC0 Fetch Done ===")
