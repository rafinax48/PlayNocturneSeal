import pathlib
from PIL import Image

OUT_PATH = pathlib.Path("assets/buildings/props/sign_guild_crest.png")
W, H = 64, 64

# Style sheet palette
TRANSPARENT = (0, 0, 0, 0)
OUTLINE = (24, 20, 32, 255)
STEEL_LIGHT = (182, 194, 212, 255)
STEEL_MID = (132, 146, 168, 255)
STEEL_DARK = (76, 86, 104, 255)
GOLD_LIGHT = (232, 198, 112, 255)
GOLD_MID = (186, 148, 72, 255)
GOLD_DARK = (128, 96, 42, 255)
IRON_MID = (62, 68, 82, 255)
IRON_DARK = (40, 44, 54, 255)
PURPLE_MUTED = (94, 69, 112, 255)
PURPLE_DEEP = (45, 27, 70, 255)
WOOD_GRIP = (96, 62, 38, 255)


def set_px(px, x: int, y: int, col: tuple[int, int, int, int]) -> None:
    if 0 <= x < W and 0 <= y < H:
        px[x, y] = col


def draw_sword(px, flip_x: bool) -> None:
    # Diagonal sword from bottom-left to top-right
    for t in range(-18, 25):
        bx = 32 + t if not flip_x else 31 - t
        by = 32 - t
        if t >= -8:
            for ox, oy, col in [
                (0, 0, STEEL_MID),
                (-1 if not flip_x else 1, 0, STEEL_LIGHT),
                (0, 1, STEEL_DARK),
                (1 if not flip_x else -1, 1, OUTLINE),
                (-1 if not flip_x else 1, -1, OUTLINE),
            ]:
                set_px(px, bx + ox, by + oy, col)
    # Sharp tapered blade tip
    for step, col in [(25, STEEL_LIGHT), (26, STEEL_MID), (27, OUTLINE)]:
        tx = 32 + step if not flip_x else 31 - step
        ty = 32 - step
        set_px(px, tx, ty, col)
        if step == 25:
            set_px(px, tx + (-1 if not flip_x else 1), ty, OUTLINE)
            set_px(px, tx, ty + 1, STEEL_DARK)
        elif step == 26:
            set_px(px, tx + (-1 if not flip_x else 1), ty, OUTLINE)
            set_px(px, tx, ty + 1, OUTLINE)

    # Crossguard (perpendicular to blade around t = -10)
    gx = 32 - 10 if not flip_x else 31 + 10
    gy = 32 + 10
    for k in range(-6, 7):
        px_x = gx + (k if not flip_x else -k)
        px_y = gy + k
        set_px(px, px_x, px_y, GOLD_MID)
        set_px(px, px_x, px_y - 1, GOLD_LIGHT)
        set_px(px, px_x, px_y + 1, OUTLINE)

    # Grip & pommel (t = -11..-16)
    for t in range(-16, -10):
        hx = 32 + t if not flip_x else 31 - t
        hy = 32 - t
        set_px(px, hx, hy, WOOD_GRIP)
        set_px(px, hx + (-1 if not flip_x else 1), hy, OUTLINE)
        set_px(px, hx, hy + 1, OUTLINE)
    pmx = 32 - 17 if not flip_x else 31 + 17
    pmy = 32 + 17
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            set_px(px, pmx + dx, pmy + dy, GOLD_MID if (dx == 0 and dy == 0) else GOLD_DARK)


def inside_shield(x: int, y: int) -> bool:
    if y < 16 or y > 50:
        return False
    dx = abs(x - 31.5)
    if y <= 31:
        half_w = 13.5 - (1.0 if y == 16 else 0.0)
    else:
        t = (y - 31) / 19.0
        half_w = 13.5 * (1.0 - t * t * 0.92)
    return dx <= half_w


def main() -> None:
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    img = Image.new("RGBA", (W, H), TRANSPARENT)
    px = img.load()

    # 1. Crossed swords behind the shield
    draw_sword(px, False)
    draw_sword(px, True)

    # 2. Heater shield foreground
    for y in range(15, 52):
        for x in range(16, 48):
            if not inside_shield(x, y):
                continue
            # Check 1px outline
            is_edge = not (
                inside_shield(x - 1, y)
                and inside_shield(x + 1, y)
                and inside_shield(x, y - 1)
                and inside_shield(x, y + 1)
            )
            if is_edge:
                set_px(px, x, y, OUTLINE)
                continue

            # Outer gold trim (2px inset)
            is_trim = not (
                inside_shield(x - 2, y)
                and inside_shield(x + 2, y)
                and inside_shield(x, y - 2)
                and inside_shield(x, y + 2)
            )
            if is_trim:
                set_px(px, x, y, GOLD_LIGHT if y < 28 else GOLD_MID)
                continue

            # Quartered / vertical split dark iron + muted purple Guild field + central gold diamond star
            dx = abs(x - 31.5)
            dy = abs(y - 31.0)
            if dx + dy <= 5.5:
                set_px(px, x, y, GOLD_LIGHT if (x < 32 and y < 31) else GOLD_MID)
            elif dx <= 1.2 or dy <= 1.2:
                set_px(px, x, y, GOLD_DARK)
            elif (x < 32 and y < 31) or (x >= 32 and y >= 31):
                set_px(px, x, y, PURPLE_MUTED if (x + y) % 5 != 0 else PURPLE_DEEP)
            else:
                set_px(px, x, y, IRON_MID if y < 38 else IRON_DARK)

    img.save(OUT_PATH, format="PNG")
    print("WROTE_CREST:", OUT_PATH, img.size)


if __name__ == "__main__":
    main()
