import pathlib
import random
import numpy as np
from PIL import Image

OUT_PATH = pathlib.Path("assets/buildings/textures/door_apothecary_oak_arched.png")
PREVIEW_OUT = pathlib.Path(
    r"C:\Users\HERITAGE\.gemini\antigravity\brain\34008e0e-88ad-4812-9534-610d0b613787\apothecary_door_tex_preview.png"
)
SIZE = 64


def build_arched_oak_door() -> Image.Image:
    """
    Crisp 64x64 RGBA pixel-art arched oak door with vertical planks, dark iron hinge straps,
    bright iron studs/rivets, wrought-iron ring handle, and transparent top arch corners.
    """
    rng = random.Random(5091)
    arr = np.zeros((SIZE, SIZE, 4), dtype=np.uint8)

    cx = 31.5
    arch_center_y = 22.0
    arch_r = 28.5
    left_x = 3
    right_x = 60

    plank_bounds = [3, 14, 26, 37, 49, 61]
    plank_shades = [
        (114, 78, 50),
        (128, 88, 56),
        (106, 72, 46),
        (122, 83, 53),
        (110, 75, 48),
    ]

    for y in range(2, SIZE):
        for x in range(left_x, right_x + 1):
            # Arch silhouette for y <= arch_center_y
            if y < arch_center_y:
                dx = x - cx
                dy = arch_center_y - y
                dist = (dx * dx + dy * dy) ** 0.5
                if dist > arch_r:
                    continue
                is_outer_arch = dist >= (arch_r - 1.5)
            else:
                is_outer_arch = (x == left_x or x == right_x)

            if is_outer_arch or y >= SIZE - 2:
                arr[y, x] = [24, 20, 18, 255]  # crisp 1px dark perimeter outline
                continue

            # Identify vertical plank index
            p_idx = 0
            is_plank_seam = False
            for idx in range(len(plank_bounds) - 1):
                if plank_bounds[idx] <= x < plank_bounds[idx + 1]:
                    p_idx = idx
                    if x == plank_bounds[idx] and idx > 0:
                        is_plank_seam = True
                    break

            if is_plank_seam:
                arr[y, x] = [44, 30, 21, 255]
                continue

            br, bg, bb = plank_shades[p_idx]
            grain = rng.randint(-6, 6)
            # Subtle vertical wood fiber streak
            if ((x * 7 + y // 3) % 11) == 0:
                grain -= 8
            elif ((x * 5 + y // 4) % 13) == 0:
                grain += 6
            # Slight weathering darker near bottom threshold & arch edge
            wear = -10 if y > 54 else 0
            r = max(36, min(176, br + grain + wear))
            g = max(24, min(132, bg + int(grain * 0.75) + wear))
            b = max(16, min(92, bb + int(grain * 0.55) + wear))
            arr[y, x] = [r, g, b, 255]

    # Two horizontal wrought-iron hinge straps with bright iron studs (pintu kayu berpaku)
    for strap_y0 in (24, 45):
        strap_y1 = strap_y0 + 5
        for y in range(strap_y0, strap_y1):
            for x in range(left_x + 2, right_x - 3):
                if y == strap_y0:
                    arr[y, x] = [74, 78, 90, 255]
                elif y == strap_y1 - 1:
                    arr[y, x] = [22, 24, 30, 255]
                else:
                    arr[y, x] = [42, 46, 56, 255]
        # Bright iron rivets along strap
        for sx in (8, 17, 29, 40, 52):
            arr[strap_y0 + 1 : strap_y0 + 3, sx : sx + 2] = [166, 176, 198, 255]
            arr[strap_y0 + 3, sx : sx + 2] = [28, 30, 38, 255]

    # Extra perimeter studs along top arch & bottom rail (authentic medieval studded oak door)
    arch_studs = [(14, 15), (22, 8), (31, 6), (41, 8), (49, 15), (10, 57), (22, 57), (41, 57), (53, 57)]
    for sx, sy in arch_studs:
        if arr[sy, sx, 3] == 255:
            arr[sy : sy + 2, sx : sx + 2] = [156, 166, 188, 255]

    # Wrought-iron ring handle on right leaf (around x=47, y=35..41)
    hx, hy = 47, 37
    arr[hy - 3 : hy, hx - 1 : hx + 2] = [40, 44, 54, 255]
    arr[hy - 2, hx] = 172
    arr[hy - 2, hx + 1] = 182
    for dy in range(-2, 4):
        for dx in range(-3, 4):
            d2 = dx * dx + dy * dy
            if 4 <= d2 <= 9:
                arr[hy + 2 + dy, hx + dx] = [152, 162, 184, 255] if dy <= 0 else [78, 84, 98, 255]

    return Image.fromarray(arr, mode="RGBA")


def main() -> None:
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    door = build_arched_oak_door()
    door.save(OUT_PATH, format="PNG")
    print("WROTE:", OUT_PATH, door.size)

    prev = Image.new("RGBA", (SIZE * 4, SIZE * 4), (26, 24, 34, 255))
    dz = door.resize((SIZE * 4, SIZE * 4), Image.Resampling.NEAREST)
    prev.paste(dz, (0, 0), dz)
    prev.save(PREVIEW_OUT, format="PNG")
    print("WROTE_PREVIEW:", PREVIEW_OUT)


if __name__ == "__main__":
    main()
