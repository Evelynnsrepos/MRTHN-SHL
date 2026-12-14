#!/usr/bin/env python3
"""Render the MRTHN boot assets: a GRUB theme and a Plymouth script theme.

usage: gen.py OUT --micro FONT --mono FONT [--main #hex --accent #hex --bg #hex --ink #hex]
Everything is drawn here so colors come from the Nix options; no artwork is copied.
"""
import argparse, math, os, random
from PIL import Image, ImageDraw, ImageFont

W, H = 1920, 1080


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def ease(t):  # ease-out cubic, no overshoot (catalog rule)
    t = max(0.0, min(1.0, t))
    return 1 - (1 - t) ** 3


class Kit:
    def __init__(s, a):
        s.bg, s.main, s.accent, s.ink = rgb(a.bg), rgb(a.main), rgb(a.accent), rgb(a.ink)
        s.dim = mix(s.bg, s.ink, 0.22)
        s.faint = mix(s.bg, s.ink, 0.09)
        s.micro = lambda px: ImageFont.truetype(a.micro, px)
        s.mono = lambda px: ImageFont.truetype(a.mono, px)

    # --- line layer pieces -------------------------------------------------
    def lattice(s, d, pitch=110, arm=4):
        for x in range(pitch // 2, W, pitch):
            for y in range(pitch // 2, H, pitch):
                d.line([(x - arm, y), (x + arm, y)], fill=s.faint)
                d.line([(x, y - arm), (x, y + arm)], fill=s.faint)

    def regsquare(s, d, x, y, size=96, col=None):
        col = col or s.ink
        d.rectangle([x, y, x + size, y + size], outline=col, width=2)
        c = size // 2
        d.ellipse([x + c - 3, y + c - 3, x + c + 3, y + c + 3], fill=col)

    def rulebank(s, d, x, y, rows, maxlen, seed, right=False):
        r = random.Random(seed)
        for i in range(rows):
            ln = int(maxlen * (0.25 + 0.75 * r.random()))
            col = s.main if r.random() < 0.12 else s.dim
            x0, x1 = (x - ln, x) if right else (x, x + ln)
            d.line([(x0, y + i * 22), (x1, y + i * 22)], fill=col, width=2)

    def corner_ticks(s, d, box, n=18, col=None):
        col = col or s.ink
        x0, y0, x1, y1 = box
        for (cx, cy, sx, sy) in ((x0, y0, 1, 1), (x1, y0, -1, 1), (x0, y1, 1, -1), (x1, y1, -1, -1)):
            d.line([(cx, cy), (cx + sx * n, cy)], fill=col, width=2)
            d.line([(cx, cy), (cx, cy + sy * n)], fill=col, width=2)

    def sideways(s, img, text, x, y, px, col, outline=False):
        f = s.micro(px) if not outline else s.mono(px)
        bbox = f.getbbox(text)
        t = Image.new("RGBA", (bbox[2] + 8, bbox[3] + 8), (0, 0, 0, 0))
        td = ImageDraw.Draw(t)
        if outline:
            td.text((4, 4), text, font=f, fill=(0, 0, 0, 0), stroke_width=1, stroke_fill=col + (255,))
        else:
            td.text((4, 4), text, font=f, fill=col + (255,))
        t = t.rotate(90, expand=True)
        img.alpha_composite(t, (x, y))

    def greebles(s, d, x, y, seed, lines=4, px=13):
        r = random.Random(seed)
        f = s.micro(px)
        for i in range(lines):
            txt = "%06d  %03d.%02d  %s%d" % (r.randrange(10**6), r.randrange(1000), r.randrange(100),
                                               chr(65 + r.randrange(26)) + chr(65 + r.randrange(26)), r.randrange(10))
            d.text((x, y + i * (px + 6)), txt, font=f, fill=s.dim)

    # --- the defrag ring -----------------------------------------------------
    def bars(s, n=144, seed=7):
        """Per bar: angle, ragged (r0, r1) as shares of the outer radius, and lit level."""
        r = random.Random(seed)
        out = []
        for i in range(n):
            a = i / n * math.tau - math.pi / 2
            v = r.random()
            r0 = 0.62 + 0.06 * r.random()
            r1 = r0 + 0.08 + 0.30 * r.random()
            out.append((a, r0, min(r1, 1.0), v))
        return out

    def ring(s, d, cx, cy, R, bars):
        for a, r0, r1, v in bars:
            col = s.accent if v > 0.93 else (s.main if v > 0.88 else s.ink)
            c, si = math.cos(a), math.sin(a)
            d.line([(cx + c * R * r0, cy + si * R * r0), (cx + c * R * r1, cy + si * R * r1)],
                   fill=col, width=4 if v > 0.8 else 2)


# ---------------------------------------------------------------------------- GRUB
def grub(k, out):
    os.makedirs(out, exist_ok=True)
    img = Image.new("RGBA", (W, H), k.bg + (255,))
    d = ImageDraw.Draw(img)
    k.lattice(d)
    for x, y in ((40, 40), (W - 136, 40), (40, H - 136), (W - 136, H - 136)):
        k.regsquare(d, x, y)
    k.rulebank(d, 40, 210, 30, 150, seed=1)
    k.rulebank(d, W - 40, 560, 18, 220, seed=2, right=True)
    # menu frame (GRUB draws the list inside it)
    mx0, my0, mx1, my1 = 230, 300, 1010, 820
    k.corner_ticks(d, (mx0 - 24, my0 - 24, mx1 + 24, my1 + 24))
    d.line([(mx0 - 24, my0 - 52), (mx0 + 260, my0 - 52)], fill=k.main, width=6)
    d.text((mx0 - 24, my0 - 110), "SELECT HOST", font=k.mono(44), fill=k.ink)
    d.text((mx0 + 300, my0 - 70), "BOOT//01", font=k.micro(16), fill=k.dim)
    k.sideways(img, "SECTOR MAP  //  BOOT SELECT", 150, 330, 15, k.dim)
    k.greebles(d, mx0 - 24, my1 + 50, seed=5)
    # timeout ring lives right; GRUB draws the countdown ticks on top of this ghost ring
    cx, cy, R = 1440, 540, 230
    d.ellipse([cx - R - 40, cy - R - 40, cx + R + 40, cy + R + 40], outline=k.faint, width=2)
    k.ring(d, cx, cy, R, k.bars())
    for i in range(6):     # leader fan from the ring to the menu side
        a = math.radians(195 - i * 7)
        x1, y1 = cx + math.cos(a) * (R + 40), cy + math.sin(a) * (R + 40)
        x2, y2 = mx1 + 60, 380 + i * 70
        d.line([(x1, y1), (x2, y2)], fill=k.dim, width=1)
        d.ellipse([x2 - 6, y2 - 6, x2 + 6, y2 + 6], outline=k.dim, width=1)
        d.line([(x2 - 9, y2), (x2 + 9, y2)], fill=k.dim)
        d.line([(x2, y2 - 9), (x2, y2 + 9)], fill=k.dim)
    d.text((cx - R, cy + R + 70), "AUTO-SELECT", font=k.micro(16), fill=k.dim)
    # subtitle line
    d.line([(0, H - 70), (W, H - 70)], fill=k.faint)
    img.convert("RGB").save(os.path.join(out, "background.png"))

    # handoff: what GRUB shows after you pick an entry (NixOS passes it as splashImage). Same
    # frame and the single dot the Plymouth orbit opens from, so GRUB -> splash reads as one shot.
    img = Image.new("RGBA", (W, H), k.bg + (255,))
    d = ImageDraw.Draw(img)
    k.lattice(d)
    for x, y in ((40, 40), (W - 136, 40), (40, H - 136), (W - 136, H - 136)):
        k.regsquare(d, x, y)
    d.ellipse([W // 2 - 4, H // 2 - 94, W // 2 + 4, H // 2 - 86], fill=k.ink)
    f = k.micro(16)
    d.text((W // 2 - f.getlength("HANDOFF") / 2, H // 2 - 50), "HANDOFF", font=f, fill=k.dim)
    d.line([(0, H - 70), (W, H - 70)], fill=k.faint)
    img.convert("RGB").save(os.path.join(out, "handoff.png"))

    # selection pixmap: a bar with a notched lead (select_c stretched, select_w the notch)
    hgt = 44
    sw = Image.new("RGBA", (18, hgt), (0, 0, 0, 0))
    ImageDraw.Draw(sw).polygon([(0, 0), (18, 0), (18, hgt), (8, hgt), (0, hgt - 8)], fill=k.main + (255,))
    sw.save(os.path.join(out, "select_w.png"))
    Image.new("RGBA", (4, hgt), k.main + (255,)).save(os.path.join(out, "select_c.png"))
    se = Image.new("RGBA", (10, hgt), (0, 0, 0, 0))
    ImageDraw.Draw(se).polygon([(0, 0), (10, 0), (10, hgt - 12), (0, hgt)], fill=k.main + (255,))
    se.save(os.path.join(out, "select_e.png"))

    # countdown: GRUB's circular_progress repeats tick.png round the ring
    tick = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    ImageDraw.Draw(tick).rectangle([2, 0, 7, 9], fill=k.accent + (255,))
    tick.save(os.path.join(out, "tick.png"))
    cen = Image.new("RGBA", (2 * R + 80, 2 * R + 80), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cen)
    c = R + 40
    cd.ellipse([c - 120, c - 120, c + 120, c + 120], outline=k.main + (255,), width=3)
    cen.save(os.path.join(out, "ring_center.png"))

    def pc(v, total):  # GRUB position: whole percent plus a pixel remainder, exact at 1080p
        p = v * 100 // total
        return f"{p}%+{v - p * total // 100}"

    theme = f"""# MRTHN boot select. Generated by gen.py; edit the Nix options, not this file.
title-text: ""
desktop-image: "background.png"
desktop-image-scale-method: "stretch"
desktop-color: "{'#%02x%02x%02x' % k.bg}"
terminal-font: "JetBrains Mono Regular 18"
terminal-box: "terminal_*.png"
# full-screen, borderless terminal: the boot step after the menu draws on the handoff image
# instead of a boxed window (that box over NixOS' default splash was the "grey square")
terminal-left: "0"
terminal-top: "0"
terminal-width: "100%"
terminal-height: "100%"
terminal-border: "0"

+ boot_menu {{
  left = {pc(mx0, W)}
  top = {pc(my0, H)}
  width = {(mx1 - mx0) * 100 // W}%
  height = {(my1 - my0) * 100 // H}%
  item_font = "JetBrains Mono Regular 24"
  selected_item_font = "JetBrains Mono Bold 24"
  item_color = "{'#%02x%02x%02x' % k.ink}"
  selected_item_color = "{'#%02x%02x%02x' % k.bg}"
  item_height = {hgt}
  item_padding = 16
  item_spacing = 8
  icon_width = 0
  icon_height = 0
  item_icon_space = 0
  selected_item_pixmap_style = "select_*.png"
  scrollbar = false
}}

+ circular_progress {{
  id = "__timeout__"
  left = {pc(cx - c, W)}
  top = {pc(cy - c, H)}
  width = {2 * c}
  height = {2 * c}
  num_ticks = 72
  ticks_disappear = true
  start_angle = -64
  center_bitmap = "ring_center.png"
  tick_bitmap = "tick.png"
}}

+ label {{
  id = "__timeout__"
  left = {pc(cx - 150, W)}
  top = {pc(cy - 34, H)}
  width = 300
  height = 60
  align = "center"
  font = "JetBrains Mono Bold 48"
  color = "{'#%02x%02x%02x' % k.ink}"
  text = "%d"
}}

+ label {{
  left = 0
  top = 100%-56
  width = 100%
  height = 30
  align = "center"
  font = "Departure Mono Regular 16"
  color = "{'#%02x%02x%02x' % k.dim}"
  text = "UP/DOWN  SELECT     ENTER  BOOT     E  EDIT     C  CONSOLE"
}}
"""
    open(os.path.join(out, "theme.txt"), "w").write(theme)
    # terminal box for the GRUB console/editor: a main-colored edge round a bg panel
    for part in ("nw", "n", "ne", "w", "c", "e", "sw", "s", "se"):
        Image.new("RGB", (8, 8), k.bg if part == "c" else k.main).save(os.path.join(out, f"terminal_{part}.png"))


# ---------------------------------------------------------------------------- Plymouth
# The splash is built from small sprites the script moves (bars, block cells, digits), not from
# full frames: decoding a full frame per tick stalled Plymouth in testing, and sprites stay cheap
# on every monitor. Units below are 1080p pixels relative to the ring center; the script scales.
R = 300
GRID_COLS, GRID_ROWS, CELL, GAP = 48, 5, 14, 4
GRID_X, GRID_Y = -(GRID_COLS * (CELL + GAP)) // 2, 400   # grid origin, from the ring center


def bar_image(k, a, r0, r1, col, w):
    p0 = (math.cos(a) * R * r0, math.sin(a) * R * r0)
    p1 = (math.cos(a) * R * r1, math.sin(a) * R * r1)
    x0, y0 = math.floor(min(p0[0], p1[0])) - w, math.floor(min(p0[1], p1[1])) - w
    x1, y1 = math.ceil(max(p0[0], p1[0])) + w, math.ceil(max(p0[1], p1[1])) + w
    im = Image.new("RGBA", (x1 - x0, y1 - y0), (0, 0, 0, 0))
    ImageDraw.Draw(im).line([(p0[0] - x0, p0[1] - y0), (p1[0] - x0, p1[1] - y0)], fill=col + (255,), width=w)
    return im, x0, y0


def grid_thresholds():
    """Per block: progress at which it turns packed (main), and at which a scattered block
    leaves its old spot (it was moved into the packed run). 2 = never."""
    r = random.Random(3)
    total = GRID_COLS * GRID_ROWS
    used = [r.random() < 0.55 for _ in range(total)]
    count = sum(used)
    main_at = [(k + 1) / count if k < count else 2 for k in range(total)]
    gone_at, rank = [2] * total, 0
    for k in range(total - 1, -1, -1):
        if used[k]:
            gone_at[k] = (rank + 1) / count
            rank += 1
    return used, main_at, gone_at


def plymouth(k, out):
    os.makedirs(out, exist_ok=True)
    bars = k.bars()
    data = []
    rr = random.Random(99)
    for i, (a, r0, r1, v) in enumerate(bars):
        col = k.accent if v > 0.93 else (k.main if v > 0.88 else k.ink)
        for name, img in (("bar", bar_image(k, a, r0, r1, col, 4 if v > 0.8 else 2)),
                          ("barok", bar_image(k, a, 0.66, 0.94, k.main, 4)),
                          ("barhot", bar_image(k, a, 0.58, 1.02, k.accent, 5))):
            img[0].save(os.path.join(out, f"{name}-{i}.png"))
            data.append(f"{name}x[{i}] = {img[1]}; {name}y[{i}] = {img[2]};")
        # where its fragment starts: anywhere on screen
        data.append(f"sx[{i}] = {rr.uniform(-W / 2, W / 2):.0f}; sy[{i}] = {rr.uniform(-H / 2 + 90, H / 2 + 90):.0f};")
    used, main_at, gone_at = grid_thresholds()
    for i in range(len(used)):
        data.append(f"used[{i}] = {int(used[i])}; mainat[{i}] = {main_at[i]:.4f}; goneat[{i}] = {gone_at[i]:.4f};")
    for name, col, fill in (("cellmain", k.main, True), ("cellink", k.ink, True), ("cellfree", k.faint, False)):
        c = Image.new("RGBA", (CELL + 1, CELL + 1), (0, 0, 0, 0))
        dd = ImageDraw.Draw(c)
        (dd.rectangle if fill else lambda box, **kw: dd.rectangle(box, outline=kw["fill"]))([0, 0, CELL, CELL], fill=col + (255,))
        c.save(os.path.join(out, f"{name}.png"))
    # orbit: a vertical hairline that opens into the guide ellipse, 8 steps
    OR = int(R * 1.12)
    for i in range(8):
        im = Image.new("RGBA", (2 * OR + 8, 2 * OR + 8), (0, 0, 0, 0))
        dd = ImageDraw.Draw(im)
        c, ex = OR + 4, max(OR * ease(i / 7), 1)
        dd.ellipse([c - ex, c - OR, c + ex, c + OR], outline=k.dim + (255,), width=2)
        dd.ellipse([c - 4, c - 4, c + 4, c + 4], fill=k.ink + (255,))
        im.save(os.path.join(out, f"orbit-{i}.png"))
    f = k.mono(64)
    for dgt in range(10):
        im = Image.new("RGBA", (40, 80), (0, 0, 0, 0))
        ImageDraw.Draw(im).text((0, 0), str(dgt), font=f, fill=k.ink + (255,))
        im.save(os.path.join(out, f"digit-{dgt}.png"))

    # fullscreen decor under the frames
    img = Image.new("RGBA", (W, H), k.bg + (255,))
    d = ImageDraw.Draw(img)
    k.lattice(d)
    for x, y in ((40, 40), (W - 136, 40), (40, H - 136), (W - 136, H - 136)):
        k.regsquare(d, x, y)
    k.rulebank(d, 40, 300, 22, 120, seed=11)
    k.rulebank(d, W - 40, 300, 22, 120, seed=12, right=True)
    k.sideways(img, "SHELL REASSEMBLY", 190, 380, 15, k.dim)
    k.greebles(d, W - 380, H - 200, seed=9)
    d.line([(0, H - 70), (W, H - 70)], fill=k.faint)
    img.convert("RGB").save(os.path.join(out, "decor.png"))
    # subtitle and password bits as images (no font rendering in the initrd)
    def label(name, text, px, col):
        f = k.micro(px)
        b = f.getbbox(text)
        t = Image.new("RGBA", (b[2] + 4, b[3] + 6), (0, 0, 0, 0))
        ImageDraw.Draw(t).text((2, 2), text, font=f, fill=col + (255,))
        t.save(os.path.join(out, name))
    label("defrag.png", "DEFRAG", 16, k.dim)
    label("subtitle.png", "Reassembling host. Sectors reordering. Hold.", 18, k.ink)
    label("prompt.png", "PASSPHRASE", 18, k.main)
    b = Image.new("RGBA", (14, 14), (0, 0, 0, 0))
    ImageDraw.Draw(b).rectangle([0, 0, 13, 13], fill=k.main + (255,))
    b.save(os.path.join(out, "bullet.png"))
    f3 = lambda c: ", ".join("%.3f" % (v / 255) for v in c)
    script = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "theme.script")).read()
    for key, val in (("BG", f3(k.bg)), ("INK", f3(k.ink)), ("NBARS", len(bars)), ("NCELLS", len(used)),
                     ("GRID", f"gridx = {GRID_X}; gridy = {GRID_Y}; rows = {GRID_ROWS}; pitch = {CELL + GAP}; orbitr = {OR + 4};"),
                     ("DATA", "\n".join(data))):
        script = script.replace("@%s@" % key, str(val))
    open(os.path.join(out, "mrthn.script"), "w").write(script)
    # @THEMEDIR@ is replaced by the Nix build with the theme's store path
    open(os.path.join(out, "mrthn.plymouth"), "w").write(
        "[Plymouth Theme]\nName=MRTHN\nDescription=Runner defrag boot\nModuleName=script\n\n"
        "[script]\nImageDir=@THEMEDIR@\nScriptFile=@THEMEDIR@/mrthn.script\n")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("out")
    p.add_argument("--micro", required=True)
    p.add_argument("--mono", required=True)
    p.add_argument("--main", default="#7FD400")
    p.add_argument("--accent", default="#F2F2EE")
    p.add_argument("--bg", default="#050507")
    p.add_argument("--ink", default="#F2F2EE")
    p.add_argument("--only", choices=["grub", "plymouth"])
    a = p.parse_args()
    k = Kit(a)
    if a.only != "plymouth":
        grub(k, os.path.join(a.out, "grub"))
    if a.only != "grub":
        plymouth(k, os.path.join(a.out, "plymouth"))


if __name__ == "__main__":
    main()
