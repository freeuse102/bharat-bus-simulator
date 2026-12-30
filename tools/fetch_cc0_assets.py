#!/usr/bin/env python3
"""
Fetch CC0 3D models (Poly Haven 1k glTF packed to .glb with size guard + Quaternius CC0 GLBs),
Poly Haven 1k PBR JPG texture sets (with Godot .import process/size_limit=512),
and Meta Open Sound (Oculus Audio Pack 1, CC BY 4.0) studio OGG Vorbis audio
for Bharat Bus Simulator v3.0 (Godot 4.7.2, Android Mobile optimized).
"""

import json
import os
import re
import struct
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MODELS_PH = ROOT / "assets" / "models" / "ph"
MODELS_CHAR = ROOT / "assets" / "models" / "char"
MODELS_ENV = ROOT / "assets" / "models" / "env"
MODELS_PROPS = ROOT / "assets" / "models" / "props"
PBR_DIR = ROOT / "assets" / "textures" / "pbr"
AUD_SFX = ROOT / "assets" / "audio" / "sfx"

for d in (MODELS_PH, MODELS_CHAR, MODELS_ENV, MODELS_PROPS, PBR_DIR, AUD_SFX):
    d.mkdir(parents=True, exist_ok=True)

HEADERS = {"User-Agent": "Mozilla/5.0 (compatible; BharatBusSimulator/3.0)"}
MAX_POLYHAVEN_BIN_BYTES = 2_000_000  # Skip heavy >2 MB meshes to keep Android APK & VRAM lean!


def fetch_bytes(url: str, timeout: int = 35) -> bytes:
    req = urllib.request.Request(url, headers=HEADERS)
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return r.read()


def fetch_json(url: str) -> dict:
    return json.loads(fetch_bytes(url).decode("utf-8"))


def save_file(path: Path, data: bytes) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)


def ensure_import_size_limit(tex_path: Path, limit: int = 512) -> None:
    """Enforce Godot .import process/size_limit=512 on Poly Haven textures for Android VRAM safety."""
    imp_path = Path(str(tex_path) + ".import")
    if not imp_path.exists():
        return
    txt = imp_path.read_text(encoding="utf-8")
    if "process/size_limit=" in txt:
        new_txt = re.sub(r"process/size_limit=\d+", f"process/size_limit={limit}", txt)
    else:
        new_txt = txt.rstrip() + f"\nprocess/size_limit={limit}\n"
    if new_txt != txt:
        imp_path.write_text(new_txt, encoding="utf-8")


def pack_gltf_to_glb(gltf_json: dict, files_map: dict, out_path: Path) -> int:
    """Spec-compliant pure-Python glTF 2.0 binary (.glb) packer."""
    bin_buf = bytearray()
    buffers = gltf_json.get("buffers", [])
    if not buffers:
        raise ValueError("No buffers in glTF")
    b0_uri = buffers[0].get("uri", "")
    if b0_uri not in files_map:
        bn = os.path.basename(b0_uri)
        match = next((v for k, v in files_map.items() if os.path.basename(k) == bn), None)
        if match is None:
            raise ValueError(f"Missing buffer uri: {b0_uri}")
        bin_buf.extend(match)
    else:
        bin_buf.extend(files_map[b0_uri])

    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)
    buffers[0].pop("uri", None)

    buffer_views = gltf_json.setdefault("bufferViews", [])
    for img in gltf_json.get("images", []):
        uri = img.get("uri")
        if not uri:
            continue
        blob = files_map.get(uri)
        if blob is None:
            bn = os.path.basename(uri)
            blob = next((v for k, v in files_map.items() if os.path.basename(k) == bn), None)
        if blob is None:
            raise ValueError(f"Missing image uri: {uri}")
        while len(bin_buf) % 4 != 0:
            bin_buf.append(0)
        offset = len(bin_buf)
        bin_buf.extend(blob)
        bv_idx = len(buffer_views)
        buffer_views.append({
            "buffer": 0,
            "byteOffset": offset,
            "byteLength": len(blob),
        })
        ext = os.path.splitext(uri)[1].lower()
        img["mimeType"] = "image/png" if ext == ".png" else "image/jpeg"
        img["bufferView"] = bv_idx
        img.pop("uri", None)

    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)
    buffers[0]["byteLength"] = len(bin_buf)

    json_bytes = json.dumps(gltf_json, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    header = struct.pack("<4sII", b"glTF", 2, total_len)
    j_hdr = struct.pack("<II", len(json_bytes), 0x4E4F534A)
    b_hdr = struct.pack("<II", len(bin_buf), 0x004E4942)
    glb = header + j_hdr + json_bytes + b_hdr + bytes(bin_buf)
    save_file(out_path, glb)
    return len(glb)


def download_polyhaven_models() -> list[str]:
    candidates = [
        ("Barrel_01", "barrel"),
        ("barrel_stove", "barrel_stove"),
        ("old_military_crate", "military_crate"),
        ("power_box_01", "power_box"),
        ("WoodenTable_01", "wooden_table"),
        ("Lantern_01", "lantern"),
        ("plastic_monobloc_chair_01", "plastic_chair"),
    ]
    fetched = []
    print("=== Downloading & packing Poly Haven CC0 1k models (.glb) ===")
    for ph_id, out_name in candidates:
        out_path = MODELS_PH / f"{out_name}.glb"
        if out_path.exists() and out_path.stat().st_size > 10_000:
            print(f"  [skip] ph/{out_name}.glb ({out_path.stat().st_size // 1024} KB)")
            fetched.append(f"ph/{out_name}.glb (Poly Haven: {ph_id})")
            continue
        try:
            meta = fetch_json(f"https://api.polyhaven.com/files/{ph_id}")
            if "gltf" not in meta or "1k" not in meta["gltf"]:
                print(f"  [skip] {ph_id}: no 1k glTF")
                continue
            g = meta["gltf"]["1k"]["gltf"]
            # Check .bin sizes first to avoid heavy multi-MB meshes on Android!
            bin_size = sum(
                info.get("size", 0)
                for uri, info in g.get("include", {}).items()
                if uri.lower().endswith(".bin")
            )
            if bin_size > MAX_POLYHAVEN_BIN_BYTES:
                print(f"  [skip-heavy] {ph_id}: bin={bin_size // 1024} KB > {MAX_POLYHAVEN_BIN_BYTES // 1024} KB")
                continue
            gltf_dict = fetch_json(g["url"])
            files_map = {}
            for rel_uri, info in g.get("include", {}).items():
                files_map[rel_uri] = fetch_bytes(info["url"], timeout=45)
            sz = pack_gltf_to_glb(gltf_dict, files_map, out_path)
            print(f"  [ok] ph/{out_name}.glb ({sz / 1024:.1f} KB, bin={bin_size // 1024} KB)")
            fetched.append(f"ph/{out_name}.glb (Poly Haven: {ph_id})")
        except Exception as e:
            print(f"  [ERR] {ph_id} -> {out_name}: {e}")
    return fetched


def download_quaternius_glbs() -> list[str]:
    base = "https://raw.githubusercontent.com/trebeljahr/quaternius-showcase/main/public/glb"
    items = [
        # Rigged skeletal characters (already present or fetched)
        ("modular_men/Casual.glb", CHAR_DIR := MODELS_CHAR, "pax_man_1.glb"),
        ("modular_men/Casual2.glb", MODELS_CHAR, "pax_man_2.glb"),
        ("modular_men/Farmer.glb", MODELS_CHAR, "pax_farmer.glb"),
        ("modular_men/Suit.glb", MODELS_CHAR, "pax_suit.glb"),
        ("modular_women/Casual.glb", MODELS_CHAR, "pax_woman_1.glb"),
        ("modular_women/Formal.glb", MODELS_CHAR, "pax_woman_2.glb"),
        # Trees & street fixtures
        ("nature_pack/CommonTree_1.glb", MODELS_ENV, "tree_neem_1.glb"),
        ("nature_pack/CommonTree_2.glb", MODELS_ENV, "tree_neem_2.glb"),
        ("nature_pack/PalmTree_1.glb", MODELS_ENV, "tree_palm_1.glb"),
        ("nature_pack/Bush_1.glb", MODELS_ENV, "bush_1.glb"),
        ("street_pack/Streetlight_Double.glb", MODELS_ENV, "streetlight_double.glb"),
        ("street_pack/Streetlight_Single.glb", MODELS_ENV, "streetlight_single.glb"),
        ("street_pack/Sign_Stop.glb", MODELS_ENV, "sign_stop.glb"),
        ("street_pack/Sign_NoParking.glb", MODELS_ENV, "sign_noparking.glb"),
        ("street_pack/TrafficLight.glb", MODELS_ENV, "traffic_light.glb"),
        # Lightweight Indian roadside / dhaba / pump / held passenger props
        ("survival_pack/GasCan.glb", MODELS_PROPS, "gas_can.glb"),
        ("survival_pack/PropaneTank.glb", MODELS_PROPS, "propane_tank.glb"),
        ("survival_pack/Trashcan.glb", MODELS_PROPS, "trashcan.glb"),
        ("survival_pack/Pot.glb", MODELS_PROPS, "pot.glb"),
        ("survival_pack/Backpack.glb", MODELS_PROPS, "backpack.glb"),
        ("survival_pack/WaterBottle_1.glb", MODELS_PROPS, "water_bottle.glb"),
        ("rpg_items_pack/Bag.glb", MODELS_PROPS, "bag.glb"),
        ("rpg_items_pack/Pouch.glb", MODELS_PROPS, "pouch.glb"),
    ]
    fetched = []
    print("=== Downloading Quaternius CC0 GLBs ===")
    for rel, dst_dir, name in items:
        dst = dst_dir / name
        if dst.exists() and dst.stat().st_size > 2000:
            print(f"  [skip] {dst_dir.name}/{name} ({dst.stat().st_size // 1024} KB)")
            fetched.append(f"{dst_dir.name}/{name} (Quaternius: {rel})")
            continue
        try:
            data = fetch_bytes(f"{base}/{rel}", timeout=30)
            save_file(dst, data)
            print(f"  [ok] {dst_dir.name}/{name} ({len(data) / 1024:.1f} KB)")
            fetched.append(f"{dst_dir.name}/{name} (Quaternius: {rel})")
        except Exception as e:
            print(f"  [ERR] {rel}: {e}")
    return fetched


def download_polyhaven_pbr() -> list[str]:
    sets = [
        ("asphalt_02", "pbr_asphalt"),
        ("concrete_floor_damaged_01", "pbr_concrete"),
        ("gravel_road", "pbr_dirt"),
        ("grass_path_2", "pbr_grass"),
        ("large_sandstone_blocks_01", "pbr_sandstone"),
        ("damaged_plaster", "pbr_plaster"),
        ("red_brick", "pbr_brick"),
        ("dark_wooden_planks", "pbr_wood"),
        ("green_metal_rust", "pbr_metal_rust"),
        ("terracotta_floor_tiles", "pbr_tiles"),
    ]
    fetched = []
    print("=== Downloading Poly Haven CC0 1k PBR textures ===")
    for ph_id, out_name in sets:
        try:
            meta = fetch_json(f"https://api.polyhaven.com/files/{ph_id}")
            ok_any = False
            for slot, suf in [("Diffuse", "diff"), ("nor_gl", "nor"), ("Rough", "rough")]:
                dst = PBR_DIR / f"{out_name}_{suf}.jpg"
                if dst.exists() and dst.stat().st_size > 8000:
                    ensure_import_size_limit(dst, 512)
                    ok_any = True
                    continue
                if slot in meta and "1k" in meta[slot] and "jpg" in meta[slot]["1k"]:
                    url = meta[slot]["1k"]["jpg"]["url"]
                    data = fetch_bytes(url, timeout=35)
                    save_file(dst, data)
                    ensure_import_size_limit(dst, 512)
                    print(f"  [ok] {out_name}_{suf}.jpg ({len(data) // 1024} KB)")
                    ok_any = True
            if ok_any:
                fetched.append(f"{out_name} (Poly Haven: {ph_id})")
        except Exception as e:
            print(f"  [ERR] {ph_id}: {e}")
    # Also ensure ALL existing pbr_*.jpg.import files enforce process/size_limit=512
    for p in PBR_DIR.glob("*.jpg"):
        ensure_import_size_limit(p, 512)
    return fetched


def download_oculus_audio() -> list[str]:
    base = "https://raw.githubusercontent.com/facebookincubator/Meta-open-sound/main/corpora/oculus-audio-pack/ogg"
    sounds = [
        ("AMBForst_Night_LOOP_01.ogg", "amb_night.ogg"),
        ("RAINInt_ForestCabinRain_LOOP_01.ogg", "amb_rain.ogg"),
        ("AMBHome_RoomTone_LOOP_01.ogg", "amb_cabin.ogg"),
        ("VEHCar_CarStartRunStop_OS_01.ogg", "engine_start.ogg"),
        ("VEHCar_CarEngineHigh_LOOP_01.ogg", "engine_loop.ogg"),
        ("DOORWood_FrontDoorOpen_OS_01.ogg", "door_open.ogg"),
        ("DOORWood_FrontDoorClose_OS_01.ogg", "door_close.ogg"),
        ("MECHSwtch_SwitchSmallOn_OS_01.ogg", "switch_click.ogg"),
        ("FEETHmn_ShoeConcreteWalk_OS_01.ogg", "step_concrete_1.ogg"),
        ("FEETHmn_ShoeConcreteWalk_OS_02.ogg", "step_concrete_2.ogg"),
        ("FEETHmn_ShoeGrassWalk_OS_01.ogg", "step_grass_1.ogg"),
        ("FEETHmn_ShoeWoodWalk_OS_01.ogg", "step_wood_1.ogg"),
        ("FEETHmn_ShoeWoodWalk_OS_02.ogg", "step_wood_2.ogg"),
        ("METLImpt_MetalHitSurface_OS_01.ogg", "impact_metal.ogg"),
        ("FGHTImpt_PunchHardest_OS_01.ogg", "impact_heavy.ogg"),
        ("OBJKey_KeyDrop_OS_01.ogg", "coin_chime.ogg"),
        ("SWSH_Swoosh_OS_01.ogg", "air_whoosh.ogg"),
        ("MUSCStngr_VictoryOrchestral_OS_01.ogg", "trip_victory.ogg"),
    ]
    fetched = []
    print("=== Downloading Oculus Audio Pack 1 OGG studio audio (CC BY 4.0) ===")
    for src, dst in sounds:
        p = AUD_SFX / dst
        if p.exists() and p.stat().st_size > 500:
            print(f"  [skip] sfx/{dst}")
            fetched.append((src, dst))
            continue
        try:
            data = fetch_bytes(f"{base}/{src}", timeout=25)
            save_file(p, data)
            print(f"  [ok] sfx/{dst} ({len(data) / 1024:.1f} KB)")
            fetched.append((src, dst))
        except Exception as e:
            print(f"  [ERR] {src}: {e}")
    return fetched


def write_credits(ph_models: list[str], qt_models: list[str], pbr_sets: list[str], audio_list: list[str]) -> None:
    credits_md = ROOT / "assets" / "models" / "CREDITS.md"
    lines = [
        "# 3D Model & PBR Texture Credits (CC0)",
        "",
        "All 3D models and PBR textures in **Bharat Bus Simulator** are sourced from public-domain **CC0 1.0** libraries:",
        "",
        "## Vehicles & Roadside Buildings (CC0 1.0)",
        "- **Source:** [mint.gg / mintdotgg/free-3d-models](https://github.com/mintdotgg/free-3d-models)",
        "- Assets: `auto_indian.glb`, `bike_sport.glb`, `bus_state.glb`, `bus_intercity.glb`, `bus_tourist.glb`, `bus_tour.glb`, `car_classic_indian.glb`, `car_sedan.glb`, `car_suv.glb`, `truck_indian.glb`, `truck_cargo.glb`, `tea_stall.glb`, `shop_kirana.glb`.",
        "",
        "## Poly Haven Props & 1k PBR Surfaces (CC0 1.0)",
        "- **Source:** [Poly Haven](https://polyhaven.com/)",
        "### Hero Props (`.glb`, packed from 1k glTF)",
    ]
    for item in ph_models:
        lines.append(f"- `{item}`")
    lines.append("")
    lines.append("### 1k Scanned PBR Texture Sets (Godot `process/size_limit=512` for Android)")
    for item in pbr_sets:
        lines.append(f"- `{item}`")
    lines.append("")
    lines.append("## Quaternius Characters, Nature, Street & Props (CC0 1.0)")
    lines.append("- **Source:** [Quaternius](https://quaternius.com/) via `trebeljahr/quaternius-showcase`")
    for item in qt_models:
        lines.append(f"- `{item}`")
    credits_md.write_text("\n".join(lines) + "\n", encoding="utf-8")

    attr_md = ROOT / "assets" / "audio" / "ATTRIBUTION.md"
    alines = [
        "# Studio Audio Attribution",
        "",
        "## Oculus Audio Pack 1 (CC BY 4.0)",
        "- **Source:** [facebookincubator/Meta-open-sound](https://github.com/facebookincubator/Meta-open-sound)",
        "- **License:** Creative Commons Attribution 4.0 International (CC BY 4.0) — Meta / Oculus.",
        "- Compressed OGG Vorbis files used for ambience beds, rain, footsteps, impacts, engine loops, switches, doors, and victory cues:",
    ]
    for src, dst in audio_list:
        alines.append(f"- `sfx/{dst}` ← `{src}`")
    alines.extend([
        "",
        "## Authentic Indian Highway Horns & Pneumatic SFX",
        "- `horn_indian.wav`, `horn_musical.wav`, `horn_traffic.wav`, `air_brake.wav`, `door_pneumatic.wav` generated in-repo via `tools/upgrade_indian_audio.py` (CC0).",
    ])
    attr_md.write_text("\n".join(alines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    ph_m = download_polyhaven_models()
    qt_m = download_quaternius_glbs()
    pbr = download_polyhaven_pbr()
    aud = download_oculus_audio()
    write_credits(ph_m, qt_m, pbr, aud)
    print("=== CC0 & Studio Audio Fetch Complete ===")
