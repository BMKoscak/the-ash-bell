"""Bespoke 3-Act 2.39:1 Anamorphic Cinema Launch Trailer for The Ash Bell 1.12.0.

Completely original edit built from scratch (no static black title cards):
  - True 2.39:1 cinema letterbox (136 px bars in 1920x1080)
  - Filmic halation bloom + cool-slate / molten-copper split-tone + 35mm grain
  - Animated oil-painting parallax clips from the new 1.12.0 1080p key art
  - Transparent kinetic Cinzel title overlays composited directly over footage
  - Accelerating 3-Act edit (~61s) with bespoke painted cinema end card
  - 100% 1.12.0 audio: all 3 new ElevenLabs score tracks, new VO, remastered SFX

Usage:
    python tools/build_trailer_112.py
"""
import json
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
BUILD = ROOT.parent / "ashbell_build" / "trailer"
SHOTS_DIR = BUILD / "shots112"
WORK_DIR = BUILD / "work112"
OVER_DIR = BUILD / "overlays112"
BDS_HOME = ROOT.parent / "bds-home"
DOCS_MEDIA = ROOT / "docs" / "media"

WORK_DIR.mkdir(parents=True, exist_ok=True)
OVER_DIR.mkdir(parents=True, exist_ok=True)

W, H, FPS = 1920, 1080, 30
BAR = 136  # True 2.39:1 active area: 1920x808 centered in 1920x1080
FONT_CINZEL = ROOT / "assets" / "fonts" / "Cinzel.ttf"
LOGO_PATH = ROOT / "assets" / "brand" / "the_ash_bell_logo.png"

GOLD = (224, 182, 102, 255)
BONE = (242, 232, 214, 255)
MUTED = (196, 178, 152, 255)
SHADOW = (6, 4, 3, 215)

LETTERBOX = f"drawbox=x=0:y=0:w={W}:h={BAR}:color=black@1:t=fill,drawbox=x=0:y={H - BAR}:w={W}:h={BAR}:color=black@1:t=fill"


def run(cmd):
    p = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    if p.returncode != 0:
        print("FAILED:", " ".join(str(x) for x in cmd))
        print(p.stderr[-2200:])
        sys.exit(p.returncode)
    return p


def probe_duration(path: Path) -> float:
    p = subprocess.run(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)],
        stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True,
    )
    try:
        return float(p.stdout.strip())
    except ValueError:
        return 0.0


def tracked_size(draw: ImageDraw.ImageDraw, text: str, font, tracking: int) -> float:
    return sum(draw.textlength(ch, font=font) for ch in text) + tracking * max(0, len(text) - 1)


def draw_tracked(draw: ImageDraw.ImageDraw, text: str, font, cx: float, y: float, fill, tracking: int = 10):
    total = tracked_size(draw, text, font, tracking)
    x = cx - total / 2.0
    for ch in text:
        draw.text((x, y), ch, font=font, fill=fill)
        x += draw.textlength(ch, font=font) + tracking


def make_kinetic_overlay(name: str, kicker: str, title: str, y_center: int = 540, title_size: int = 72) -> Path:
    """Transparent RGBA title card with blurred drop shadow + subtle brass hairline rule."""
    out = OVER_DIR / f"{name}.png"
    shadow_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow_layer)
    text_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    td = ImageDraw.Draw(text_layer)

    f_kick = ImageFont.truetype(str(FONT_CINZEL), 24)
    f_title = ImageFont.truetype(str(FONT_CINZEL), title_size)

    y_kick = y_center - int(title_size * 0.82)
    y_title = y_center - int(title_size * 0.36)
    y_rule = y_title + title_size + 18

    if kicker:
        draw_tracked(sd, kicker.upper(), f_kick, W / 2, y_kick + 3, SHADOW, tracking=14)
        draw_tracked(td, kicker.upper(), f_kick, W / 2, y_kick, GOLD, tracking=14)

    draw_tracked(sd, title.upper(), f_title, W / 2, y_title + 5, SHADOW, tracking=12)
    draw_tracked(td, title.upper(), f_title, W / 2, y_title, BONE, tracking=12)

    # Thin brass rule with centered diamond
    half_w = min(230, max(120, int(tracked_size(td, title.upper(), f_title, 12) * 0.34)))
    sd.line((W // 2 - half_w, y_rule + 2, W // 2 + half_w, y_rule + 2), fill=(0, 0, 0, 180), width=3)
    td.line((W // 2 - half_w, y_rule, W // 2 + half_w, y_rule), fill=(224, 182, 102, 190), width=2)
    td.polygon([(W // 2, y_rule - 5), (W // 2 + 5, y_rule), (W // 2, y_rule + 5), (W // 2 - 5, y_rule)], fill=GOLD)

    # Very subtle radial darkening behind text so it reads cleanly on bright dusk skies
    scrim = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    scd = ImageDraw.Draw(scrim)
    rx, ry = int(half_w * 2.1) + 180, 130
    scd.ellipse((W // 2 - rx, y_center - ry, W // 2 + rx, y_center + ry), fill=(8, 5, 4, 108))
    scrim = scrim.filter(ImageFilter.GaussianBlur(42))

    shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(8))
    combined = Image.alpha_composite(scrim, shadow_layer)
    combined = Image.alpha_composite(combined, text_layer)
    combined.save(out)
    return out


def make_end_bg() -> Path:
    """Darkened, atmospheric version of the 1.12.0 oil painting for the cinema end card."""
    out = OVER_DIR / "end_bg.jpg"
    art = Image.open(ROOT / "assets" / "ui" / "the_ash_bell_title_art.jpg").convert("RGB")
    art = art.resize((W, H), Image.LANCZOS)
    art = ImageEnhance.Brightness(art).enhance(0.42)
    art = ImageEnhance.Contrast(art).enhance(1.16)
    art = ImageEnhance.Color(art).enhance(0.82)
    art = art.filter(ImageFilter.GaussianBlur(1.2))
    # Warm ember vignette overlay
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(ov)
    for r in range(1100, 0, -40):
        k = 1.0 - r / 1100.0
        col = (int(90 * k * k), int(30 * k * k), int(12 * k * k), int(62 * k))
        d.ellipse((W // 2 - r, int(H * 0.54) - int(r * 0.55), W // 2 + r, int(H * 0.54) + int(r * 0.55)), fill=col)
    # Dark edge vignette
    edge = Image.new("RGBA", (W, H), (6, 4, 3, 120))
    hole = Image.new("L", (W, H), 255)
    hd = ImageDraw.Draw(hole)
    hd.ellipse((140, 120, W - 140, H - 120), fill=40)
    hole = hole.filter(ImageFilter.GaussianBlur(120))
    edge.putalpha(hole)
    base = Image.alpha_composite(art.convert("RGBA"), ov.filter(ImageFilter.GaussianBlur(18)))
    base = Image.alpha_composite(base, edge)
    base.convert("RGB").save(out, quality=94)
    return out


def make_end_overlay() -> Path:
    """Transparent RGBA logo + Version 1.12 CTA centered neatly inside 2.39:1 bars."""
    out = OVER_DIR / "end_overlay.png"
    canvas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(canvas)

    # Top/bottom subtle brass framing lines right inside the 2.39:1 aperture
    d.line((180, BAR + 26, W - 180, BAR + 26), fill=(224, 182, 102, 60), width=1)
    d.line((180, H - BAR - 26, W - 180, H - BAR - 26), fill=(224, 182, 102, 60), width=1)

    base_y = 590
    if LOGO_PATH.exists():
        logo = Image.open(LOGO_PATH).convert("RGBA")
        # Fit comfortably inside the 808px active height
        max_w, max_h = 880, 410
        scale = min(max_w / logo.width, max_h / logo.height)
        lw, lh = int(logo.width * scale), int(logo.height * scale)
        logo = logo.resize((lw, lh), Image.LANCZOS)
        lx, ly = (W - lw) // 2, BAR + 58
        canvas.alpha_composite(logo, (lx, ly))
        base_y = ly + lh + 26
    else:
        f_big = ImageFont.truetype(str(FONT_CINZEL), 104)
        draw_tracked(d, "THE ASH BELL", f_big, W / 2, 340, BONE, tracking=14)
        base_y = 520

    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    f_sub = ImageFont.truetype(str(FONT_CINZEL), 30)
    f_meta = ImageFont.truetype(str(FONT_CINZEL), 22)

    sub_txt = "VERSION 1.12  ·  PLAY FREE ON WINDOWS & ITCH.IO"
    meta_txt = "BLIND DRAGON STUDIOS"
    draw_tracked(sd, sub_txt, f_sub, W / 2, base_y + 3, SHADOW, tracking=8)
    draw_tracked(d, sub_txt, f_sub, W / 2, base_y, GOLD, tracking=8)

    ry = base_y + 54
    d.line((W // 2 - 240, ry, W // 2 + 240, ry), fill=(224, 182, 102, 150), width=1)
    d.polygon([(W // 2, ry - 4), (W // 2 + 4, ry), (W // 2, ry + 4), (W // 2 - 4, ry)], fill=GOLD)

    draw_tracked(sd, meta_txt, f_meta, W / 2, ry + 22, SHADOW, tracking=14)
    draw_tracked(d, meta_txt, f_meta, W / 2, ry + 19, MUTED, tracking=14)

    sh = sh.filter(ImageFilter.GaussianBlur(6))
    Image.alpha_composite(sh, canvas).save(out)
    return out


def render_painting_clip(
    img_path: Path,
    dur: float,
    out_path: Path,
    zoom_rate: float = 0.0009,
    pan_dir: str = "in",
    overlay_png: Path = None,
    ov_in: float = 0.35,
    ov_out: float = None,
    contrast: float = 1.10,
    sat: float = 1.12,
    brightness: float = -0.02,
):
    frames = max(2, int(round(dur * FPS)))
    if pan_dir == "left":
        zp = f"scale=2200:1238,zoompan=z='1.06':x='(iw-iw/zoom)*(1-on/{frames})':y='ih/2-(ih/zoom/2)':d={frames}:s={W}x{H}:fps={FPS}"
    elif pan_dir == "right":
        zp = f"scale=2200:1238,zoompan=z='1.06':x='(iw-iw/zoom)*(on/{frames})':y='ih/2-(ih/zoom/2)':d={frames}:s={W}x{H}:fps={FPS}"
    else:
        zp = f"scale=2240:1260,zoompan=z='1.0+{zoom_rate:.5f}*on':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d={frames}:s={W}x{H}:fps={FPS}"

    grade = (
        f"{zp},eq=contrast={contrast}:saturation={sat}:brightness={brightness},"
        "colorbalance=rs=-0.03:gs=-0.01:bs=0.04:rh=0.05:gh=0.015:bh=-0.03,"
        "vignette=angle=PI/5.2,noise=alls=3:allf=t+u"
    )
    if overlay_png is not None:
        fade_out_st = (dur - 0.55) if ov_out is None else ov_out
        fc = (
            f"[0:v]{grade},format=yuv420p[bg];"
            f"[1:v]format=rgba,fade=t=in:st={ov_in:.2f}:d=0.45:alpha=1,fade=t=out:st={max(ov_in+0.5, fade_out_st):.2f}:d=0.45:alpha=1[ov];"
            f"[bg][ov]overlay=0:0:shortest=1,{LETTERBOX},format=yuv420p[v]"
        )
        run([
            "ffmpeg", "-y", "-loglevel", "error",
            "-loop", "1", "-t", f"{dur:.3f}", "-i", str(img_path),
            "-loop", "1", "-t", f"{dur:.3f}", "-i", str(overlay_png),
            "-filter_complex", fc, "-map", "[v]", "-t", f"{dur:.3f}", "-r", str(FPS),
            "-c:v", "libx264", "-preset", "fast", "-crf", "16", "-pix_fmt", "yuv420p", str(out_path),
        ])
    else:
        run([
            "ffmpeg", "-y", "-loglevel", "error",
            "-loop", "1", "-t", f"{dur:.3f}", "-i", str(img_path),
            "-vf", f"{grade},{LETTERBOX},format=yuv420p", "-t", f"{dur:.3f}", "-r", str(FPS),
            "-c:v", "libx264", "-preset", "fast", "-crf", "16", "-pix_fmt", "yuv420p", str(out_path),
        ])


def render_live_shot(
    avi_name: str,
    roll_frame: int,
    offset_sec: float,
    dur: float,
    out_path: Path,
    overlay_png: Path = None,
    ov_in: float = 0.25,
    ov_out: float = None,
    push_zoom: bool = False,
):
    avi = SHOTS_DIR / f"{avi_name}.avi"
    if not avi.exists():
        raise FileNotFoundError(f"Missing raw shot: {avi}")
    start_sec = max(0.0, roll_frame / float(FPS) + offset_sec)
    frames = max(2, int(round(dur * FPS)))

    # Filmic halation bloom + cool dusk shadows / molten copper highlights + grain
    pre = f"scale={W}:{H}:flags=lanczos"
    if push_zoom:
        pre = (
            f"scale=2060:1158:flags=lanczos,"
            f"crop={W}:{H}:'(iw-{W})/2':'(ih-{H})/2'"
        )
    grade = (
        f"{pre},"
        "eq=contrast=1.10:saturation=1.12:brightness=-0.014,"
        "colorbalance=rs=-0.045:gs=-0.015:bs=0.055:rh=0.07:gh=0.02:bh=-0.04,"
        "vignette=angle=PI/5.2,"
        "split[a][b];"
        "[b]lutyuv=y='if(gt(val,185),val,0)',gblur=sigma=14[glow];"
        "[a][glow]blend=all_mode=screen:all_opacity=0.22,"
        "noise=alls=3:allf=t+u"
    )
    if overlay_png is not None:
        fade_out_st = max(ov_in + 0.5, dur - 0.55) if ov_out is None else ov_out
        fc = (
            f"[0:v]{grade}[graded];"
            f"[1:v]format=rgba,fade=t=in:st={ov_in:.2f}:d=0.35:alpha=1,fade=t=out:st={fade_out_st:.2f}:d=0.35:alpha=1[ov];"
            f"[graded][ov]overlay=0:0:shortest=1,{LETTERBOX},format=yuv420p[v]"
        )
        run([
            "ffmpeg", "-y", "-loglevel", "error",
            "-ss", f"{start_sec:.3f}", "-i", str(avi),
            "-loop", "1", "-t", f"{dur:.3f}", "-i", str(overlay_png),
            "-filter_complex", fc, "-map", "[v]", "-t", f"{dur:.3f}", "-r", str(FPS), "-an",
            "-c:v", "libx264", "-preset", "fast", "-crf", "16", "-pix_fmt", "yuv420p", str(out_path),
        ])
    else:
        fc = f"[0:v]{grade},{LETTERBOX},format=yuv420p[v]"
        run([
            "ffmpeg", "-y", "-loglevel", "error",
            "-ss", f"{start_sec:.3f}", "-i", str(avi),
            "-filter_complex", fc, "-map", "[v]", "-t", f"{dur:.3f}", "-r", str(FPS), "-an",
            "-c:v", "libx264", "-preset", "fast", "-crf", "16", "-pix_fmt", "yuv420p", str(out_path),
        ])


def extract_frame(avi_name: str, roll_frame: int, offset_sec: float, out_path: Path, resize=None, fmt_args=None):
    avi = SHOTS_DIR / f"{avi_name}.avi"
    start_sec = max(0.0, roll_frame / float(FPS) + offset_sec)
    tmp_png = WORK_DIR / f"frame_{avi_name}_{int(offset_sec * 10)}.png"
    run([
        "ffmpeg", "-y", "-loglevel", "error",
        "-ss", f"{start_sec:.3f}", "-i", str(avi),
        "-frames:v", "1",
        "-vf", "eq=contrast=1.07:saturation=1.08,colorbalance=rs=-0.025:bs=0.03:rh=0.04:bh=-0.02",
        str(tmp_png),
    ])
    im = Image.open(tmp_png).convert("RGB")
    if resize:
        im = im.resize(resize, Image.LANCZOS)
    if fmt_args:
        im.save(out_path, **fmt_args)
    else:
        im.save(out_path)
    print(f"SCREENSHOT {out_path}")


def main():
    rolls_path = SHOTS_DIR / "rolls.json"
    rolls = json.loads(rolls_path.read_text(encoding="utf-8-sig")) if rolls_path.exists() else {}
    print("Loaded rolls:", rolls)

    # 1. Build transparent kinetic overlays + darkened painting end card background
    ov_studio = make_kinetic_overlay("ov_studio", "A FILM BY", "BLIND DRAGON STUDIOS", y_center=540, title_size=56)
    ov_town = make_kinetic_overlay("ov_town", "OCTOBER · 1891", "RED HOLLOW", y_center=540, title_size=82)
    ov_frontier = make_kinetic_overlay("ov_frontier", "OPEN DESERT BASIN", "RIDE THE FRONTIER", y_center=540, title_size=68)
    ov_beneath = make_kinetic_overlay("ov_beneath", "CHAPTER IV · CINDER REST", "THE TOWN BENEATH", y_center=540, title_size=68)
    ov_choir = make_kinetic_overlay("ov_choir", "SIX CHAPTERS · SIX BOSSES", "THE HOLLOW CHOIR", y_center=540, title_size=68)
    end_bg = make_end_bg()
    end_ov = make_end_overlay()

    ui_dir = ROOT / "assets" / "ui"

    # 2. Bespoke 3-Act Accelerating Cinema Timeline
    # (id, kind, spec, dur, trans_to_next, trans_dur)
    timeline = [
        # --- ACT I: THE CALLING (Haunting & Deliberate) ---
        ("open_art", "paint", {"img": ui_dir / "the_ash_bell_title_art.jpg", "ov": ov_studio, "zoom": 0.0008, "pan": "in", "ov_in": 0.45, "ov_out": 2.95, "bright": -0.08}, 3.8, "fadeblack", 0.35),
        ("bell", "shot", {"avi": "bell", "off": 0.5, "ov": None}, 3.6, "fadewhite", 0.12),
        ("rise_close", "shot", {"avi": "rise_close", "off": 0.6, "ov": None}, 4.1, "fade", 0.35),
        ("aerial", "shot", {"avi": "aerial", "off": 0.6, "ov": ov_town, "ov_in": 0.35, "ov_out": 3.05}, 3.9, "fadeblack", 0.25),
        ("paint_ch1", "paint", {"img": ui_dir / "chapter_1.jpg", "ov": None, "zoom": 0.0018, "pan": "in", "contrast": 1.14, "sat": 1.15}, 1.35, "fadeblack", 0.18),

        # --- ACT II: THE LAWMAN, THE FRONTIER & THE CRYPT (Driving Tension) ---
        ("marshal", "shot", {"avi": "marshal", "off": 0.4, "ov": None}, 4.4, "fadewhite", 0.12),
        ("fp_street_1", "shot", {"avi": "fp_street", "off": 0.8, "ov": None}, 3.2, "fade", 0.22),
        ("frontier", "shot", {"avi": "frontier", "off": 0.4, "ov": None}, 2.6, "smoothleft", 0.30),
        ("horse_ride", "shot", {"avi": "horse_ride", "off": 0.3, "ov": ov_frontier, "ov_in": 0.35, "ov_out": 2.95}, 3.8, "fade", 0.25),
        ("fire_light", "shot", {"avi": "fire_light", "off": 0.6, "ov": None}, 3.4, "fadewhite", 0.14),
        ("crypt", "shot", {"avi": "crypt", "off": 0.6, "ov": None}, 4.4, "fadeblack", 0.25),
        ("paint_ch4", "paint", {"img": ui_dir / "chapter_4.jpg", "ov": None, "zoom": 0.0018, "pan": "right", "contrast": 1.14, "sat": 1.12}, 1.3, "fade", 0.18),
        ("ch4_street", "shot", {"avi": "ch4_street", "off": 0.5, "ov": ov_beneath, "ov_in": 0.30, "ov_out": 2.65}, 3.4, "fadeblack", 0.22),

        # --- ACT III: THE HOLLOW CHOIR CLIMAX (Accelerating Rhythmic Montage) ---
        ("cantor_fork", "shot", {"avi": "cantor_fork", "off": 0.5, "ov": ov_choir, "ov_in": 0.20, "ov_out": 2.15}, 2.7, "fadewhite", 0.12),
        ("paint_ch6", "paint", {"img": ui_dir / "chapter_6.jpg", "ov": None, "zoom": 0.0020, "pan": "in", "contrast": 1.16, "sat": 1.14}, 1.2, "fadewhite", 0.10),
        ("ch6_lamps", "shot", {"avi": "ch6_lamps", "off": 0.8, "ov": None}, 2.5, "fade", 0.18),
        ("marshal_taunt", "shot", {"avi": "marshal", "off": 4.5, "ov": None}, 1.85, "fadewhite", 0.10),
        ("fp_fan", "shot", {"avi": "fp_street", "off": 3.8, "ov": None}, 1.45, "fadewhite", 0.10),
        ("bell_hit", "shot", {"avi": "bell", "off": 2.2, "ov": None, "zoom": True}, 1.05, "fadeblack", 0.12),
        ("ch6_precentor", "shot", {"avi": "ch6_precentor", "off": 0.7, "ov": None}, 3.6, "fadeblack", 0.45),
        ("end", "paint", {"img": end_bg, "ov": end_ov, "zoom": 0.00045, "pan": "in", "ov_in": 0.25, "ov_out": 6.10, "contrast": 1.04, "sat": 1.0, "bright": 0.0}, 6.2, None, 0.0),
    ]

    # 3. Render every segment and compute exact timeline start times
    seg_paths = []
    starts = {}
    cursor = 0.0
    for idx, (tid, kind, spec, dur, trans, tdur) in enumerate(timeline):
        out_p = WORK_DIR / f"seg_{idx:02d}_{tid}.mp4"
        if kind == "paint":
            print(f"[{idx+1:02d}/{len(timeline)}] Painting {tid} ({dur:.2f}s)...")
            render_painting_clip(
                spec["img"], dur, out_p,
                zoom_rate=spec.get("zoom", 0.0009),
                pan_dir=spec.get("pan", "in"),
                overlay_png=spec.get("ov"),
                ov_in=spec.get("ov_in", 0.35),
                ov_out=spec.get("ov_out"),
                contrast=spec.get("contrast", 1.10),
                sat=spec.get("sat", 1.12),
                brightness=spec.get("bright", -0.02),
            )
        else:
            rf = int(rolls.get(spec["avi"], 61))
            print(f"[{idx+1:02d}/{len(timeline)}] Grading {tid} (avi={spec['avi']}, roll={rf}, off={spec['off']}, dur={dur:.2f}s)...")
            render_live_shot(
                spec["avi"], rf, spec["off"], dur, out_p,
                overlay_png=spec.get("ov"),
                ov_in=spec.get("ov_in", 0.25),
                ov_out=spec.get("ov_out"),
                push_zoom=spec.get("zoom", False),
            )
        seg_paths.append(out_p)
        starts[tid] = cursor
        cursor += dur - (tdur if trans else 0.0)

    total_dur = cursor
    print(f"Total 1.12.0 trailer duration: {total_dur:.2f}s")
    for k, v in starts.items():
        print(f"  {k:15s} @ {v:5.2f}s")

    # 4. Chain transitions with xfade
    cmd = ["ffmpeg", "-y", "-loglevel", "error"]
    for sp in seg_paths:
        cmd += ["-i", str(sp)]
    fc = []
    prev_label = "[0:v]"
    running = timeline[0][3]
    for i in range(1, len(timeline)):
        dur_i = timeline[i][3]
        trans = timeline[i - 1][4] or "fade"
        tdur = timeline[i - 1][5] if timeline[i - 1][4] else 0.0
        off = running - tdur
        out_label = f"[v{i}]" if i < len(timeline) - 1 else "[vout]"
        fc.append(f"{prev_label}[{i}:v]xfade=transition={trans}:duration={tdur:.3f}:offset={off:.3f}{out_label}")
        prev_label = out_label
        running = off + dur_i

    vid_only = WORK_DIR / "trailer_video.mp4"
    print("Compositing 2.39:1 cinema video transitions...")
    run(cmd + [
        "-filter_complex", ";".join(fc),
        "-map", "[vout]", "-r", str(FPS),
        "-c:v", "libx264", "-preset", "medium", "-crf", "17", "-pix_fmt", "yuv420p",
        str(vid_only),
    ])

    # 5. Build 100% 1.12.0 layered audio mix (3 NEW ElevenLabs tracks + NEW VO + NEW SFX)
    def cue_ms(sec: float) -> int:
        return max(0, int(round(sec * 1000.0)))

    audio_inputs = []
    audio_fc = []
    mix_labels = []

    def add_track(path: Path, start_s: float, vol: float = 1.0, trim_s: float = None, fade_in: float = 0.0, fade_out: float = 0.0, ss: float = 0.0):
        if not path.exists():
            print(f"SKIP missing audio: {path}")
            return
        idx = len(audio_inputs)
        audio_inputs.append(str(path))
        chain = f"[{idx}:a]"
        if ss > 0.0 or trim_s is not None:
            end_part = f":duration={trim_s:.3f}" if trim_s is not None else ""
            chain += f"atrim=start={ss:.3f}{end_part},asetpts=PTS-STARTPTS,"
        chain += "aformat=sample_rates=48000:channel_layouts=stereo,"
        if fade_in > 0.0:
            chain += f"afade=t=in:st=0:d={fade_in:.3f},"
        if fade_out > 0.0 and trim_s is not None:
            chain += f"afade=t=out:st={max(0.0, trim_s - fade_out):.3f}:d={fade_out:.3f},"
        chain += f"volume={vol:.3f},adelay={cue_ms(start_s)}|{cue_ms(start_s)}[a{idx}]"
        audio_fc.append(chain)
        mix_labels.append(f"[a{idx}]")

    # 3-Act Original Score (all 3 NEW 1.12.0 ElevenLabs tracks!)
    act2_start = max(0.0, starts["marshal"] - 0.8)
    act3_start = max(0.0, starts["cantor_fork"] - 0.6)
    end_cut = starts["end"] - 0.15

    add_track(ROOT / "audio" / "cinder_rest_1702.mp3", 0.0, vol=0.52, trim_s=starts["marshal"] + 1.5, fade_in=1.0, fade_out=2.2, ss=12.0)
    add_track(ROOT / "audio" / "the_hollow_choir.mp3", act2_start, vol=0.54, trim_s=(starts["cantor_fork"] + 1.2) - act2_start, fade_in=1.4, fade_out=1.8, ss=40.0)
    add_track(ROOT / "audio" / "sandovals_confession.mp3", act3_start, vol=0.60, trim_s=end_cut - act3_start, fade_in=1.2, fade_out=0.45, ss=78.0)

    # End card desolate wind bed under decaying climax bell toll
    sfx = ROOT / "audio" / "sfx"
    add_track(sfx / "red_hollow_wind_loop.wav", starts["end"] - 0.1, vol=0.22, trim_s=6.2, fade_in=0.6, fade_out=1.8)

    # Re-recorded ElevenLabs VO hooks (strictly non-overlapping!)
    vo = ROOT / "audio" / "vo"
    add_track(vo / "prologue_3.ogg", starts["open_art"] + 0.5, vol=1.26, fade_out=0.2)
    add_track(vo / "prologue_4.ogg", starts["rise_close"] + 0.4, vol=1.24, fade_out=0.2)
    add_track(vo / "marshal_reveal_0.ogg", starts["marshal"] + 0.15, vol=1.24, trim_s=4.5, fade_out=0.25)
    add_track(vo / "crypt_opens_1.ogg", starts["crypt"] + 0.6, vol=1.24, fade_out=0.2)
    add_track(vo / "precentor_reveal_0.ogg", starts["ch6_precentor"] + 0.05, vol=1.22, trim_s=3.9, fade_out=0.30)

    # Synced remastered hero SFX hits
    add_track(sfx / "bell_toll.wav", starts["bell"], vol=0.98)
    add_track(sfx / "bell_toll.wav", starts["paint_ch1"], vol=0.78, trim_s=3.2, fade_out=1.0)
    add_track(sfx / "bell_toll.wav", starts["bell_hit"], vol=0.92, trim_s=2.6, fade_out=0.9)
    add_track(sfx / "bell_toll.wav", starts["end"] - 0.05, vol=1.15, trim_s=5.8, fade_out=1.6)

    add_track(sfx / "grave_rise.wav", starts["rise_close"] + 0.2, vol=0.78, trim_s=3.6, fade_out=0.8)
    add_track(sfx / "boss_impact.wav", starts["marshal"], vol=0.76, trim_s=2.2, fade_out=0.5)
    add_track(sfx / "boss_impact.wav", starts["cantor_fork"] + 0.35, vol=0.82, trim_s=2.0, fade_out=0.45)
    add_track(sfx / "boss_impact.wav", starts["marshal_taunt"], vol=0.86, trim_s=1.9, fade_out=0.45)

    for dt in [0.4, 1.2, 2.1]:
        add_track(sfx / "revolver_shot.wav", starts["fp_street_1"] + dt, vol=0.84)
        add_track(sfx / "colt_shot_tail.wav", starts["fp_street_1"] + dt + 0.05, vol=0.52)
    add_track(sfx / "impact_wood.wav", starts["fp_street_1"] + 0.46, vol=0.52)

    # Rapid-fire 3-shot fan-the-hammer climax burst
    for dt in [0.22, 0.48, 0.74]:
        add_track(sfx / "revolver_shot.wav", starts["fp_fan"] + dt, vol=0.90)
        add_track(sfx / "colt_shot_tail.wav", starts["fp_fan"] + dt + 0.05, vol=0.56)

    add_track(sfx / "horse_neigh.wav", starts["horse_ride"] + 0.2, vol=0.62)
    for k in range(5):
        add_track(sfx / "horse_hoof.wav", starts["horse_ride"] + 0.35 + k * 0.62, vol=0.48)

    add_track(sfx / "fire_ignite.wav", starts["fire_light"] + 0.75, vol=0.94)
    add_track(sfx / "deep_knock.wav", starts["crypt"] + 0.2, vol=0.84, trim_s=1.9, fade_out=0.4)
    add_track(sfx / "deep_knock.wav", starts["paint_ch4"], vol=0.72, trim_s=1.6, fade_out=0.4)
    add_track(sfx / "handbell_alarm.ogg", starts["ch6_lamps"] + 0.15, vol=0.44, trim_s=2.2, fade_out=0.7)

    acmd = ["ffmpeg", "-y", "-loglevel", "error"]
    for ap in audio_inputs:
        acmd += ["-i", ap]
    n_mix = len(mix_labels)
    fc_audio = (
        ";".join(audio_fc)
        + f";{''.join(mix_labels)}amix=inputs={n_mix}:normalize=0:duration=longest,"
        + f"atrim=0:{total_dur:.3f},alimiter=limit=0.92:level=disabled,"
        + "loudnorm=I=-14:TP=-1.2:LRA=11[aout]"
    )
    aud_wav = WORK_DIR / "trailer_mix.wav"
    print(f"Mixing {n_mix} layered 1.12.0 audio tracks...")
    run(acmd + ["-filter_complex", fc_audio, "-map", "[aout]", "-ar", "48000", "-ac", "2", str(aud_wav)])

    # 6. Mux Master + Web-Optimized MP4
    master_mp4 = BUILD / "the-ash-bell-trailer-1.12.mp4"
    web_mp4 = BUILD / "the-ash-bell-trailer-1.12-web.mp4"
    print("Muxing master MP4...")
    run([
        "ffmpeg", "-y", "-loglevel", "error",
        "-i", str(vid_only), "-i", str(aud_wav),
        "-c:v", "copy", "-c:a", "aac", "-b:a", "192k", "-shortest", "-movflags", "+faststart",
        str(master_mp4),
    ])
    print("Encoding web-optimized MP4...")
    run([
        "ffmpeg", "-y", "-loglevel", "error",
        "-i", str(master_mp4),
        "-c:v", "libx264", "-crf", "27", "-maxrate", "2200k", "-bufsize", "4400k",
        "-preset", "slow", "-pix_fmt", "yuv420p",
        "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart",
        str(web_mp4),
    ])
    actual_dur = probe_duration(web_mp4)
    print(f"Master: {master_mp4.stat().st_size / 1e6:.2f} MB | Web: {web_mp4.stat().st_size / 1e6:.2f} MB | Dur: {actual_dur:.2f}s")

    for dest in [DOCS_MEDIA / "the-ash-bell-trailer.mp4", BDS_HOME / "assets" / "video" / "the-ash-bell-trailer.mp4"]:
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(web_mp4.read_bytes())
        print(f"Copied -> {dest}")

    # 7. Generate 4x4 QA contact sheet (1920x1080)
    qa_cols, qa_rows = 4, 4
    tw, th = 480, 270
    tiles = []
    for k in range(qa_cols * qa_rows):
        ts = actual_dur * (k + 0.5) / (qa_cols * qa_rows)
        tp = WORK_DIR / f"qa_{k:02d}.jpg"
        run(["ffmpeg", "-y", "-loglevel", "error", "-ss", f"{ts:.2f}", "-i", str(web_mp4), "-frames:v", "1", "-vf", f"scale={tw}:{th}", str(tp)])
        tiles.append(Image.open(tp).convert("RGB"))
    sheet = Image.new("RGB", (tw * qa_cols, th * qa_rows), (0, 0, 0))
    for k, tile in enumerate(tiles):
        sheet.paste(tile, ((k % qa_cols) * tw, (k // qa_cols) * th))
    qa_path = BUILD / "qa_sheet_112.jpg"
    sheet.save(qa_path, quality=90)
    print(f"QA sheet -> {qa_path}")

    # 8. Extract fresh 1.12.0 screenshots (no orphan the-ash-bell-choir.webp!)
    web_dir = BDS_HOME / "assets" / "img" / "games"
    webp_q = {"quality": 86, "method": 6}
    jpg_q = {"quality": 88}

    extract_frame("aerial", int(rolls.get("aerial", 61)), 3.2, web_dir / "the-ash-bell-hero.webp", (1920, 1080), webp_q)
    extract_frame("aerial", int(rolls.get("aerial", 61)), 3.2, DOCS_MEDIA / "hero.jpg", (1920, 1080), jpg_q)
    extract_frame("aerial", int(rolls.get("aerial", 61)), 3.2, web_dir / "the-ash-bell-rail.webp", (640, 360), {"quality": 82, "method": 6})

    extract_frame("ch6_lamps", int(rolls.get("ch6_lamps", 61)), 2.2, web_dir / "the-ash-bell-street.webp", (1920, 1080), webp_q)
    extract_frame("ch6_lamps", int(rolls.get("ch6_lamps", 61)), 2.2, DOCS_MEDIA / "chapter_6.jpg", (1920, 1080), jpg_q)
    extract_frame("ch6_lamps", int(rolls.get("ch6_lamps", 61)), 2.2, DOCS_MEDIA / "shot_ch6_lamps.jpg", (1920, 1080), jpg_q)

    # New Tripo HD Cinder Marshal as both showcase marshal WebP & trailer poster!
    extract_frame("marshal", int(rolls.get("marshal", 61)), 5.4, web_dir / "the-ash-bell-marshal.webp", (1920, 1080), webp_q)
    extract_frame("marshal", int(rolls.get("marshal", 61)), 5.4, web_dir / "the-ash-bell-trailer-poster.webp", (1920, 1080), webp_q)
    extract_frame("marshal", int(rolls.get("marshal", 61)), 5.4, DOCS_MEDIA / "trailer_poster.jpg", (1920, 1080), jpg_q)

    extract_frame("ch4_street", int(rolls.get("ch4_street", 61)), 2.5, web_dir / "the-ash-bell-mine.webp", (1920, 1080), webp_q)
    extract_frame("ch4_street", int(rolls.get("ch4_street", 61)), 2.5, DOCS_MEDIA / "chapter_4.jpg", (1920, 1080), jpg_q)
    extract_frame("fire_light", int(rolls.get("fire_light", 61)), 3.4, DOCS_MEDIA / "chapter_3.jpg", (1920, 1080), jpg_q)
    extract_frame("ch6_precentor", int(rolls.get("ch6_precentor", 61)), 4.2, DOCS_MEDIA / "shot_ch6_precentor.jpg", (1920, 1080), jpg_q)

    extract_frame("horse_ride", int(rolls.get("horse_ride", 61)), 2.5, web_dir / "the-ash-bell-frontier.webp", (1600, 900), webp_q)
    extract_frame("crypt", int(rolls.get("crypt", 61)), 4.8, web_dir / "the-ash-bell-crypt.webp", (1600, 900), webp_q)

    print("TRAILER_112_ALL_DONE")


if __name__ == "__main__":
    main()
