from pathlib import Path
from PIL import Image

TARGETS = {
    "prop_fountain.png": 96,
    "prop_streetlamp.png": 102,
    "prop_barrels.png": 52,
    "prop_stall.png": 74,
    "prop_night_tree.png": 168,
}

PROPS_DIR = Path("assets/textures/hd2d/props")


def resample_crisp_pixel_art(path: Path, target_h: int) -> tuple[tuple[int, int], tuple[int, int], int]:
    im = Image.open(path).convert("RGBA")
    orig_size = im.size
    ow, oh = orig_size
    target_w = max(1, round(ow * (target_h / float(oh))))

    rgb = im.convert("RGB").resize((target_w, target_h), Image.Resampling.LANCZOS)
    alpha = im.getchannel("A").resize((target_w, target_h), Image.Resampling.BILINEAR)

    # Crisp alpha cutout
    alpha_clean = alpha.point(lambda a: 255 if a >= 120 else 0)

    # Quantize opaque RGB to 36 colors without dither for crisp HD-2D pixel-art outlines
    quantized = rgb.quantize(colors=36, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    out = quantized.convert("RGBA")
    out.putalpha(alpha_clean)

    # Zero out fully transparent RGB pixels to avoid fringe bleeding
    px = out.load()
    opaque_count = 0
    for y in range(target_h):
        for x in range(target_w):
            r, g, b, a = px[x, y]
            if a == 0:
                px[x, y] = (0, 0, 0, 0)
            else:
                opaque_count += 1

    out.save(path, format="PNG")
    return orig_size, out.size, opaque_count


def main() -> None:
    for name, th in TARGETS.items():
        p = PROPS_DIR / name
        if not p.exists():
            raise FileNotFoundError(f"Missing prop texture: {p}")
        before, after, opaque = resample_crisp_pixel_art(p, th)
        print(f"{name}: {before} -> {after} (opaque_px={opaque})")
        if opaque <= 0:
            raise RuntimeError(f"{name} became fully transparent")


if __name__ == "__main__":
    main()
