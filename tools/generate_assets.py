#!/usr/bin/env python3
"""Generate procedural Indian textures (PNG) and audio (WAV) for Bharat Bus Simulator."""
import math
import os
import random
import struct
import wave
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
TEX_DIR = ROOT / "assets" / "textures"
AUD_DIR = ROOT / "assets" / "audio"
TEX_DIR.mkdir(parents=True, exist_ok=True)
AUD_DIR.mkdir(parents=True, exist_ok=True)

rng = random.Random(42)


def get_font(size: int, bold: bool = True):
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
        "/usr/share/fonts/truetype/freefont/FreeSansBold.ttf" if bold else "/usr/share/fonts/truetype/freefont/FreeSans.ttf",
    ]
    for p in candidates:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def add_noise(img: Image.Image, strength: int = 10) -> Image.Image:
    w, h = img.size
    px = img.load()
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y][:3]
            d = rng.randint(-strength, strength)
            nr = max(0, min(255, r + d))
            ng = max(0, min(255, g + d))
            nb = max(0, min(255, b + d))
            if img.mode == "RGBA":
                px[x, y] = (nr, ng, nb, px[x, y][3])
            else:
                px[x, y] = (nr, ng, nb)
    return img


def make_centered_text(draw: ImageDraw.ImageDraw, box, text, font, fill, stroke_fill=None, stroke_width=0):
    x0, y0, x1, y1 = box
    bb = draw.textbbox((0, 0), text, font=font, stroke_width=stroke_width)
    tw, th = bb[2] - bb[0], bb[3] - bb[1]
    tx = x0 + (x1 - x0 - tw) / 2 - bb[0]
    ty = y0 + (y1 - y0 - th) / 2 - bb[1]
    draw.text((tx, ty), text, font=font, fill=fill, stroke_fill=stroke_fill, stroke_width=stroke_width)


def gen_asphalt():
    w, h = 512, 512
    img = Image.new("RGB", (w, h), (48, 50, 54))
    draw = ImageDraw.Draw(img)
    # Subtle wear streaks along Z (vertical)
    for x in range(0, w, 4):
        shade = 46 + int(6 * math.sin(x * 0.08))
        draw.line([(x, 0), (x, h)], fill=(shade, shade + 1, shade + 4), width=4)
    # Tyre tracks
    for cx in [140, 370]:
        for dx in range(-28, 29, 2):
            alpha = max(0, 1 - abs(dx) / 30)
            c = int(42 - 9 * alpha)
            draw.line([(cx + dx, 0), (cx + dx, h)], fill=(c, c + 1, c + 3), width=2)
    add_noise(img, 12)
    img.save(TEX_DIR / "asphalt.png")


def gen_highway_surface():
    """Single tileable 2-lane carriageway texture with crisp Indian lane markings."""
    w, h = 512, 512
    img = Image.new("RGB", (w, h), (49, 51, 56))
    draw = ImageDraw.Draw(img)
    for x in range(w):
        dist_edge = min(x, w - x)
        if dist_edge < 18:
            c = 62
        else:
            c = 48 + (hash(x) % 5)
        draw.line([(x, 0), (x, h)], fill=(c, c + 1, c + 4))
    # Subtle tyre polish on 2 lanes
    for cx in [128, 384]:
        for dx in [-42, 42]:
            draw.rectangle([cx + dx - 16, 0, cx + dx + 16, h], fill=(39, 41, 45))
    # Edge solid white lines
    draw.rectangle([16, 0, 28, h], fill=(235, 232, 220))
    draw.rectangle([w - 28, 0, w - 16, h], fill=(235, 232, 220))
    # Center dashed white line
    for y in range(20, h, 128):
        draw.rectangle([w // 2 - 5, y, w // 2 + 5, y + 64], fill=(242, 238, 225))
    add_noise(img, 7)
    img.save(TEX_DIR / "highway_lanes.png")


def gen_concrete_and_ground():
    # Concrete plaza
    img = Image.new("RGB", (256, 256), (176, 170, 160))
    draw = ImageDraw.Draw(img)
    for i in range(0, 256, 64):
        draw.line([(i, 0), (i, 256)], fill=(142, 136, 126), width=2)
        draw.line([(0, i), (256, i)], fill=(142, 136, 126), width=2)
    add_noise(img, 9)
    img.save(TEX_DIR / "concrete.png")

    # Jaipur sandstone paving
    img = Image.new("RGB", (256, 256), (204, 140, 112))
    draw = ImageDraw.Draw(img)
    for y in range(0, 256, 32):
        off = 32 if (y // 32) % 2 else 0
        for x in range(-32, 256, 64):
            tint = rng.randint(-12, 12)
            draw.rectangle([x + off + 1, y + 1, x + off + 62, y + 30], fill=(206 + tint, 136 + tint // 2, 108 + tint // 2))
    add_noise(img, 7)
    img.save(TEX_DIR / "sandstone_pink.png")

    # Grass/farmland terrain
    img = Image.new("RGB", (256, 256), (92, 118, 56))
    draw = ImageDraw.Draw(img)
    for _ in range(180):
        x, y = rng.randint(0, 255), rng.randint(0, 255)
        r = rng.randint(6, 22)
        c = rng.choice([(82, 108, 48), (108, 128, 60), (118, 124, 58), (74, 98, 42)])
        draw.ellipse([x - r, y - r, x + r, y + r], fill=c)
    add_noise(img, 8)
    img.save(TEX_DIR / "grass_india.png")

    # Dirt / gravel shoulder
    img = Image.new("RGB", (256, 256), (146, 122, 92))
    add_noise(img, 14)
    img.save(TEX_DIR / "dirt_shoulder.png")


def gen_kerb_stripe():
    img = Image.new("RGB", (256, 64), (240, 195, 25))
    draw = ImageDraw.Draw(img)
    for x in range(0, 256, 64):
        draw.rectangle([x, 0, x + 31, 64], fill=(26, 26, 28))
    add_noise(img, 6)
    img.save(TEX_DIR / "kerb_yellow_black.png")


def gen_sarkari_side():
    """Classic UP/HR Roadways side livery texture."""
    w, h = 1024, 384
    img = Image.new("RGB", (w, h), (244, 232, 186))  # Iconic cream-yellow
    draw = ImageDraw.Draw(img)
    # Upper navy stripe
    draw.rectangle([0, 0, w, 46], fill=(21, 56, 118))
    # Lower saffron-red classic skirt
    draw.rectangle([0, 240, w, 266], fill=(208, 48, 36))
    draw.rectangle([0, 266, w, 290], fill=(242, 132, 24))
    draw.rectangle([0, 290, w, h], fill=(182, 34, 28))
    # Decorative diagonal speed stripes near rear
    draw.polygon([(700, 240), (770, 240), (880, 384), (800, 384)], fill=(21, 56, 118))
    draw.polygon([(790, 240), (835, 240), (945, 384), (898, 384)], fill=(244, 232, 186))
    # Text markings
    f_big = get_font(42, True)
    f_sm = get_font(26, True)
    f_tiny = get_font(18, True)
    make_centered_text(draw, (140, 184, 700, 236), "BHARAT ROADWAYS", f_big, (21, 56, 118), (255, 255, 255), 2)
    make_centered_text(draw, (140, 295, 720, 340), "JANRATH EXPRESS • SARKARI SEVA", f_sm, (255, 242, 195))
    draw.text((40, 346), "UP 32 AB 4721", font=f_tiny, fill=(255, 235, 190))
    draw.text((835, 200), "LKO - JPR", font=f_tiny, fill=(21, 56, 118))
    # Panel seams
    for x in range(128, w, 128):
        draw.line([(x, 48), (x, 380)], fill=(190, 178, 140), width=2)
    # Trim rivets bar
    draw.rectangle([0, 236, w, 242], fill=(220, 224, 228))
    img.save(TEX_DIR / "livery_sarkari.png")


def gen_volvo_side():
    """Sleek modern Indian Volvo AC multi-axle livery."""
    w, h = 1024, 384
    img = Image.new("RGB", (w, h), (242, 246, 252))
    draw = ImageDraw.Draw(img)
    # Metallic deep navy swooshes
    draw.polygon([(0, 260), (w, 200), (w, h), (0, h)], fill=(14, 42, 92))
    draw.polygon([(0, 278), (w, 226), (w, 244), (0, 298)], fill=(0, 176, 214))
    draw.polygon([(0, 300), (w, 250), (w, 262), (0, 314)], fill=(235, 184, 62))
    # Top sleek black glass-band border
    draw.rectangle([0, 0, w, 34], fill=(22, 34, 58))
    # Gold swoosh accent near nose
    draw.polygon([(80, 190), (260, 172), (240, 210), (50, 232)], fill=(0, 176, 214))
    f_big = get_font(44, True)
    f_sm = get_font(24, True)
    f_tiny = get_font(18, True)
    make_centered_text(draw, (220, 274, 860, 330), "BHARAT VOLVO AC", f_big, (245, 250, 255))
    make_centered_text(draw, (260, 332, 820, 368), "ROYAL SLEEPER & SEATER • 9600", f_sm, (148, 228, 250))
    draw.text((40, 340), "RJ 14 PB 9600", font=f_tiny, fill=(235, 184, 62))
    img.save(TEX_DIR / "livery_volvo.png")


def gen_private_bus_side():
    """Colorful private deluxe tourist bus livery."""
    w, h = 1024, 384
    img = Image.new("RGB", (w, h), (196, 28, 52))
    draw = ImageDraw.Draw(img)
    draw.polygon([(0, 0), (w, 0), (w, 120), (0, 200)], fill=(252, 186, 24))
    draw.polygon([(0, 220), (w, 150), (w, 190), (0, 270)], fill=(255, 250, 235))
    draw.polygon([(0, 275), (w, 210), (w, h), (0, h)], fill=(120, 16, 48))
    f_big = get_font(44, True)
    make_centered_text(draw, (140, 230, 880, 315), "MAHALAXMI TRAVELS", f_big, (255, 230, 120), (60, 0, 20), 2)
    img.save(TEX_DIR / "livery_private.png")


def gen_truck_rear():
    """Iconic colorful Indian 'Horn OK Please' decorated truck back."""
    w, h = 512, 512
    img = Image.new("RGB", (w, h), (235, 178, 28))
    draw = ImageDraw.Draw(img)
    draw.rectangle([12, 12, w - 12, h - 12], outline=(180, 24, 24), width=18)
    draw.rectangle([34, 34, w - 34, h - 34], outline=(18, 92, 54), width=10)
    # Lotus/decorative corners
    for cx, cy in [(70, 70), (w - 70, 70), (70, h - 70), (w - 70, h - 70)]:
        draw.ellipse([cx - 26, cy - 26, cx + 26, cy + 26], fill=(210, 34, 38), outline=(255, 255, 255), width=3)
    draw.rectangle([48, 95, w - 48, 200], fill=(178, 22, 32))
    make_centered_text(draw, (50, 95, w - 50, 200), "HORN PLEASE", get_font(48, True), (255, 238, 120), (20, 10, 0), 3)
    draw.ellipse([w // 2 - 68, 214, w // 2 + 68, 338], fill=(20, 118, 62), outline=(255, 255, 255), width=6)
    make_centered_text(draw, (w // 2 - 60, 222, w // 2 + 60, 330), "OK", get_font(62, True), (255, 255, 255))
    draw.rectangle([48, 355, w - 48, 435], fill=(24, 62, 148))
    make_centered_text(draw, (50, 355, w - 50, 435), "ALL INDIA PERMIT", get_font(36, True), (255, 235, 160))
    draw.text((112, 444), "WAIT FOR SIDE • SHUBH LABH", font=get_font(20, True), fill=(160, 22, 22))
    img.save(TEX_DIR / "truck_horn_ok.png")


def gen_sign_board(filename, bg, border, lines, size=(768, 256), text_colors=None):
    w, h = size
    img = Image.new("RGB", (w, h), bg)
    draw = ImageDraw.Draw(img)
    if border:
        draw.rectangle([8, 8, w - 8, h - 8], outline=border, width=10)
    n = len(lines)
    band = (h - 32) / max(1, n)
    for i, (txt, fs) in enumerate(lines):
        col = text_colors[i] if text_colors else (255, 255, 255)
        y0 = 16 + int(i * band)
        y1 = 16 + int((i + 1) * band)
        make_centered_text(draw, (20, y0, w - 20, y1), txt, get_font(fs, True), col)
    img.save(TEX_DIR / filename)


def gen_petrol_textures():
    # IndianOil-inspired Orange / White / Oxford Blue ACP fascia
    w, h = 1024, 192
    img = Image.new("RGB", (w, h), (248, 249, 250))
    draw = ImageDraw.Draw(img)
    draw.rectangle([0, 0, w, 98], fill=(243, 112, 33))     # Vivid Tangelo Orange
    draw.rectangle([0, 98, w, 126], fill=(248, 249, 250))  # Crisp White band
    draw.rectangle([0, 126, w, h], fill=(0, 51, 141))      # Oxford Blue band
    # Circle emblem
    cx, cy = 112, 96
    draw.ellipse([cx - 64, cy - 64, cx + 64, cy + 64], fill=(248, 249, 250), outline=(0, 51, 141), width=8)
    draw.ellipse([cx - 46, cy - 46, cx + 46, cy + 46], fill=(243, 112, 33))
    draw.rectangle([cx - 50, cy - 12, cx + 50, cy + 12], fill=(0, 51, 141))
    make_centered_text(draw, (190, 8, w - 30, 92), "BHARAT INDIAN FUEL", get_font(60, True), (255, 255, 255))
    make_centered_text(draw, (190, 128, w - 30, 188), "DIESEL • PETROL • XP95 • FREE AIR", get_font(30, True), (255, 232, 165))
    img.save(TEX_DIR / "pump_fascia.png")

    # Monolith Price Board
    pw, ph = 320, 768
    p = Image.new("RGB", (pw, ph), (0, 51, 141))
    d = ImageDraw.Draw(p)
    d.rectangle([0, 0, pw, 160], fill=(243, 112, 33))
    make_centered_text(d, (10, 20, pw - 10, 100), "INDIAN", get_font(54, True), (255, 255, 255))
    make_centered_text(d, (10, 96, pw - 10, 148), "HIGHWAY FUEL", get_font(26, True), (255, 240, 190))
    rows = [("DIESEL", "90.50", (80, 255, 110)), ("PETROL", "96.20", (255, 215, 70)), ("XP95", "103.40", (255, 150, 70)), ("CNG", "76.00", (120, 220, 255))]
    for i, (label, price, col) in enumerate(rows):
        y = 195 + i * 130
        d.rectangle([20, y, pw - 20, y + 105], fill=(14, 24, 52), outline=(243, 112, 33), width=4)
        d.text((34, y + 14), label, font=get_font(26, True), fill=(240, 245, 255))
        d.text((34, y + 52), f"Rs {price}", font=get_font(36, True), fill=col)
    p.save(TEX_DIR / "pump_price_tower.png")


def gen_dhaba_textures():
    gen_sign_board(
        "sign_dhaba_main.png",
        (162, 24, 20),
        (252, 198, 42),
        [("SHREE JI HIGHWAY DHABA", 54), ("PURE VEG • TANDOORI ROTI • DAL MAKHANI • CHAI", 26)],
        size=(1024, 256),
        text_colors=[(255, 238, 120), (255, 255, 255)],
    )
    gen_sign_board(
        "sign_chai_tapri.png",
        (244, 154, 24),
        (92, 34, 12),
        [("GARAM CHAI TAPRI", 56), ("KULHAD CHAI ₹10 • SAMOSA • BUN MASKA", 28)],
        size=(768, 220),
        text_colors=[(70, 20, 8), (255, 255, 255)],
    )
    # Woven charpai rope texture
    img = Image.new("RGB", (256, 256), (178, 138, 84))
    draw = ImageDraw.Draw(img)
    for y in range(0, 256, 16):
        for x in range(0, 256, 16):
            c = (212, 174, 112) if ((x // 16 + y // 16) % 2 == 0) else (138, 96, 50)
            draw.rectangle([x + 1, y + 1, x + 14, y + 14], fill=c)
    add_noise(img, 8)
    img.save(TEX_DIR / "charpai_rope.png")


def gen_building_facades():
    presets = [
        ("shop_yellow.png", (236, 198, 110), (36, 86, 152), "KIRANA & GENERAL STORE"),
        ("shop_mint.png", (174, 214, 188), (20, 110, 62), "BHARAT MEDICAL & CHEMIST"),
        ("shop_terracotta.png", (214, 134, 108), (132, 34, 34), "MITHAI & SWEETS HOUSE"),
        ("building_pink.png", (218, 146, 124), (248, 232, 214), "JAIPUR HERITAGE"),
    ]
    for fn, wall, banner, title in presets:
        w, h = 512, 512
        img = Image.new("RGB", (w, h), wall)
        draw = ImageDraw.Draw(img)
        # Upper windows
        for row_y in [68, 210]:
            for wx in [48, 196, 344]:
                draw.rectangle([wx - 6, row_y - 6, wx + 106, row_y + 92], fill=(242, 234, 220))
                draw.rectangle([wx, row_y, wx + 100, row_y + 84], fill=(42, 58, 76))
                draw.line([(wx + 50, row_y), (wx + 50, row_y + 84)], fill=(235, 228, 210), width=4)
                draw.line([(wx, row_y + 42), (wx + 100, row_y + 42)], fill=(235, 228, 210), width=4)
        # Shop banner
        draw.rectangle([16, 340, w - 16, 404], fill=banner)
        make_centered_text(draw, (20, 344, w - 20, 400), title, get_font(26, True), (255, 248, 220))
        # Rolling shutter
        draw.rectangle([48, 412, w - 48, h], fill=(120, 126, 132))
        for y in range(420, h, 14):
            draw.line([(48, y), (w - 48, y)], fill=(86, 92, 98), width=2)
        add_noise(img, 5)
        img.save(TEX_DIR / fn)


def gen_all_signs():
    gen_sign_board("sign_lucknow_stand.png", (20, 62, 122), (244, 192, 36),
                   [("LUCKNOW BUS ADDA", 62), ("CHARBAGH / ALAMBAGH TERMINAL • UPSRTC", 28)], (1024, 256),
                   [(255, 240, 160), (255, 255, 255)])
    gen_sign_board("sign_jaipur_stand.png", (166, 62, 52), (250, 232, 200),
                   [("JAIPUR PINK CITY ISBT", 58), ("PADHARO MHARE DESH • ARRIVAL TERMINAL", 28)], (1024, 256),
                   [(255, 244, 220), (255, 220, 150)])
    gen_sign_board("sign_highway_gantry.png", (14, 108, 62), (255, 255, 255),
                   [("NH-27  JAIPUR  →  STRAIGHT", 50), ("DHABA  •  INDIAN FUEL PUMP  •  TOLL PLAZA", 30)], (1024, 256))
    gen_sign_board("sign_toll.png", (22, 74, 142), (250, 202, 42),
                   [("NHAI TOLL PLAZA", 64), ("FASTAG LANE  •  BUS ₹50", 36)], (1024, 256))
    gen_sign_board("sign_route_board.png", (14, 16, 20), (255, 190, 20),
                   [("LUCKNOW  -  JAIPUR", 62)], (768, 128), [(255, 206, 44)])
    gen_sign_board("sign_dhaba_adv.png", (22, 112, 62), (255, 255, 255),
                   [("<- SHREE JI DHABA", 54), ("100m LEFT • BUS PARKING", 34)], (768, 220))
    gen_sign_board("sign_pump_adv.png", (243, 112, 33), (0, 51, 141),
                   [("<- INDIAN FUEL PUMP", 54), ("100m LEFT • DIESEL / AIR", 34)], (768, 220))
    gen_sign_board("sign_plate.png", (248, 210, 32), (20, 20, 20),
                   [("UP 32 AB 4721", 62)], (512, 128), [(16, 16, 16)])


# ---------------- AUDIO GENERATION (PURE STDLIB) ----------------

def save_wav(filename: str, samples: list[float], sample_rate: int = 22050):
    path = AUD_DIR / filename
    with wave.open(str(path), "w") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        data = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            data += struct.pack("<h", int(v * 32767.0))
        wf.writeframes(bytes(data))


def gen_audio():
    sr = 22050
    # 1. Diesel bus engine loop (rich low rumble + chug harmonics, seamlessly loopable)
    dur = 2.0
    n = int(sr * dur)
    diesel = []
    for i in range(n):
        t = i / sr
        f0 = 36.0
        chug = 0.72 + 0.28 * math.sin(2 * math.pi * 12.0 * t)
        s = (
            0.42 * math.sin(2 * math.pi * f0 * t)
            + 0.26 * math.sin(2 * math.pi * f0 * 2 * t + 0.3)
            + 0.14 * math.sin(2 * math.pi * f0 * 3 * t)
            + 0.08 * math.sin(2 * math.pi * f0 * 5 * t)
            + 0.05 * (rng.random() * 2 - 1)
        ) * chug * 0.55
        diesel.append(s)
    save_wav("engine_diesel.wav", diesel, sr)

    # 2. Volvo smooth AC hum (smoother turbine-like diesel hum)
    volvo = []
    for i in range(n):
        t = i / sr
        f0 = 48.0
        s = (
            0.45 * math.sin(2 * math.pi * f0 * t)
            + 0.22 * math.sin(2 * math.pi * f0 * 1.5 * t)
            + 0.12 * math.sin(2 * math.pi * f0 * 3.0 * t)
            + 0.025 * (rng.random() * 2 - 1)
        ) * 0.45
        volvo.append(s)
    save_wav("engine_volvo.wav", volvo, sr)

    # 3. Authentic Indian Dual-Tone Pressure Horn!
    hn = int(sr * 0.72)
    horn = []
    for i in range(hn):
        t = i / sr
        env = min(1.0, t / 0.03) * min(1.0, (0.72 - t) / 0.06)
        a = math.sin(2 * math.pi * 349.0 * t) + 0.55 * math.sin(2 * math.pi * 698.0 * t) + 0.3 * math.sin(2 * math.pi * 1047.0 * t)
        b = math.sin(2 * math.pi * 440.0 * t) + 0.5 * math.sin(2 * math.pi * 880.0 * t) + 0.22 * math.sin(2 * math.pi * 1320.0 * t)
        s = math.tanh((a + b) * 0.55) * 0.65 * env
        horn.append(s)
    save_wav("horn_indian.wav", horn, sr)

    # 3b. Indian Musical Multi-Tone Highway Horn (peppy fanfare!)
    notes = [(0.0, 0.16, 392.0), (0.17, 0.16, 494.0), (0.34, 0.16, 587.0), (0.51, 0.14, 494.0), (0.66, 0.34, 784.0)]
    mn = int(sr * 1.05)
    mhorn = [0.0] * mn
    for start, dlen, freq in notes:
        i0 = int(start * sr)
        i1 = min(mn, int((start + dlen) * sr))
        for i in range(i0, i1):
            lt = (i - i0) / sr
            env = min(1.0, lt / 0.015) * min(1.0, (dlen - lt) / 0.04)
            v = math.sin(2 * math.pi * freq * lt) + 0.45 * math.sin(2 * math.pi * freq * 2.0 * lt) + 0.2 * math.sin(2 * math.pi * freq * 3.0 * lt)
            mhorn[i] = math.tanh(v * 0.65) * 0.58 * env
    save_wav("horn_musical.wav", mhorn, sr)

    # 3c. Short Traffic Impatience Honk (3D AI vehicles)
    tn2 = int(sr * 0.30)
    thonk = []
    for i in range(tn2):
        t = i / sr
        env = min(1.0, t / 0.02) * min(1.0, (0.30 - t) / 0.04)
        v = math.sin(2 * math.pi * 415.0 * t) + 0.6 * math.sin(2 * math.pi * 518.0 * t) + 0.35 * math.sin(2 * math.pi * 830.0 * t)
        thonk.append(math.tanh(v * 0.6) * 0.55 * env)
    save_wav("horn_traffic.wav", thonk, sr)

    # 4. Air-brake pneumatic hiss
    bn = int(sr * 0.55)
    air = []
    prev = 0.0
    for i in range(bn):
        t = i / sr
        env = min(1.0, t / 0.02) * math.exp(-t * 4.5)
        w = rng.random() * 2 - 1
        hp = w - prev * 0.65
        prev = w
        air.append(hp * 0.52 * env)
    save_wav("air_brake.wav", air, sr)

    # 5. Pneumatic folding door open/close
    dn = int(sr * 0.85)
    door = []
    prev = 0.0
    for i in range(dn):
        t = i / sr
        hiss_env = min(1.0, t / 0.04) * math.exp(-t * 3.0)
        w = rng.random() * 2 - 1
        hp = w - prev * 0.4
        prev = w
        clunk = 0.0
        if 0.62 < t < 0.78:
            ct = t - 0.62
            clunk = math.sin(2 * math.pi * 92.0 * ct) * math.exp(-ct * 26.0) * 0.7
        door.append(hp * 0.35 * hiss_env + clunk)
    save_wav("door_pneumatic.wav", door, sr)

    # 6. Ticket / Rupee coin chime
    cn = int(sr * 0.36)
    coin = []
    for i in range(cn):
        t = i / sr
        f = 988.0 if t < 0.11 else 1318.5
        env = math.exp(-(t if t < 0.11 else t - 0.11) * 14.0)
        coin.append(math.sin(2 * math.pi * f * t) * 0.45 * env)
    save_wav("ticket_ding.wav", coin, sr)

    # 7. Turn indicator tick
    tn = int(sr * 0.06)
    tick = []
    for i in range(tn):
        t = i / sr
        tick.append(math.sin(2 * math.pi * 1200.0 * t) * math.exp(-t * 95.0) * 0.35)
    save_wav("indicator_tick.wav", tick, sr)


if __name__ == "__main__":
    gen_asphalt()
    gen_highway_surface()
    gen_concrete_and_ground()
    gen_kerb_stripe()
    gen_sarkari_side()
    gen_volvo_side()
    gen_private_bus_side()
    gen_truck_rear()
    gen_petrol_textures()
    gen_dhaba_textures()
    gen_building_facades()
    gen_all_signs()
    gen_audio()
    print(f"Generated {len(list(TEX_DIR.glob('*.png')))} textures and {len(list(AUD_DIR.glob('*.wav')))} audio files.")
