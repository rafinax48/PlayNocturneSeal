import pathlib
import random
import numpy as np
from PIL import Image, ImageDraw

ART_DIR = pathlib.Path(r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787")
PIP_OUT = pathlib.Path("assets/sprites/npcs/merchant_pip.png")
PROP_DIR = pathlib.Path("assets/buildings/props")
PREVIEW_OUT = ART_DIR / "market_hall_pip_and_props_preview.png"


def add_outline(im: Image.Image, color: tuple[int, int, int, int] = (34, 22, 16, 255)) -> Image.Image:
    arr = np.array(im)
    alpha = arr[:, :, 3] > 128
    dilated = alpha.copy()
    h, w = alpha.shape
    for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
        ys = slice(max(0, dy), h + min(0, dy))
        xs = slice(max(0, dx), w + min(0, dx))
        src_y = slice(max(0, -dy), h + min(0, -dy))
        src_x = slice(max(0, -dx), w + min(0, -dx))
        dilated[ys, xs] |= alpha[src_y, src_x]
    arr[dilated & (~alpha)] = color
    return Image.fromarray(arr, mode="RGBA")


def build_pip_sheet() -> Image.Image:
    """
    Hand-crafted crisp 16-bit pixel-art NPC sprite for Pip (Night Market Merchant):
    - Olive-green feathered cap (topi berbulu)
    - Olive-green tunic & short traveler cloak (tunik hijau zaitun)
    - Patched brown leather crossbody satchel (tas selempang)
    - Small brass balance scale (timbangan kecil) in left hand + leather ledger in right hand
    """
    rng = random.Random(8200)
    f0 = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(f0)

    # Legs & boots (y = 49..60)
    d.rectangle([24, 49, 29, 56], fill=(64, 52, 44, 255))
    d.rectangle([34, 49, 39, 56], fill=(56, 46, 38, 255))
    d.rounded_rectangle([22, 56, 30, 61], radius=2, fill=(92, 56, 34, 255))
    d.rounded_rectangle([33, 56, 41, 61], radius=2, fill=(84, 50, 30, 255))
    d.line([23, 57, 29, 57], fill=(128, 84, 52, 255))
    d.line([34, 57, 40, 57], fill=(118, 78, 48, 255))

    # Short olive traveler cloak behind torso (y = 30..49)
    d.polygon([(19, 31), (44, 31), (46, 48), (17, 48)], fill=(68, 86, 56, 255))
    d.polygon([(20, 31), (26, 31), (22, 48), (17, 48)], fill=(54, 70, 44, 255))
    d.polygon([(38, 31), (44, 31), (46, 48), (41, 48)], fill=(86, 108, 70, 255))

    # Olive-green tunic torso & flared hem (y = 31..50)
    d.rounded_rectangle([23, 30, 40, 50], radius=3, fill=(88, 114, 68, 255))
    d.rectangle([25, 31, 31, 49], fill=(104, 132, 80, 255))
    # Cream shirt collar V
    d.polygon([(29, 30), (34, 30), (32, 34)], fill=(224, 208, 174, 255))
    # Tunic belt + brass buckle + leather satchel pouch on hip
    d.rectangle([23, 42, 40, 45], fill=(86, 54, 32, 255))
    d.rectangle([30, 42, 33, 45], fill=(214, 172, 74, 255))
    d.line([25, 31, 38, 44], fill=(108, 68, 38, 255), width=2)  # crossbody satchel strap
    d.rounded_rectangle([35, 43, 43, 51], radius=2, fill=(134, 86, 48, 255))
    d.line([36, 45, 42, 45], fill=(88, 54, 30, 255))
    d.rectangle([38, 46, 40, 48], fill=(220, 180, 78, 255))

    # Sleeves & hands
    d.rounded_rectangle([16, 32, 23, 42], radius=2, fill=(84, 108, 66, 255))
    d.rounded_rectangle([40, 32, 47, 42], radius=2, fill=(76, 98, 60, 255))
    d.ellipse([13, 39, 19, 44], fill=(232, 186, 146, 255))  # left hand holding scale
    d.ellipse([44, 39, 50, 44], fill=(228, 180, 140, 255))  # right hand holding ledger

    # Small brass balance scale (timbangan kecil) in screen-left hand (x=6..18, y=38..53)
    d.line([14, 39, 14, 43], fill=(214, 172, 68, 255))
    d.line([7, 43, 21, 43], fill=(238, 198, 88, 255))
    d.line([8, 43, 6, 49], fill=(184, 144, 58, 255))
    d.line([8, 43, 10, 49], fill=(184, 144, 58, 255))
    d.line([20, 43, 18, 49], fill=(184, 144, 58, 255))
    d.line([20, 43, 22, 49], fill=(184, 144, 58, 255))
    d.chord([5, 48, 11, 52], start=0, end=180, fill=(236, 192, 82, 255))
    d.chord([17, 48, 23, 52], start=0, end=180, fill=(236, 192, 82, 255))

    # Leather ledger book in screen-right hand (x=45..55, y=37..47)
    d.rectangle([45, 37, 54, 47], fill=(108, 62, 38, 255))
    d.line([46, 38, 53, 38], fill=(226, 210, 174, 255))
    d.rectangle([47, 40, 52, 44], fill=(138, 84, 50, 255))

    # Head, warm brown hair & friendly face (y = 14..30)
    d.rounded_rectangle([22, 16, 41, 30], radius=5, fill=(234, 188, 148, 255))
    d.ellipse([20, 21, 23, 25], fill=(224, 174, 134, 255))
    d.ellipse([40, 21, 43, 25], fill=(224, 174, 134, 255))
    # Cheek blush & chin shade
    d.point([(25, 25), (26, 25), (37, 25), (38, 25)], fill=(214, 144, 122, 255))
    d.line([25, 29, 38, 29], fill=(196, 146, 108, 255))
    # Hair peeking under cap
    d.rectangle([21, 17, 25, 24], fill=(96, 62, 38, 255))
    d.rectangle([38, 17, 42, 24], fill=(86, 54, 34, 255))
    # Eyes & smile
    d.rectangle([27, 21, 28, 24], fill=(38, 26, 20, 255))
    d.rectangle([35, 21, 36, 24], fill=(38, 26, 20, 255))
    d.point([(27, 21), (35, 21)], fill=(248, 244, 236, 255))
    d.line([30, 26, 33, 26], fill=(168, 96, 76, 255))

    # Feathered olive-green traveler cap (topi berbulu) (y = 6..18)
    d.polygon([(19, 17), (44, 17), (41, 11), (22, 11)], fill=(78, 104, 62, 255))
    d.polygon([(22, 12), (39, 12), (36, 8), (25, 8)], fill=(96, 124, 76, 255))
    d.rectangle([18, 16, 45, 19], fill=(60, 82, 48, 255))  # cap brim
    d.line([20, 15, 43, 15], fill=(164, 128, 66, 255))  # hat band
    # Bright cream plume feather curving up-right from left side of cap
    d.polygon([(24, 12), (18, 7), (14, 4), (19, 3), (25, 9)], fill=(238, 228, 202, 255))
    d.line([24, 11, 16, 4], fill=(198, 182, 148, 255))

    # Subtle fabric grain inside green cloak/tunic
    arr0 = np.array(f0)
    for y in range(30, 50):
        for x in range(18, 46):
            if arr0[y, x, 3] > 128 and arr0[y, x, 1] > arr0[y, x, 0] + 10:
                n = rng.randint(-6, 6)
                arr0[y, x, :3] = np.clip(arr0[y, x, :3].astype(np.int16) + n, 24, 240).astype(np.uint8)
    frame0 = add_outline(Image.fromarray(arr0, mode="RGBA"), (30, 20, 14, 255))

    # Frame 1 subtle breathing idle (upper torso/head down 1px, boots anchored)
    a0 = np.array(frame0)
    a1 = np.zeros_like(a0)
    a1[49:64, :] = a0[49:64, :]
    a1[1:50, :] = a0[0:49, :]
    frame1 = Image.fromarray(a1, mode="RGBA")

    sheet = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
    sheet.paste(frame0, (0, 0))
    sheet.paste(frame1, (64, 0))
    PIP_OUT.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(PIP_OUT, format="PNG")
    print("WROTE_PIP:", PIP_OUT, sheet.size)
    return sheet


def make_sign_scale_lantern() -> Image.Image:
    """64x48 carved dark-oak plaque with glowing brass lantern & balance scale emblem."""
    rng = random.Random(8201)
    arr = np.zeros((48, 64, 4), dtype=np.uint8)
    for y in range(7, 43):
        for x in range(5, 59):
            nx = abs(x - 31.5) / 27.0
            ny = abs(y - 24.5) / 18.0
            if nx * nx + ny * ny * 0.65 > 1.24:
                continue
            if nx > 0.92 or ny > 0.90 or nx * nx + ny * ny * 0.65 > 1.08:
                arr[y, x] = [152, 114, 58, 255]
            elif nx > 0.84 or ny > 0.82 or nx * nx + ny * ny * 0.65 > 0.94:
                arr[y, x] = [62, 38, 22, 255]
            else:
                plank = 1 if ((y // 7) % 2 == 0) else -1
                n = rng.randint(-5, 5) + plank * 6
                arr[y, x] = [max(46, 98 + n), max(30, 64 + int(n * 0.7)), max(18, 36 + int(n * 0.5)), 255]
    im = Image.fromarray(arr, mode="RGBA")
    d = ImageDraw.Draw(im)
    # Hanging rings
    for rx in (16, 47):
        d.rectangle([rx - 1, 3, rx + 1, 7], fill=(104, 112, 126, 255))
    # Balance scale frame & crossbar
    d.line([15, 16, 48, 16], fill=(224, 182, 74, 255), width=2)
    d.ellipse([29, 11, 34, 16], fill=(238, 198, 92, 255))
    d.line([18, 17, 13, 28], fill=(198, 156, 62, 255))
    d.line([18, 17, 23, 28], fill=(198, 156, 62, 255))
    d.line([45, 17, 40, 28], fill=(198, 156, 62, 255))
    d.line([45, 17, 50, 28], fill=(198, 156, 62, 255))
    d.chord([11, 27, 25, 34], start=0, end=180, fill=(232, 188, 78, 255))
    d.chord([38, 27, 52, 34], start=0, end=180, fill=(232, 188, 78, 255))
    # Center glowing golden lantern
    d.rectangle([28, 19, 35, 30], fill=(252, 206, 86, 255))
    d.rectangle([30, 21, 33, 28], fill=(255, 240, 174, 255))
    d.rectangle([27, 17, 36, 19], fill=(92, 62, 34, 255))
    d.rectangle([27, 30, 36, 32], fill=(92, 62, 34, 255))
    return add_outline(im, (30, 19, 14, 255))


def draw_basket_with_spice(d: ImageDraw.ImageDraw, cx: int, cy: int, w_half: int, h_b: int, spice_col: tuple[int, int, int], hi_col: tuple[int, int, int], rng: random.Random) -> None:
    # Conical mound of spice
    d.polygon([(cx - w_half + 1, cy), (cx, cy - h_b), (cx + w_half - 1, cy)], fill=spice_col + (255,))
    d.polygon([(cx - w_half + 4, cy), (cx, cy - h_b + 1), (cx + 2, cy)], fill=hi_col + (255,))
    # Tiny wooden scoop handle peeking out
    d.line([cx + 2, cy - h_b // 2, cx + w_half - 1, cy - h_b - 3], fill=(176, 128, 74, 255), width=2)
    # Woven wicker basket front
    d.polygon([(cx - w_half, cy), (cx + w_half, cy), (cx + w_half - 3, cy + h_b), (cx - w_half + 3, cy + h_b)], fill=(154, 108, 60, 255))
    d.rectangle([cx - w_half - 1, cy - 1, cx + w_half + 1, cy + 2], fill=(184, 134, 76, 255))
    for yy in range(cy + 3, cy + h_b, 3):
        for xx in range(cx - w_half + 3, cx + w_half - 3, 4):
            d.point([(xx, yy), (xx + 1, yy)], fill=(112, 74, 40, 255))
            if rng.random() < 0.5:
                d.point([(xx + 2, yy + 1)], fill=(178, 128, 72, 255))


def make_spice_baskets() -> Image.Image:
    """80x56 cluster of woven wicker baskets filled with colorful spices."""
    rng = random.Random(8202)
    im = Image.new("RGBA", (80, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    draw_basket_with_spice(d, 26, 22, 11, 13, (214, 158, 42), (242, 198, 78), rng)   # saffron
    draw_basket_with_spice(d, 52, 21, 11, 13, (192, 68, 46), (226, 104, 68), rng)    # paprika
    draw_basket_with_spice(d, 18, 36, 12, 14, (198, 122, 34), (232, 164, 62), rng)   # turmeric
    draw_basket_with_spice(d, 40, 38, 12, 14, (78, 128, 62), (112, 168, 86), rng)    # dried herbs
    draw_basket_with_spice(d, 62, 36, 11, 14, (206, 86, 48), (238, 128, 72), rng)    # chili
    return add_outline(im)


def make_skewer_cart() -> Image.Image:
    """80x80 wheeled wooden night-market skewer food cart (gerobak sate)."""
    rng = random.Random(8203)
    im = Image.new("RGBA", (80, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # Canopy poles
    d.rectangle([14, 18, 17, 48], fill=(92, 58, 34, 255))
    d.rectangle([62, 18, 65, 48], fill=(92, 58, 34, 255))

    # Striped canopy roof (muted burgundy, ochre, indigo)
    stripes = [(128, 60, 56), (168, 136, 78), (78, 88, 112)]
    for i in range(6):
        x0 = 8 + i * 11
        col = stripes[i % 3] + (255,)
        d.polygon([(x0, 22), (x0 + 11, 22), (x0 + 10, 8), (x0 + 1, 8)], fill=col)
        d.line([x0, 22, x0 + 10, 22], fill=(max(20, col[0] - 32), max(20, col[1] - 32), max(20, col[2] - 32), 255), width=2)

    # Hanging lantern under left eave
    d.line([19, 23, 19, 27], fill=(56, 46, 38, 255))
    d.rectangle([16, 27, 22, 34], fill=(246, 194, 78, 255))

    # Grill skewers & steaming soup pot on counter top (y = 37..46)
    d.rectangle([18, 40, 42, 46], fill=(58, 52, 52, 255))  # grill box
    d.rectangle([20, 41, 40, 44], fill=(224, 96, 38, 255))  # glowing charcoal bed
    for sx in range(21, 40, 4):
        d.line([sx, 36, sx + 1, 42], fill=(214, 184, 132, 255))
        d.rectangle([sx - 1, 37, sx + 2, 40], fill=(158, 76, 42, 255))  # roasted skewer meat
    # Steaming soup pot
    d.ellipse([45, 37, 58, 46], fill=(116, 122, 134, 255))
    d.ellipse([47, 38, 56, 42], fill=(216, 178, 104, 255))
    # Steam wisps
    for wx, wy in [(49, 32), (53, 29), (51, 34), (28, 32), (34, 30)]:
        d.ellipse([wx, wy, wx + 3, wy + 2], fill=(226, 224, 218, 180))
    # Condiment bottles
    d.rectangle([60, 38, 63, 45], fill=(184, 72, 56, 255))
    d.rectangle([64, 39, 67, 45], fill=(214, 182, 82, 255))

    # Cart body & push handles
    d.line([4, 46, 14, 50], fill=(112, 70, 40, 255), width=3)
    d.rectangle([12, 45, 69, 62], fill=(138, 88, 50, 255))
    d.rectangle([10, 44, 71, 47], fill=(166, 112, 66, 255))
    for py in (50, 55, 60):
        d.line([13, py, 68, py], fill=(92, 56, 32, 255))
    # Side leg & big spoked wooden wheel
    d.rectangle([58, 62, 62, 75], fill=(98, 62, 36, 255))
    wx, wy, wr = 32, 66, 10
    d.ellipse([wx - wr, wy - wr, wx + wr, wy + wr], outline=(108, 68, 38, 255), width=3)
    for ang in (0, 45, 90, 135):
        rad = np.deg2rad(ang)
        dx, dy = int(round(np.cos(rad) * (wr - 1))), int(round(np.sin(rad) * (wr - 1)))
        d.line([wx - dx, wy - dy, wx + dx, wy + dy], fill=(132, 84, 48, 255))
    d.ellipse([wx - 2, wy - 2, wx + 2, wy + 2], fill=(176, 128, 76, 255))

    _ = rng
    return add_outline(im)


def make_fabric_rolls() -> Image.Image:
    """64x64 basket & wooden rack holding rolled bolts of muted colored fabric."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    rolls = [
        (13, 14, 24, 42, (138, 62, 62), (178, 92, 88)),   # faded crimson
        (23, 10, 34, 42, (74, 88, 122), (108, 126, 166)), # dusty indigo
        (33, 13, 44, 42, (166, 132, 64), (206, 174, 96)), # muted ochre
        (43, 17, 54, 42, (86, 114, 76), (122, 154, 106)), # olive sage
    ]
    for x0, y0, x1, y1, body_c, hi_c in rolls:
        d.rounded_rectangle([x0, y0, x1, y1], radius=3, fill=body_c + (255,))
        d.rectangle([x0 + 2, y0 + 2, x0 + 5, y1 - 2], fill=hi_c + (255,))
        d.ellipse([x0, y0, x1, y0 + 6], fill=hi_c + (255,))
        d.ellipse([x0 + 3, y0 + 2, x1 - 3, y0 + 4], fill=(body_c[0] - 22, body_c[1] - 22, body_c[2] - 20, 255))
    # Woven wicker base basket holding the rolls
    d.polygon([(9, 38), (56, 38), (52, 58), (13, 58)], fill=(154, 108, 60, 255))
    d.rectangle([8, 37, 57, 40], fill=(184, 134, 76, 255))
    for yy in range(42, 57, 4):
        d.line([12, yy, 53, yy], fill=(108, 72, 38, 255))
    return add_outline(im)


def make_jewelry_scale() -> Image.Image:
    """64x56 velvet jewelry display box beside an ornate brass balance scale."""
    im = Image.new("RGBA", (64, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Velvet jewelry box (left x=6..34, y=28..48)
    d.rectangle([6, 28, 34, 48], fill=(102, 60, 36, 255))
    d.rectangle([9, 31, 31, 45], fill=(64, 44, 72, 255))  # muted plum velvet
    gems = [(13, 35, (218, 76, 86)), (20, 34, (86, 178, 214)), (26, 36, (104, 206, 128)), (16, 41, (238, 198, 76)), (24, 41, (226, 136, 216))]
    for gx, gy, col in gems:
        d.rectangle([gx - 1, gy - 1, gx + 2, gy + 2], fill=col + (255,))
        d.point([(gx, gy - 1)], fill=(252, 248, 232, 255))

    # Tall brass tabletop balance scale (right x=34..60, y=10..48)
    d.rounded_rectangle([40, 44, 54, 49], radius=2, fill=(178, 136, 52, 255))
    d.rectangle([46, 14, 48, 45], fill=(224, 182, 74, 255))
    d.ellipse([44, 10, 50, 15], fill=(244, 206, 98, 255))
    d.line([36, 17, 58, 17], fill=(238, 198, 86, 255), width=2)
    d.line([37, 18, 33, 30], fill=(192, 150, 56, 255))
    d.line([37, 18, 41, 30], fill=(192, 150, 56, 255))
    d.line([57, 18, 53, 30], fill=(192, 150, 56, 255))
    d.line([57, 18, 61, 30], fill=(192, 150, 56, 255))
    d.chord([32, 29, 42, 34], start=0, end=180, fill=(236, 194, 82, 255))
    d.chord([52, 29, 62, 34], start=0, end=180, fill=(236, 194, 82, 255))
    return add_outline(im)


def _draw_crate(d: ImageDraw.ImageDraw, x0: int, y0: int, s: int) -> None:
    d.rectangle([x0, y0, x0 + s, y0 + s], fill=(138, 92, 54, 255))
    d.rectangle([x0 + 3, y0 + 3, x0 + s - 3, y0 + s - 3], fill=(116, 74, 42, 255))
    d.line([x0 + 3, y0 + 3, x0 + s - 3, y0 + s - 3], fill=(148, 98, 58, 255), width=2)
    d.rectangle([x0, y0, x0 + s, y0 + s], outline=(84, 52, 30, 255), width=2)
    for mx in (x0 + 2, x0 + s - 2):
        for my in (y0 + 2, y0 + s - 2):
            d.point([(mx, my)], fill=(64, 68, 76, 255))


def make_crates_stack() -> Image.Image:
    """64x64 asymmetric stack of 3 weathered wooden cargo crates."""
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    _draw_crate(d, 7, 33, 24)
    _draw_crate(d, 32, 37, 22)
    _draw_crate(d, 15, 11, 22)
    return add_outline(im)


def make_barrels_sack() -> Image.Image:
    """64x56 pair of iron-hooped wooden barrels beside a tied burlap spice sack."""
    im = Image.new("RGBA", (64, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for bx, by, bw, bh in [(6, 16, 20, 32), (24, 20, 18, 29)]:
        d.rounded_rectangle([bx, by, bx + bw, by + bh], radius=5, fill=(128, 82, 46, 255))
        d.ellipse([bx + 1, by - 1, bx + bw - 1, by + 6], fill=(154, 102, 60, 255))
        for lx in range(bx + 4, bx + bw - 2, 4):
            d.line([lx, by + 5, lx, by + bh - 2], fill=(86, 52, 28, 255))
        for hy in (by + 7, by + bh - 8):
            d.rectangle([bx, hy, bx + bw, hy + 3], fill=(64, 68, 78, 255))
            d.line([bx + 2, hy, bx + bw - 2, hy], fill=(122, 130, 146, 255))
    # Tied burlap spice sack on right
    d.rounded_rectangle([40, 27, 57, 49], radius=6, fill=(172, 142, 98, 255))
    d.polygon([(43, 28), (54, 28), (52, 21), (45, 21)], fill=(182, 152, 108, 255))
    d.rectangle([44, 26, 53, 29], fill=(92, 58, 34, 255))
    return add_outline(im)


def make_spice_jars() -> Image.Image:
    """64x48 cluster of glass spice jars, ceramic mortar & pestle, and open pouch."""
    im = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    jars = [(9, 18, (214, 154, 42)), (20, 14, (194, 66, 48)), (31, 20, (82, 138, 66))]
    for jx, jy, scol in jars:
        d.rectangle([jx, jy, jx + 8, 40], fill=(166, 188, 198, 255))
        d.rectangle([jx + 1, jy + 8, jx + 7, 39], fill=scol + (255,))
        d.rectangle([jx + 2, jy - 3, jx + 6, jy + 1], fill=(142, 96, 54, 255))
    # Mortar & pestle
    d.chord([41, 26, 57, 42], start=0, end=180, fill=(134, 136, 142, 255))
    d.ellipse([41, 28, 57, 34], fill=(96, 98, 104, 255))
    d.line([48, 30, 56, 18], fill=(164, 168, 174, 255), width=3)
    return add_outline(im)


def make_bunting_cloth() -> Image.Image:
    """80x32 sagging dark rope with 7 muted medieval cloth triangle pennants."""
    im = Image.new("RGBA", (80, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cols = [(134, 58, 58), (74, 86, 118), (168, 134, 72), (82, 112, 72)]
    pts = []
    for x in range(2, 78):
        t = (x - 40.0) / 38.0
        y = int(round(12.0 - 7.0 * (t * t)))
        pts.append((x, y))
    for i in range(7):
        x0 = 6 + i * 10
        x1 = x0 + 9
        xm = (x0 + x1) // 2
        y_top = pts[min(len(pts) - 1, x0)][1]
        y_bot = y_top + 14
        col = cols[i % 4] + (255,)
        d.polygon([(x0, y_top), (x1, y_top), (xm, y_bot)], fill=col)
        d.line([x0 + 1, y_top + 1, xm, y_bot - 1], fill=(min(255, col[0] + 24), min(255, col[1] + 24), min(255, col[2] + 24), 255))
    d.line(pts, fill=(64, 46, 32, 255), width=2)
    return add_outline(im, (34, 24, 18, 255))


def make_bench() -> Image.Image:
    """64x40 weathered oak visitor bench."""
    im = Image.new("RGBA", (64, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Legs & cross-stretcher
    d.rectangle([10, 20, 15, 36], fill=(96, 62, 36, 255))
    d.rectangle([48, 20, 53, 36], fill=(96, 62, 36, 255))
    d.rectangle([14, 28, 49, 31], fill=(82, 52, 30, 255))
    # Plank seat
    d.polygon([(8, 12), (55, 12), (59, 20), (4, 20)], fill=(154, 104, 60, 255))
    d.rectangle([4, 18, 59, 22], fill=(122, 78, 44, 255))
    d.line([8, 16, 56, 16], fill=(112, 72, 40, 255))
    return add_outline(im)


def main() -> None:
    PROP_DIR.mkdir(parents=True, exist_ok=True)
    pip = build_pip_sheet()

    props = [
        ("sign_market_scale_lantern.png", make_sign_scale_lantern()),
        ("prop_market_spice_baskets.png", make_spice_baskets()),
        ("prop_market_skewer_cart.png", make_skewer_cart()),
        ("prop_market_fabric_rolls.png", make_fabric_rolls()),
        ("prop_market_jewelry_scale.png", make_jewelry_scale()),
        ("prop_market_crates_stack.png", make_crates_stack()),
        ("prop_market_barrels_sack.png", make_barrels_sack()),
        ("prop_market_spice_jars.png", make_spice_jars()),
        ("prop_market_bunting_cloth.png", make_bunting_cloth()),
        ("prop_market_bench.png", make_bench()),
    ]
    for fname, im in props:
        out_path = PROP_DIR / fname
        im.save(out_path, format="PNG")
        print(f"  WROTE {out_path} {im.size}")

    # Dark checkerboard QA preview
    pw, ph = 1140, 460
    prev = Image.new("RGBA", (pw, ph), (28, 28, 36, 255))
    pa = np.array(prev)
    yy, xx = np.indices((ph, pw))
    checker = ((xx // 16 + yy // 16) % 2) == 0
    pa[checker] = [38, 36, 48, 255]
    pa[~checker] = [24, 22, 30, 255]
    prev = Image.fromarray(pa, mode="RGBA")

    pz_pip = pip.resize((256, 128), Image.Resampling.NEAREST)
    prev.paste(pz_pip, (16, 20), pz_pip)

    for idx, (_fname, pim) in enumerate(props):
        col = idx % 5
        row = idx // 5
        scale_f = 2 if max(pim.size) <= 80 else 1
        pz = pim.resize((pim.width * scale_f, pim.height * scale_f), Image.Resampling.NEAREST)
        x = 292 + col * 168 + (160 - pz.width) // 2
        y = 18 + row * 218 + (200 - pz.height) // 2
        prev.paste(pz, (x, y), pz)

    prev.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT)


if __name__ == "__main__":
    main()
