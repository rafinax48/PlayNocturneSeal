#!/usr/bin/env python3
"""Generate dark-anime/occult pixel-art sprites and tileset for Nocturne Seal."""

from __future__ import annotations

import subprocess
import sys
import tempfile
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
STITCH = ROOT / ".agents" / "skills" / "sprite-forge" / "scripts" / "stitch_spritesheet.py"


def px(img: Image.Image, x: int, y: int, col: tuple[int, int, int, int]) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), col)


def rect(img: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple[int, int, int, int]) -> None:
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px(img, x, y, col)


def add_outline(img: Image.Image, outline_col: tuple[int, int, int, int] = (16, 10, 26, 255)) -> Image.Image:
    out = img.copy()
    w, h = img.size
    src = img.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] > 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 20:
                    out.putpixel((x, y), outline_col)
                    break
    return out


def draw_kuroha_frame(bob: int, scarf_dy: int, left_foot_dy: int, right_foot_dy: int, coat_sway: int) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))

    # Palette
    hair_hi = (224, 216, 242, 255)
    hair_mid = (168, 152, 204, 255)
    hair_dk = (92, 78, 128, 255)
    skin = (248, 224, 218, 255)
    skin_sh = (218, 182, 178, 255)
    eye = (255, 42, 86, 255)
    eye_hi = (255, 225, 232, 255)
    scarf = (224, 34, 68, 255)
    scarf_dk = (152, 20, 48, 255)
    coat = (36, 28, 56, 255)
    coat_dk = (23, 17, 38, 255)
    trim = (146, 84, 238, 255)
    ribbon = (240, 48, 82, 255)
    boot = (26, 20, 38, 255)
    gold = (242, 198, 92, 255)

    y0 = bob

    # Flowing crimson scarf tail behind left
    rect(img, 5, 16 + y0 + scarf_dy, 9, 18 + y0 + scarf_dy, scarf_dk)
    rect(img, 7, 15 + y0 + scarf_dy // 2, 11, 17 + y0 + scarf_dy // 2, scarf)
    px(img, 4, 17 + y0 + scarf_dy, scarf_dk)

    # Legs & boots
    rect(img, 12, 25 + left_foot_dy, 14, 28 + left_foot_dy, boot)
    rect(img, 17, 25 + right_foot_dy, 19, 28 + right_foot_dy, boot)
    px(img, 13, 25 + left_foot_dy, skin_sh)
    px(img, 18, 25 + right_foot_dy, skin_sh)

    # Coat / Exorcist hakama skirt
    rect(img, 11, 17 + y0, 20, 22 + y0, coat)
    rect(img, 10 + coat_sway, 21 + y0, 21 + coat_sway, 25 + y0, coat_dk)
    rect(img, 12, 18 + y0, 19, 21 + y0, coat)
    # Violet occult trim along coat hem
    rect(img, 10 + coat_sway, 25 + y0, 21 + coat_sway, 25 + y0, trim)
    # Gold clasp on chest
    px(img, 15, 18 + y0, gold)
    px(img, 16, 18 + y0, gold)

    # Sleeves / hands
    rect(img, 9, 17 + y0, 10, 21 + y0, coat_dk)
    rect(img, 21, 17 + y0, 22, 21 + y0, coat_dk)
    px(img, 9, 22 + y0, skin)
    px(img, 22, 22 + y0, skin)

    # Scarf collar around neck
    rect(img, 11, 15 + y0, 20, 17 + y0, scarf)
    rect(img, 12, 16 + y0, 19, 17 + y0, scarf_dk)

    # Head & face
    rect(img, 11, 7 + y0, 20, 14 + y0, skin)
    rect(img, 11, 13 + y0, 20, 14 + y0, skin_sh)

    # Glowing crimson anime eyes
    px(img, 13, 11 + y0, eye)
    px(img, 13, 12 + y0, eye)
    px(img, 13, 11 + y0, eye_hi)
    px(img, 14, 12 + y0, eye)
    px(img, 18, 11 + y0, eye)
    px(img, 18, 12 + y0, eye)
    px(img, 18, 11 + y0, eye_hi)
    px(img, 17, 12 + y0, eye)

    # Silver-lavender anime hair
    rect(img, 11, 4 + y0, 20, 8 + y0, hair_mid)
    rect(img, 12, 4 + y0, 19, 6 + y0, hair_hi)
    rect(img, 10, 6 + y0, 11, 13 + y0, hair_dk)
    rect(img, 20, 6 + y0, 21, 13 + y0, hair_dk)
    px(img, 10, 14 + y0, hair_mid)
    px(img, 21, 14 + y0, hair_mid)
    # Bangs
    rect(img, 12, 8 + y0, 14, 9 + y0, hair_mid)
    rect(img, 17, 8 + y0, 19, 9 + y0, hair_mid)
    px(img, 15, 9 + y0, hair_hi)
    px(img, 16, 9 + y0, hair_hi)

    # Crimson shrine hair ribbon
    rect(img, 9, 5 + y0, 11, 7 + y0, ribbon)
    px(img, 8, 6 + y0, scarf_dk)

    return add_outline(img)


def draw_wisp_frame(bob: int, flame_shift: int) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    outer = (84, 48, 138, 255)
    core = (142, 76, 214, 255)
    hi = (206, 132, 255, 255)
    eye = (255, 62, 118, 255)
    horn = (42, 26, 68, 255)

    y = bob
    # Flame tip
    rect(img, 14 + flame_shift, 4 + y, 17 + flame_shift, 7 + y, hi)
    rect(img, 13, 7 + y, 18, 10 + y, core)
    # Body
    rect(img, 9, 10 + y, 22, 20 + y, outer)
    rect(img, 11, 11 + y, 20, 18 + y, core)
    # Tail wisps
    rect(img, 11, 21 + y, 14, 24 + y, outer)
    rect(img, 17, 21 + y, 20, 23 + y, outer)
    px(img, 12 - flame_shift, 25 + y, core)
    # Small shadow horns
    rect(img, 9, 7 + y, 10, 10 + y, horn)
    rect(img, 21, 7 + y, 22, 10 + y, horn)
    # Eyes
    rect(img, 12, 14 + y, 13, 16 + y, eye)
    rect(img, 18, 14 + y, 19, 16 + y, eye)
    return add_outline(img)


def draw_acolyte_frame(bob: int, sway: int) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    robe = (54, 30, 78, 255)
    robe_dk = (34, 18, 52, 255)
    hood = (42, 22, 64, 255)
    void = (14, 8, 22, 255)
    eye = (255, 48, 82, 255)
    sigil = (242, 190, 74, 255)

    y = bob
    # Robe
    rect(img, 9 + sway, 15 + y, 22 + sway, 26 + y, robe)
    rect(img, 8 + sway, 22 + y, 23 + sway, 27 + y, robe_dk)
    rect(img, 10 + sway, 26 + y, 21 + sway, 27 + y, (186, 36, 68, 255))
    # Hood
    rect(img, 10, 7 + y, 21, 15 + y, hood)
    rect(img, 12, 5 + y, 19, 7 + y, robe)
    # Face shadow
    rect(img, 12, 9 + y, 19, 14 + y, void)
    # Glowing eyes
    px(img, 14, 11 + y, eye)
    px(img, 17, 11 + y, eye)
    # Occult chest sigil
    px(img, 15 + sway, 18 + y, sigil)
    px(img, 16 + sway, 19 + y, sigil)
    px(img, 15 + sway, 20 + y, sigil)
    px(img, 14 + sway, 19 + y, sigil)
    return add_outline(img)


def draw_oni_frame(bob: int, step: int) -> Image.Image:
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    skin = (158, 34, 52, 255)
    skin_dk = (104, 20, 36, 255)
    armor = (44, 34, 62, 255)
    armor_hi = (78, 62, 106, 255)
    horn = (232, 220, 198, 255)
    horn_sh = (182, 166, 144, 255)
    eye = (255, 212, 64, 255)
    crimson = (224, 48, 72, 255)

    y = bob
    # Legs
    rect(img, 15, 34 + step, 20, 42 + step, skin_dk)
    rect(img, 27, 34 - step, 32, 42 - step, skin_dk)
    rect(img, 14, 39 + step, 20, 43 + step, armor)
    rect(img, 27, 39 - step, 33, 43 - step, armor)

    # Heavy torso & shoulder plates
    rect(img, 12, 17 + y, 35, 34 + y, skin)
    rect(img, 14, 21 + y, 33, 33 + y, skin_dk)
    rect(img, 13, 27 + y, 34, 34 + y, armor)
    rect(img, 8, 17 + y, 14, 24 + y, armor)
    rect(img, 33, 17 + y, 39, 24 + y, armor)
    rect(img, 9, 17 + y, 13, 19 + y, armor_hi)
    rect(img, 34, 17 + y, 38, 19 + y, armor_hi)
    # Fist gauntlets
    rect(img, 8, 25 + y, 12, 31 + y, skin_dk)
    rect(img, 35, 25 + y, 39, 31 + y, skin_dk)

    # Head
    rect(img, 16, 10 + y, 31, 20 + y, skin)
    rect(img, 17, 17 + y, 30, 20 + y, crimson)
    # Curved ivory horns
    rect(img, 14, 6 + y, 17, 11 + y, horn)
    rect(img, 12, 4 + y, 15, 7 + y, horn_sh)
    rect(img, 30, 6 + y, 33, 11 + y, horn)
    rect(img, 32, 4 + y, 35, 7 + y, horn_sh)
    # Fierce golden eyes + tusk glints
    rect(img, 19, 13 + y, 21, 15 + y, eye)
    rect(img, 26, 13 + y, 28, 15 + y, eye)
    px(img, 19, 18 + y, horn)
    px(img, 28, 18 + y, horn)
    return add_outline(img)


def draw_kitsune_frame(bob: int, tail_shift: int) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    fur = (232, 224, 246, 255)
    fur_sh = (168, 152, 206, 255)
    jade = (84, 232, 186, 255)
    crimson = (232, 46, 86, 255)
    y = bob
    # Twin phantom tails
    rect(img, 5, 16 + y + tail_shift, 10, 22 + y + tail_shift, fur_sh)
    rect(img, 4, 15 + y + tail_shift, 7, 18 + y + tail_shift, jade)
    rect(img, 21, 16 + y - tail_shift, 26, 22 + y - tail_shift, fur_sh)
    rect(img, 24, 15 + y - tail_shift, 27, 18 + y - tail_shift, jade)
    # Robed fox body
    rect(img, 11, 16 + y, 20, 26 + y, (46, 34, 72, 255))
    rect(img, 12, 17 + y, 19, 24 + y, fur_sh)
    # Fox mask head + ears
    rect(img, 10, 8 + y, 21, 16 + y, fur)
    rect(img, 10, 4 + y, 12, 8 + y, fur)
    rect(img, 19, 4 + y, 21, 8 + y, fur)
    px(img, 11, 6 + y, crimson)
    px(img, 20, 6 + y, crimson)
    rect(img, 12, 11 + y, 14, 12 + y, crimson)
    rect(img, 17, 11 + y, 19, 12 + y, crimson)
    px(img, 15, 14 + y, jade)
    px(img, 16, 14 + y, jade)
    return add_outline(img)


def draw_crow_frame(bob: int, wing_dy: int) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    feather = (34, 30, 52, 255)
    wing = (54, 46, 82, 255)
    beak = (182, 172, 204, 255)
    eye = (255, 68, 106, 255)
    y = bob
    # Wings
    rect(img, 4, 11 + y + wing_dy, 11, 17 + y + wing_dy, wing)
    rect(img, 20, 11 + y + wing_dy, 27, 17 + y + wing_dy, wing)
    # Body & tail
    rect(img, 11, 11 + y, 20, 22 + y, feather)
    rect(img, 13, 22 + y, 18, 26 + y, wing)
    # Head & sharp beak
    rect(img, 12, 6 + y, 19, 12 + y, feather)
    rect(img, 18, 9 + y, 23, 11 + y, beak)
    px(img, 16, 8 + y, eye)
    px(img, 14, 8 + y, eye)
    return add_outline(img)


def draw_samurai_frame(bob: int, step: int) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    bone = (228, 220, 206, 255)
    armor = (44, 36, 62, 255)
    crimson = (196, 36, 62, 255)
    eye = (114, 242, 255, 255)
    y = bob
    # Legs
    rect(img, 12, 23 + step, 14, 28 + step, bone)
    rect(img, 17, 23 - step, 19, 28 - step, bone)
    # Armored ribcage
    rect(img, 11, 14 + y, 20, 23 + y, armor)
    rect(img, 13, 16 + y, 18, 21 + y, crimson)
    # Katana
    rect(img, 22, 10 + y, 24, 22 + y, (196, 208, 224, 255))
    rect(img, 21, 18 + y, 25, 19 + y, (236, 188, 72, 255))
    # Skull & Kabuto crest
    rect(img, 12, 7 + y, 19, 13 + y, bone)
    rect(img, 10, 5 + y, 21, 8 + y, armor)
    px(img, 15, 3 + y, (236, 188, 72, 255))
    px(img, 16, 3 + y, (236, 188, 72, 255))
    px(img, 13, 10 + y, eye)
    px(img, 18, 10 + y, eye)
    return add_outline(img)


def draw_lantern_frame(bob: int, flame: int) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    paper = (224, 206, 188, 255)
    frame_c = (44, 24, 48, 255)
    fire = (255, 164, 58, 255)
    tongue = (255, 62, 104, 255)
    y = bob
    rect(img, 10, 6 + y, 21, 8 + y, frame_c)
    rect(img, 9, 8 + y, 22, 21 + y, paper)
    rect(img, 10, 21 + y, 21, 23 + y, frame_c)
    # Ghostly slit eyes & hanging tongue
    rect(img, 12, 11 + y, 14, 13 + y, fire)
    rect(img, 17, 11 + y, 19, 13 + y, fire)
    rect(img, 11, 16 + y, 20, 17 + y, (32, 18, 38, 255))
    rect(img, 14 + flame, 18 + y, 16 + flame, 27 + y, tongue)
    return add_outline(img)


def draw_tengu_frame(bob: int, wing_dy: int) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    wing = (28, 22, 42, 255)
    cloak = (168, 28, 52, 255)
    skin = (218, 54, 72, 255)
    gold = (242, 196, 78, 255)
    y = bob
    rect(img, 3, 12 + y + wing_dy, 10, 21 + y + wing_dy, wing)
    rect(img, 21, 12 + y + wing_dy, 28, 21 + y + wing_dy, wing)
    rect(img, 11, 15 + y, 20, 26 + y, cloak)
    rect(img, 12, 7 + y, 19, 15 + y, skin)
    rect(img, 13, 5 + y, 18, 7 + y, (36, 26, 52, 255))
    px(img, 15, 4 + y, gold)
    px(img, 16, 4 + y, gold)
    rect(img, 13, 10 + y, 14, 11 + y, gold)
    rect(img, 17, 10 + y, 18, 11 + y, gold)
    px(img, 15, 12 + y, skin)
    return add_outline(img)


def draw_marionette_frame(bob: int, tilt: int) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    porcelain = (232, 226, 238, 255)
    dress = (68, 36, 104, 255)
    ribbon = (224, 52, 112, 255)
    eye = (255, 66, 128, 255)
    y = bob
    # Puppet strings
    px(img, 11, 1, (164, 142, 212, 180))
    px(img, 11, 3, (164, 142, 212, 180))
    px(img, 20, 1, (164, 142, 212, 180))
    px(img, 20, 3, (164, 142, 212, 180))
    # Dress & arms
    rect(img, 10 + tilt, 16 + y, 21 + tilt, 26 + y, dress)
    rect(img, 7, 16 + y, 10, 21 + y + tilt, porcelain)
    rect(img, 21, 16 + y, 24, 21 + y - tilt, porcelain)
    rect(img, 11, 7 + y, 20, 15 + y, porcelain)
    rect(img, 10, 5 + y, 21, 8 + y, (32, 24, 48, 255))
    rect(img, 13, 14 + y, 18, 16 + y, ribbon)
    px(img, 13, 11 + y, eye)
    px(img, 18, 11 + y, eye)
    return add_outline(img)


def draw_jorogumo_frame(bob: int, leg_shift: int) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    abdomen = (52, 18, 44, 255)
    venom = (162, 54, 214, 255)
    crimson = (232, 42, 82, 255)
    skin = (236, 224, 236, 255)
    y = bob
    # Spider legs
    for lx in (5, 7):
        rect(img, lx, 15 + y + leg_shift, lx + 3, 17 + y + leg_shift, abdomen)
        rect(img, lx, 20 + y - leg_shift, lx + 3, 22 + y - leg_shift, abdomen)
    for rx in (22, 24):
        rect(img, rx, 15 + y - leg_shift, rx + 3, 17 + y - leg_shift, abdomen)
        rect(img, rx, 20 + y + leg_shift, rx + 3, 22 + y + leg_shift, abdomen)
    # Spider torso & markings
    rect(img, 10, 15 + y, 21, 25 + y, abdomen)
    rect(img, 13, 18 + y, 18, 22 + y, venom)
    rect(img, 12, 7 + y, 19, 14 + y, skin)
    rect(img, 11, 5 + y, 20, 8 + y, (28, 18, 38, 255))
    px(img, 13, 10 + y, crimson)
    px(img, 18, 10 + y, crimson)
    px(img, 15, 9 + y, venom)
    px(img, 16, 9 + y, venom)
    return add_outline(img)


def draw_void_stalker_frame(bob: int, shift: int) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    void_c = (18, 12, 34, 255)
    rift = (122, 62, 242, 255)
    cyan = (96, 232, 255, 255)
    y = bob
    rect(img, 10, 9 + y, 21, 22 + y, void_c)
    rect(img, 8 + shift, 14 + y, 10 + shift, 23 + y, rift)
    rect(img, 21 - shift, 14 + y, 23 - shift, 23 + y, rift)
    rect(img, 12, 22 + y, 14, 26 + y, void_c)
    rect(img, 17, 22 + y, 19, 26 + y, void_c)
    rect(img, 13, 5 + y, 18, 9 + y, void_c)
    # Three glowing void eyes
    px(img, 12, 13 + y, cyan)
    px(img, 19, 13 + y, cyan)
    rect(img, 15, 11 + y, 16, 12 + y, (224, 92, 255, 255))
    return add_outline(img)


def draw_blood_priest_frame(bob: int, pulse: int) -> Image.Image:
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    robe = (72, 14, 34, 255)
    robe_hi = (128, 24, 52, 255)
    gold = (242, 194, 76, 255)
    void_c = (16, 8, 20, 255)
    y = bob
    # Floating crimson orb
    rect(img, 36, 14 + y + pulse, 41, 19 + y + pulse, (255, 58, 92, 255))
    rect(img, 37, 15 + y + pulse, 40, 18 + y + pulse, (255, 212, 224, 255))
    # Tall Bishop robes
    rect(img, 14, 18 + y, 33, 41 + y, robe)
    rect(img, 17, 20 + y, 30, 39 + y, robe_hi)
    rect(img, 22, 22 + y, 25, 38 + y, gold)
    # Tall occult miter hat
    rect(img, 17, 8 + y, 30, 18 + y, void_c)
    rect(img, 19, 4 + y, 28, 9 + y, robe_hi)
    rect(img, 22, 5 + y, 25, 11 + y, gold)
    rect(img, 20, 13 + y, 21, 15 + y, (255, 62, 98, 255))
    rect(img, 26, 13 + y, 27, 15 + y, (255, 62, 98, 255))
    return add_outline(img)


def draw_dullahan_frame(bob: int, step: int) -> Image.Image:
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    plate = (48, 52, 78, 255)
    plate_hi = (88, 96, 136, 255)
    flame = (132, 86, 255, 255)
    cape = (94, 22, 56, 255)
    y = bob
    # Armored legs
    rect(img, 16, 33 + step, 21, 42 + step, plate)
    rect(img, 26, 33 - step, 31, 42 - step, plate)
    # Cape & heavy armor
    rect(img, 12, 16 + y, 35, 33 + y, cape)
    rect(img, 14, 16 + y, 33, 31 + y, plate)
    rect(img, 10, 16 + y, 15, 23 + y, plate_hi)
    rect(img, 32, 16 + y, 37, 23 + y, plate_hi)
    # Spectral flame neck (headless!)
    rect(img, 20, 9 + y, 27, 16 + y, flame)
    rect(img, 22, 6 + y, 25, 11 + y, (196, 182, 255, 255))
    # Held skull lantern on left hand
    rect(img, 7, 25 + y, 13, 31 + y, (226, 220, 234, 255))
    px(img, 9, 27 + y, (255, 62, 118, 255))
    px(img, 11, 27 + y, (255, 62, 118, 255))
    # Greatsword on right
    rect(img, 37, 10 + y, 40, 32 + y, (186, 198, 226, 255))
    return add_outline(img)


def draw_oni_shogun_frame(bob: int, step: int) -> Image.Image:
    img = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    armor = (36, 20, 44, 255)
    crimson = (196, 28, 56, 255)
    gold = (248, 202, 74, 255)
    eye = (255, 72, 98, 255)
    y = bob
    rect(img, 15, 34 + step, 21, 43 + step, armor)
    rect(img, 26, 34 - step, 32, 43 - step, armor)
    # Grand shogun armor + crimson cape
    rect(img, 9, 17 + y, 38, 35 + y, crimson)
    rect(img, 13, 18 + y, 34, 34 + y, armor)
    rect(img, 16, 22 + y, 31, 29 + y, gold)
    rect(img, 7, 16 + y, 14, 24 + y, gold)
    rect(img, 33, 16 + y, 40, 24 + y, gold)
    # Horned Shogun Kabuto
    rect(img, 16, 9 + y, 31, 18 + y, armor)
    rect(img, 13, 5 + y, 17, 10 + y, gold)
    rect(img, 30, 5 + y, 34, 10 + y, gold)
    rect(img, 22, 3 + y, 25, 9 + y, gold)
    rect(img, 19, 13 + y, 21, 15 + y, eye)
    rect(img, 26, 13 + y, 28, 15 + y, eye)
    return add_outline(img)


def stitch_sheet(frames: list[Image.Image], out_path: Path, states: list[str], state_frames: list[str], cols: int) -> None:
    with tempfile.TemporaryDirectory() as tmp:
        tmp_dir = Path(tmp)
        for i, frame in enumerate(frames):
            frame.save(tmp_dir / f"frame_{i:02d}.png")

        cmd = [
            sys.executable,
            str(STITCH),
            "--input-dir",
            str(tmp_dir),
            "--atlas",
            "v2",
            "--cols",
            str(cols),
            "-o",
            str(out_path),
        ]
        for st in states:
            cmd.extend(["--state", st])
        for sf in state_frames:
            cmd.extend(["--state-frames", sf])

        subprocess.run(cmd, check=True)


def build_shrine_tileset(out_path: Path) -> None:
    # 4 cols x 3 rows of 32x32 tiles = 128x96
    sheet = Image.new("RGBA", (128, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(sheet)

    def tile_box(cx: int, cy: int) -> tuple[int, int]:
        return cx * 32, cy * 32

    # --- ROW 0: GROUND STONES ---
    # (0,0) Dark obsidian flagstone
    ox, oy = tile_box(0, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(22, 19, 34, 255))
    d.rectangle([ox + 1, oy + 1, ox + 30, oy + 30], fill=(29, 25, 44, 255))
    d.line([ox + 1, oy + 1, ox + 30, oy + 1], fill=(42, 36, 62, 255))
    d.line([ox, oy + 16, ox + 31, oy + 16], fill=(15, 12, 24, 255))
    d.line([ox + 16, oy, ox + 16, oy + 15], fill=(15, 12, 24, 255))
    d.line([ox + 8, oy + 17, ox + 8, oy + 31], fill=(15, 12, 24, 255))

    # (1,0) Cracked obsidian flagstone
    ox, oy = tile_box(1, 0)
    sheet.paste(sheet.crop((0, 0, 32, 32)), (ox, oy))
    d.line([ox + 6, oy + 5, ox + 13, oy + 11, ox + 11, oy + 14], fill=(12, 9, 18, 255))
    d.line([ox + 20, oy + 19, ox + 26, oy + 26], fill=(12, 9, 18, 255))
    d.point([(ox + 7, oy + 4), (ox + 22, oy + 22)], fill=(48, 41, 72, 255))

    # (2,0) Night-moss / deep violet stone tile
    ox, oy = tile_box(2, 0)
    sheet.paste(sheet.crop((0, 0, 32, 32)), (ox, oy))
    d.rectangle([ox + 3, oy + 4, ox + 10, oy + 9], fill=(38, 30, 64, 255))
    d.rectangle([ox + 18, oy + 20, ox + 26, oy + 26], fill=(44, 34, 72, 255))
    d.point([(ox + 5, oy + 6), (ox + 21, oy + 22), (ox + 24, oy + 24)], fill=(76, 54, 118, 255))

    # (3,0) Arcane rune-carved stone
    ox, oy = tile_box(3, 0)
    sheet.paste(sheet.crop((0, 0, 32, 32)), (ox, oy))
    d.ellipse([ox + 7, oy + 7, ox + 24, oy + 24], outline=(98, 52, 162, 255))
    d.line([ox + 15, oy + 9, ox + 15, oy + 22], fill=(126, 68, 204, 255))
    d.line([ox + 9, oy + 15, ox + 22, oy + 15], fill=(126, 68, 204, 255))

    # --- ROW 1: SHRINE PATHS & COURTYARD ---
    # (0,1) Pale moonlit courtyard stone slab
    ox, oy = tile_box(0, 1)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(34, 30, 52, 255))
    d.rectangle([ox + 2, oy + 2, ox + 29, oy + 29], fill=(44, 38, 66, 255))
    d.rectangle([ox + 3, oy + 3, ox + 28, oy + 4], fill=(62, 54, 90, 255))

    # (1,1) Shrine border trim stone
    ox, oy = tile_box(1, 1)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(28, 24, 42, 255))
    d.rectangle([ox + 2, oy + 2, ox + 29, oy + 29], outline=(88, 68, 122, 255))
    d.rectangle([ox + 6, oy + 6, ox + 25, oy + 25], fill=(38, 32, 58, 255))

    # (2,1) Dark crimson ritual carpet with gold edge trim
    ox, oy = tile_box(2, 1)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(82, 18, 36, 255))
    d.rectangle([ox + 2, oy + 2, ox + 29, oy + 29], fill=(112, 24, 46, 255))
    d.rectangle([ox + 1, oy + 1, ox + 30, oy + 30], outline=(188, 142, 64, 255))
    d.line([ox + 15, oy + 4, ox + 15, oy + 27], fill=(142, 34, 60, 255))

    # (3,1) Glowing occult summoning circle tile
    ox, oy = tile_box(3, 1)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(36, 24, 56, 255))
    d.ellipse([ox + 3, oy + 3, ox + 28, oy + 28], outline=(196, 62, 118, 255), width=2)
    d.ellipse([ox + 8, oy + 8, ox + 23, oy + 23], outline=(146, 84, 238, 255))
    d.rectangle([ox + 14, oy + 14, ox + 17, oy + 17], fill=(255, 92, 138, 255))

    # --- ROW 2: SOLID OBSTACLES (COLLISION LAYER) ---
    # (0,2) Dark stone shrine wall block
    ox, oy = tile_box(0, 2)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(18, 14, 28, 255))
    d.rectangle([ox + 1, oy + 1, ox + 30, oy + 14], fill=(56, 48, 82, 255))
    d.rectangle([ox + 2, oy + 2, ox + 29, oy + 4], fill=(82, 70, 116, 255))
    d.rectangle([ox + 1, oy + 15, ox + 30, oy + 30], fill=(34, 28, 52, 255))
    d.line([ox + 1, oy + 15, ox + 30, oy + 15], fill=(22, 18, 34, 255))
    d.line([ox + 15, oy + 16, ox + 15, oy + 30], fill=(22, 18, 34, 255))

    # (1,2) Crimson Torii shrine pillar
    ox, oy = tile_box(1, 2)
    d.rectangle([ox + 5, oy + 20, ox + 26, oy + 30], fill=(28, 22, 42, 255))
    d.rectangle([ox + 7, oy + 22, ox + 24, oy + 28], fill=(48, 38, 70, 255))
    d.rectangle([ox + 9, oy + 4, ox + 22, oy + 24], fill=(168, 28, 48, 255))
    d.rectangle([ox + 11, oy + 4, ox + 15, oy + 24], fill=(214, 46, 72, 255))
    d.rectangle([ox + 6, oy + 2, ox + 25, oy + 6], fill=(32, 24, 46, 255))
    d.rectangle([ox + 8, oy + 6, ox + 23, oy + 8], fill=(208, 162, 68, 255))

    # (2,2) Stone Toro lantern with warm glowing flame window
    ox, oy = tile_box(2, 2)
    d.rectangle([ox + 7, oy + 24, ox + 24, oy + 30], fill=(42, 36, 62, 255))
    d.rectangle([ox + 11, oy + 17, ox + 20, oy + 24], fill=(56, 48, 80, 255))
    d.rectangle([ox + 8, oy + 8, ox + 23, oy + 18], fill=(48, 42, 72, 255))
    # Glowing flame window
    d.rectangle([ox + 11, oy + 10, ox + 20, oy + 16], fill=(255, 166, 64, 255))
    d.rectangle([ox + 13, oy + 11, ox + 18, oy + 15], fill=(255, 232, 152, 255))
    # Lantern roof
    d.polygon([(ox + 5, oy + 9), (ox + 16, oy + 2), (ox + 26, oy + 9)], fill=(68, 58, 96, 255))
    d.point([(ox + 15, oy + 1), (ox + 16, oy + 1)], fill=(212, 168, 86, 255))

    # (3,2) Cursed dark-wood shrine fence / balustrade
    ox, oy = tile_box(3, 2)
    d.rectangle([ox + 2, oy + 10, ox + 29, oy + 14], fill=(88, 28, 46, 255))
    d.rectangle([ox + 2, oy + 20, ox + 29, oy + 23], fill=(64, 20, 36, 255))
    d.rectangle([ox + 4, oy + 6, ox + 8, oy + 28], fill=(46, 26, 48, 255))
    d.rectangle([ox + 14, oy + 8, ox + 17, oy + 28], fill=(46, 26, 48, 255))
    d.rectangle([ox + 23, oy + 6, ox + 27, oy + 28], fill=(46, 26, 48, 255))
    d.rectangle([ox + 4, oy + 5, ox + 8, oy + 7], fill=(198, 154, 72, 255))
    d.rectangle([ox + 23, oy + 5, ox + 27, oy + 7], fill=(198, 154, 72, 255))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path)


def draw_npc_base(
    tunic_col: tuple[int, int, int, int],
    trim_col: tuple[int, int, int, int],
    hair_col: tuple[int, int, int, int],
    hat_type: str,
    prop_type: str,
    bob: int,
) -> Image.Image:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    skin = (242, 214, 202, 255)
    skin_sh = (206, 174, 164, 255)
    boot = (34, 26, 42, 255)
    eye = (36, 28, 52, 255)
    y = bob

    # Boots
    rect(img, 12, 25, 14, 28, boot)
    rect(img, 17, 25, 19, 28, boot)
    # Tunic / robe
    rect(img, 10, 16 + y, 21, 25 + y, tunic_col)
    rect(img, 10, 23 + y, 21, 25 + y, trim_col)
    rect(img, 14, 17 + y, 17, 21 + y, trim_col)
    # Arms
    rect(img, 8, 16 + y, 10, 21 + y, tunic_col)
    rect(img, 21, 16 + y, 23, 21 + y, tunic_col)
    px(img, 9, 22 + y, skin)
    px(img, 22, 22 + y, skin)
    # Head & face
    rect(img, 11, 7 + y, 20, 15 + y, skin)
    rect(img, 11, 14 + y, 20, 15 + y, skin_sh)
    px(img, 13, 12 + y, eye)
    px(img, 18, 12 + y, eye)
    # Hair
    rect(img, 11, 5 + y, 20, 9 + y, hair_col)
    rect(img, 10, 7 + y, 11, 12 + y, hair_col)
    rect(img, 20, 7 + y, 21, 12 + y, hair_col)

    # Medieval hats/helmets
    if hat_type == "helmet":
        rect(img, 10, 4 + y, 21, 10 + y, (148, 158, 182, 255))
        rect(img, 11, 5 + y, 20, 7 + y, (192, 204, 228, 255))
        rect(img, 14, 2 + y, 17, 5 + y, (208, 42, 68, 255))
    elif hat_type == "wizard":
        rect(img, 9, 7 + y, 22, 8 + y, (68, 42, 112, 255))
        rect(img, 12, 3 + y, 19, 7 + y, (84, 52, 136, 255))
        rect(img, 14, 1 + y, 17, 3 + y, (236, 192, 82, 255))
    elif hat_type == "guild_cap":
        rect(img, 10, 4 + y, 21, 8 + y, (46, 30, 74, 255))
        rect(img, 15, 3 + y, 16, 6 + y, (242, 196, 78, 255))
    elif hat_type == "bard":
        rect(img, 10, 4 + y, 21, 8 + y, (44, 92, 74, 255))
        rect(img, 19, 2 + y, 22, 5 + y, (238, 192, 78, 255))

    # Props
    if prop_type == "hammer":
        rect(img, 23, 14 + y, 24, 22 + y, (124, 82, 52, 255))
        rect(img, 21, 12 + y, 26, 15 + y, (164, 172, 194, 255))
    elif prop_type == "sword":
        rect(img, 23, 9 + y, 24, 21 + y, (198, 212, 232, 255))
        rect(img, 21, 19 + y, 26, 20 + y, (234, 186, 68, 255))
    elif prop_type == "potion":
        rect(img, 22, 18 + y, 25, 22 + y, (86, 224, 184, 255))
        px(img, 23, 17 + y, (236, 224, 196, 255))
    elif prop_type == "scroll":
        rect(img, 22, 17 + y, 25, 22 + y, (236, 222, 186, 255))
        px(img, 23, 19 + y, (186, 42, 68, 255))
    elif prop_type == "spear":
        rect(img, 24, 6 + y, 25, 26 + y, (118, 80, 52, 255))
        rect(img, 23, 3 + y, 26, 6 + y, (206, 216, 236, 255))
    elif prop_type == "lute":
        rect(img, 21, 17 + y, 25, 22 + y, (164, 102, 54, 255))
        rect(img, 22, 12 + y, 23, 17 + y, (118, 72, 42, 255))

    return add_outline(img)


def build_kingdom_tileset(out_path: Path) -> None:
    # 8 cols x 5 rows of 32x32 tiles = 256x160
    sheet = Image.new("RGBA", (256, 160), (0, 0, 0, 0))
    d = ImageDraw.Draw(sheet)

    def box(cx: int, cy: int) -> tuple[int, int]:
        return cx * 32, cy * 32

    def draw_roof(cx: int, cy: int, base_c: tuple, hi_c: tuple, dk_c: tuple) -> None:
        ox, oy = box(cx, cy)
        d.rectangle([ox, oy, ox + 31, oy + 31], fill=base_c)
        for ry in range(0, 32, 8):
            d.line([ox, oy + ry, ox + 31, oy + ry], fill=hi_c)
            d.line([ox, oy + ry + 6, ox + 31, oy + ry + 6], fill=dk_c)
            shift = 4 if (ry // 8) % 2 else 0
            for rx in range(shift, 32, 8):
                d.line([ox + rx, oy + ry + 1, ox + rx, oy + ry + 6], fill=dk_c)

    def draw_awning(cx: int, cy: int, c1: tuple, c2: tuple, shadow_c: tuple) -> None:
        ox, oy = box(cx, cy)
        for sx in range(0, 32, 8):
            col = c1 if (sx // 8) % 2 == 0 else c2
            d.rectangle([ox + sx, oy + 4, ox + sx + 7, oy + 24], fill=col)
            d.rectangle([ox + sx, oy + 25, ox + sx + 7, oy + 28], fill=shadow_c)
        d.line([ox, oy + 3, ox + 31, oy + 3], fill=(58, 36, 22, 255), width=2)

    # === ROW 0: SEAMLESS GROUND & ROADS ===
    # (0,0) Night cobblestone street
    ox, oy = box(0, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(22, 22, 34, 255))
    for r in range(0, 32, 8):
        shift = 4 if (r // 8) % 2 else 0
        for c in range(0, 32, 8):
            cx = ox + (c + shift) % 32
            d.rectangle([cx + 1, oy + r + 1, min(ox + 30, cx + 6), oy + r + 6], fill=(35, 35, 52, 255))
            d.point([(cx + 2, oy + r + 2)], fill=(48, 48, 70, 255))

    # (1,0) Moonlit pale-slate main road stone
    ox, oy = box(1, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(42, 42, 62, 255))
    d.rectangle([ox + 1, oy + 1, ox + 14, oy + 14], fill=(54, 54, 78, 255))
    d.rectangle([ox + 17, oy + 1, ox + 30, oy + 14], fill=(50, 50, 74, 255))
    d.rectangle([ox + 1, oy + 17, ox + 14, oy + 30], fill=(50, 50, 74, 255))
    d.rectangle([ox + 17, oy + 17, ox + 30, oy + 30], fill=(54, 54, 78, 255))
    d.line([ox + 2, oy + 2, ox + 13, oy + 2], fill=(68, 68, 96, 255))
    d.line([ox + 18, oy + 18, ox + 29, oy + 18], fill=(68, 68, 96, 255))

    # (2,0) Royal plaza flagstone
    ox, oy = box(2, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(32, 30, 48, 255))
    d.rectangle([ox + 1, oy + 1, ox + 30, oy + 30], fill=(48, 46, 70, 255))
    d.line([ox + 1, oy + 1, ox + 30, oy + 1], fill=(68, 66, 98, 255))
    d.line([ox + 16, oy + 1, ox + 16, oy + 30], fill=(30, 28, 44, 255))
    d.line([ox + 1, oy + 16, ox + 30, oy + 16], fill=(30, 28, 44, 255))

    # (3,0) Seamless vertical royal crimson carpet
    ox, oy = box(3, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(96, 22, 42, 255))
    d.rectangle([ox + 4, oy, ox + 27, oy + 31], fill=(128, 28, 52, 255))
    d.line([ox + 2, oy, ox + 2, oy + 31], fill=(208, 166, 76, 255), width=2)
    d.line([ox + 29, oy, ox + 29, oy + 31], fill=(208, 166, 76, 255), width=2)
    d.rectangle([ox + 14, oy + 12, ox + 17, oy + 19], fill=(154, 42, 72, 255))

    # (4,0) Seamless horizontal royal crimson carpet
    ox, oy = box(4, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(96, 22, 42, 255))
    d.rectangle([ox, oy + 4, ox + 31, oy + 27], fill=(128, 28, 52, 255))
    d.line([ox, oy + 2, ox + 31, oy + 2], fill=(208, 166, 76, 255), width=2)
    d.line([ox, oy + 29, ox + 31, oy + 29], fill=(208, 166, 76, 255), width=2)
    d.rectangle([ox + 12, oy + 14, ox + 19, oy + 17], fill=(154, 42, 72, 255))

    # (5,0) Royal carpet intersection with gold crest
    ox, oy = box(5, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(128, 28, 52, 255))
    d.polygon([(ox + 16, oy + 7), (ox + 24, oy + 16), (ox + 16, oy + 25), (ox + 8, oy + 16)], outline=(218, 174, 82, 255))
    d.rectangle([ox + 14, oy + 14, ox + 18, oy + 18], fill=(218, 174, 82, 255))

    # (6,0) Moonlit garden grass
    ox, oy = box(6, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(22, 46, 40, 255))
    for gx, gy in [(5, 8), (15, 6), (24, 12), (9, 22), (20, 26), (27, 20)]:
        d.line([ox + gx, oy + gy, ox + gx, oy + gy - 3], fill=(42, 86, 68, 255))
        d.point([(ox + gx + 1, oy + gy - 2)], fill=(64, 114, 88, 255))

    # (7,0) Stone plaza curb / step trim
    ox, oy = box(7, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(52, 50, 74, 255))
    d.rectangle([ox + 2, oy + 2, ox + 29, oy + 29], outline=(86, 84, 116, 255))

    # === ROW 1: ROOFS & ROYAL CASTLE ARCHITECTURE ===
    draw_roof(0, 1, (44, 52, 94, 255), (68, 80, 134, 255), (26, 30, 58, 255))      # (0,1) Royal Navy roof
    draw_roof(1, 1, (112, 34, 48, 255), (146, 52, 68, 255), (72, 20, 32, 255))     # (1,1) Crimson roof
    draw_roof(2, 1, (34, 82, 74, 255), (54, 114, 102, 255), (20, 52, 48, 255))     # (2,1) Emerald roof
    draw_roof(3, 1, (48, 46, 58, 255), (74, 72, 88, 255), (28, 26, 36, 255))       # (3,1) Charcoal forge roof

    # (4,1) Gold-trimmed roof ridge cap
    ox, oy = box(4, 1)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(56, 52, 78, 255))
    d.rectangle([ox, oy + 12, ox + 31, oy + 19], fill=(208, 164, 74, 255))
    d.line([ox, oy + 12, ox + 31, oy + 12], fill=(242, 208, 126, 255))

    # (5,1) Royal castle battlement crenellation wall
    ox, oy = box(5, 1)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(38, 36, 54, 255))
    d.rectangle([ox + 2, oy + 2, ox + 12, oy + 12], fill=(82, 80, 112, 255))
    d.rectangle([ox + 19, oy + 2, ox + 29, oy + 12], fill=(82, 80, 112, 255))
    d.rectangle([ox, oy + 12, ox + 31, oy + 31], fill=(60, 58, 84, 255))
    d.line([ox, oy + 21, ox + 31, oy + 21], fill=(32, 30, 46, 255))

    # (6,1) Castle stone wall with torchlit arrow-slit
    ox, oy = box(6, 1)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(58, 56, 82, 255))
    d.line([ox, oy + 15, ox + 31, oy + 15], fill=(32, 30, 46, 255))
    d.line([ox + 15, oy, ox + 15, oy + 31], fill=(32, 30, 46, 255))
    d.rectangle([ox + 13, oy + 8, ox + 18, oy + 23], fill=(24, 20, 34, 255))
    d.rectangle([ox + 14, oy + 10, ox + 17, oy + 16], fill=(255, 182, 74, 255))

    # (7,1) Castle wall with hanging crimson-gold royal banner
    ox, oy = box(7, 1)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(58, 56, 82, 255))
    d.line([ox + 6, oy + 4, ox + 25, oy + 4], fill=(214, 172, 78, 255), width=2)
    d.polygon([(ox + 9, oy + 6), (ox + 22, oy + 6), (ox + 22, oy + 24), (ox + 15, oy + 29), (ox + 9, oy + 24)], fill=(154, 28, 52, 255))
    d.rectangle([ox + 13, oy + 11, ox + 18, oy + 18], fill=(238, 194, 86, 255))

    # === ROW 2: MEDIEVAL BUILDING FACADES ===
    # (0,2) Half-timbered plaster wall (NO window)
    ox, oy = box(0, 2)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(166, 152, 134, 255))
    d.rectangle([ox, oy, ox + 31, oy + 31], outline=(78, 50, 34, 255), width=2)
    d.line([ox + 15, oy, ox + 15, oy + 31], fill=(78, 50, 34, 255), width=2)
    d.line([ox, oy + 24, ox + 31, oy + 24], fill=(78, 50, 34, 255), width=2)
    d.rectangle([ox + 2, oy + 26, ox + 29, oy + 30], fill=(76, 72, 96, 255))

    # (1,2) Half-timbered plaster wall with ONE candlelit window
    ox, oy = box(1, 2)
    sheet.paste(sheet.crop(box(0, 2) + (box(0, 2)[0] + 32, box(0, 2)[1] + 32)), (ox, oy))
    d.rectangle([ox + 7, oy + 6, ox + 24, oy + 20], fill=(64, 40, 26, 255))
    d.rectangle([ox + 9, oy + 8, ox + 22, oy + 18], fill=(255, 198, 92, 255))
    d.line([ox + 15, oy + 8, ox + 15, oy + 18], fill=(76, 48, 30, 255))
    d.line([ox + 9, oy + 13, ox + 22, oy + 13], fill=(76, 48, 30, 255))

    # (2,2) Solid stone ground-floor masonry wall
    ox, oy = box(2, 2)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(72, 68, 92, 255))
    d.rectangle([ox + 1, oy + 1, ox + 30, oy + 14], fill=(86, 82, 108, 255))
    d.line([ox, oy + 15, ox + 31, oy + 15], fill=(38, 36, 52, 255))
    d.line([ox + 15, oy, ox + 15, oy + 15], fill=(38, 36, 52, 255))
    d.line([ox + 8, oy + 16, ox + 8, oy + 31], fill=(38, 36, 52, 255))
    d.line([ox + 23, oy + 16, ox + 23, oy + 31], fill=(38, 36, 52, 255))

    # (3,2) Arched wooden medieval doorway with warm lantern glow
    ox, oy = box(3, 2)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(72, 68, 92, 255))
    d.rectangle([ox + 6, oy + 5, ox + 25, oy + 31], fill=(46, 28, 20, 255))
    d.rectangle([ox + 8, oy + 7, ox + 23, oy + 31], fill=(116, 72, 42, 255))
    d.line([ox + 15, oy + 7, ox + 15, oy + 31], fill=(64, 38, 22, 255))
    d.rectangle([ox + 10, oy + 17, ox + 13, oy + 19], fill=(224, 184, 82, 255))
    d.rectangle([ox + 13, oy + 2, ox + 18, oy + 6], fill=(255, 198, 86, 255))

    # (4,2), (5,2), (6,2) Striped shop awnings
    draw_awning(4, 2, (168, 34, 54, 255), (234, 220, 196, 255), (96, 20, 34, 255))
    draw_awning(5, 2, (38, 114, 92, 255), (218, 186, 94, 255), (22, 68, 56, 255))
    draw_awning(6, 2, (46, 58, 114, 255), (226, 184, 78, 255), (26, 34, 72, 255))

    # (7,2) Blacksmith glowing stone furnace arch
    ox, oy = box(7, 2)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(62, 58, 78, 255))
    d.rectangle([ox + 5, oy + 6, ox + 26, oy + 30], fill=(32, 28, 42, 255))
    d.ellipse([ox + 8, oy + 11, ox + 23, oy + 28], fill=(238, 92, 28, 255))
    d.ellipse([ox + 11, oy + 15, ox + 20, oy + 26], fill=(255, 208, 86, 255))

    # === ROW 3: TOWN PROPS, TREES, LAMPS, MARKET STALLS ===
    # (0,3) Wrought-iron medieval streetlamp
    ox, oy = box(0, 3)
    d.rectangle([ox + 12, oy + 25, ox + 19, oy + 30], fill=(40, 40, 56, 255))
    d.rectangle([ox + 14, oy + 11, ox + 17, oy + 25], fill=(58, 58, 78, 255))
    d.rectangle([ox + 10, oy + 3, ox + 21, oy + 12], fill=(42, 42, 58, 255))
    d.rectangle([ox + 12, oy + 5, ox + 19, oy + 10], fill=(255, 202, 88, 255))
    d.rectangle([ox + 14, oy + 6, ox + 17, oy + 9], fill=(255, 246, 198, 255))

    # (1,3) Night oak tree
    ox, oy = box(1, 3)
    d.rectangle([ox + 13, oy + 20, ox + 18, oy + 30], fill=(92, 58, 38, 255))
    d.ellipse([ox + 3, oy + 4, ox + 28, oy + 23], fill=(22, 64, 52, 255))
    d.ellipse([ox + 6, oy + 3, ox + 25, oy + 18], fill=(34, 92, 72, 255))
    d.ellipse([ox + 9, oy + 5, ox + 22, oy + 13], fill=(52, 122, 94, 255))

    # (2,3) Stone planter with night roses
    ox, oy = box(2, 3)
    d.rectangle([ox + 4, oy + 10, ox + 27, oy + 28], fill=(68, 66, 94, 255), outline=(36, 34, 54, 255))
    d.rectangle([ox + 6, oy + 8, ox + 25, oy + 21], fill=(26, 66, 52, 255))
    for fx, fy, fc in [(9, 10, (226, 52, 88, 255)), (19, 11, (242, 194, 84, 255)), (14, 15, (186, 86, 244, 255))]:
        d.rectangle([ox + fx, oy + fy, ox + fx + 3, oy + fy + 3], fill=fc)

    # (3,3) Stacked wooden merchant barrels & crates
    ox, oy = box(3, 3)
    d.rectangle([ox + 3, oy + 12, ox + 15, oy + 28], fill=(124, 78, 46, 255), outline=(58, 34, 20, 255))
    d.line([ox + 3, oy + 17, ox + 15, oy + 17], fill=(78, 82, 102, 255))
    d.line([ox + 3, oy + 23, ox + 15, oy + 23], fill=(78, 82, 102, 255))
    d.rectangle([ox + 16, oy + 15, ox + 29, oy + 28], fill=(142, 92, 54, 255), outline=(64, 38, 22, 255))
    d.line([ox + 16, oy + 15, ox + 29, oy + 28], fill=(92, 56, 32, 255))

    # (4,3) Cozy medieval wooden bench
    ox, oy = box(4, 3)
    d.rectangle([ox + 3, oy + 10, ox + 28, oy + 16], fill=(128, 82, 48, 255), outline=(56, 34, 20, 255))
    d.rectangle([ox + 3, oy + 17, ox + 28, oy + 23], fill=(154, 100, 58, 255), outline=(56, 34, 20, 255))
    d.rectangle([ox + 5, oy + 23, ox + 8, oy + 28], fill=(64, 40, 24, 255))
    d.rectangle([ox + 23, oy + 23, ox + 26, oy + 28], fill=(64, 40, 24, 255))

    # (5,3) Weapon & shield wooden display rack
    ox, oy = box(5, 3)
    d.rectangle([ox + 4, oy + 12, ox + 27, oy + 28], fill=(104, 64, 38, 255), outline=(52, 30, 18, 255))
    d.line([ox + 9, oy + 5, ox + 9, oy + 23], fill=(196, 212, 232, 255), width=2)
    d.line([ox + 7, oy + 19, ox + 11, oy + 19], fill=(228, 184, 72, 255))
    d.ellipse([ox + 15, oy + 10, ox + 25, oy + 22], fill=(168, 36, 56, 255), outline=(218, 178, 82, 255))

    # (6,3) Alchemist glowing potion display table
    ox, oy = box(6, 3)
    d.rectangle([ox + 3, oy + 13, ox + 28, oy + 27], fill=(98, 62, 38, 255), outline=(48, 28, 18, 255))
    d.rectangle([ox + 7, oy + 7, ox + 11, oy + 14], fill=(238, 54, 88, 255))
    d.rectangle([ox + 14, oy + 6, ox + 18, oy + 14], fill=(74, 234, 186, 255))
    d.rectangle([ox + 21, oy + 8, ox + 25, oy + 14], fill=(176, 88, 248, 255))

    # (7,3) Hanging shop/tavern signboard post
    ox, oy = box(7, 3)
    d.rectangle([ox + 13, oy + 6, ox + 16, oy + 29], fill=(96, 60, 36, 255))
    d.rectangle([ox + 15, oy + 7, ox + 27, oy + 9], fill=(64, 64, 86, 255))
    d.rectangle([ox + 17, oy + 10, ox + 26, oy + 18], fill=(224, 186, 114, 255), outline=(72, 46, 28, 255))
    d.rectangle([ox + 19, oy + 12, ox + 24, oy + 16], fill=(158, 42, 62, 255))

    # === ROW 4: COHESIVE 2x2 FOUNTAIN, PORTAL, NOTICE BOARD, ANVIL, STALL ===
    # (0..3, 4) 2x2 Circular Fountain Basin rendered on 64x64 canvas and sliced into 4 tiles!
    f_img = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    fd = ImageDraw.Draw(f_img)
    fd.ellipse([2, 2, 61, 61], fill=(58, 58, 84, 255), outline=(30, 30, 46, 255), width=2)
    fd.ellipse([6, 6, 57, 57], fill=(82, 82, 114, 255))
    fd.ellipse([10, 10, 53, 53], fill=(32, 76, 128, 255))
    fd.ellipse([14, 14, 49, 49], fill=(48, 108, 168, 255))
    fd.line([18, 24, 27, 24], fill=(146, 218, 248, 255))
    fd.line([36, 38, 45, 38], fill=(146, 218, 248, 255))
    # Central stone pedestal + glowing water spout
    fd.ellipse([24, 24, 39, 39], fill=(74, 74, 104, 255), outline=(38, 38, 58, 255))
    fd.ellipse([27, 27, 36, 36], fill=(134, 214, 248, 255))
    fd.ellipse([29, 29, 34, 34], fill=(218, 246, 255, 255))

    sheet.paste(f_img.crop((0, 0, 32, 32)), box(0, 4))
    sheet.paste(f_img.crop((32, 0, 64, 32)), box(1, 4))
    sheet.paste(f_img.crop((0, 32, 32, 64)), box(2, 4))
    sheet.paste(f_img.crop((32, 32, 64, 64)), box(3, 4))

    # (4,4) Dungeon warp portal floor sigil
    ox, oy = box(4, 4)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(32, 18, 48, 255))
    d.ellipse([ox + 2, oy + 2, ox + 29, oy + 29], outline=(198, 56, 118, 255), width=2)
    d.ellipse([ox + 7, oy + 7, ox + 24, oy + 24], outline=(136, 78, 242, 255), width=2)
    d.rectangle([ox + 13, oy + 13, ox + 18, oy + 18], fill=(248, 96, 152, 255))

    # (5,4) Guild Quest Notice Board
    ox, oy = box(5, 4)
    d.rectangle([ox + 4, oy + 6, ox + 27, oy + 22], fill=(118, 74, 42, 255), outline=(52, 30, 18, 255))
    d.rectangle([ox + 6, oy + 22, ox + 9, oy + 29], fill=(78, 48, 28, 255))
    d.rectangle([ox + 22, oy + 22, ox + 25, oy + 29], fill=(78, 48, 28, 255))
    d.rectangle([ox + 7, oy + 9, ox + 13, oy + 16], fill=(238, 224, 184, 255))
    d.rectangle([ox + 16, oy + 10, ox + 23, oy + 18], fill=(238, 224, 184, 255))
    d.point([(ox + 10, oy + 10), (ox + 19, oy + 11)], fill=(208, 42, 68, 255))

    # (6,4) Blacksmith anvil & glowing blade
    ox, oy = box(6, 4)
    d.rectangle([ox + 7, oy + 20, ox + 24, oy + 27], fill=(84, 52, 32, 255))
    d.rectangle([ox + 5, oy + 12, ox + 26, oy + 18], fill=(92, 98, 118, 255))
    d.rectangle([ox + 10, oy + 17, ox + 21, oy + 22], fill=(64, 68, 84, 255))
    d.line([ox + 9, oy + 12, ox + 23, oy + 12], fill=(255, 168, 64, 255), width=2)

    # (7,4) Night Market curio stall table
    ox, oy = box(7, 4)
    d.rectangle([ox + 2, oy + 10, ox + 29, oy + 27], fill=(122, 76, 44, 255), outline=(56, 32, 18, 255))
    d.rectangle([ox + 5, oy + 12, ox + 11, oy + 17], fill=(218, 58, 74, 255))
    d.rectangle([ox + 13, oy + 12, ox + 19, oy + 17], fill=(238, 192, 72, 255))
    d.rectangle([ox + 21, oy + 12, ox + 26, oy + 17], fill=(82, 186, 134, 255))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path)


def build_interior_tileset(out_path: Path) -> None:
    # 8 cols x 4 rows of 32x32 tiles = 256x128
    sheet = Image.new("RGBA", (256, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(sheet)

    def box(cx: int, cy: int) -> tuple[int, int]:
        return cx * 32, cy * 32

    def draw_rug(cx: int, cy: int, base_c: tuple, inner_c: tuple, trim_c: tuple) -> None:
        ox, oy = box(cx, cy)
        d.rectangle([ox, oy, ox + 31, oy + 31], fill=base_c)
        d.rectangle([ox + 2, oy + 2, ox + 29, oy + 29], fill=inner_c)
        d.rectangle([ox + 1, oy + 1, ox + 30, oy + 30], outline=trim_c)
        d.rectangle([ox + 12, oy + 12, ox + 19, oy + 19], outline=trim_c)

    # === ROW 0: INTERIOR FLOORS & RUGS ===
    # (0,0) Warm oak floorboards
    ox, oy = box(0, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(74, 48, 30, 255))
    for py in range(0, 32, 8):
        d.rectangle([ox, oy + py + 1, ox + 31, oy + py + 6], fill=(92, 60, 38, 255))
        d.line([ox, oy + py + 1, ox + 31, oy + py + 1], fill=(108, 74, 48, 255))
        jx = 10 if (py // 8) % 2 == 0 else 22
        d.line([ox + jx, oy + py + 1, ox + jx, oy + py + 7], fill=(56, 36, 22, 255))

    # (1,0) Dark stone forge/tavern flagstones
    ox, oy = box(1, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(34, 34, 48, 255))
    d.rectangle([ox + 1, oy + 1, ox + 14, oy + 14], fill=(48, 48, 66, 255))
    d.rectangle([ox + 17, oy + 1, ox + 30, oy + 14], fill=(44, 44, 62, 255))
    d.rectangle([ox + 1, oy + 17, ox + 14, oy + 30], fill=(44, 44, 62, 255))
    d.rectangle([ox + 17, oy + 17, ox + 30, oy + 30], fill=(48, 48, 66, 255))

    # (2,0) Royal marble checker floor
    ox, oy = box(2, 0)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=(64, 60, 86, 255))
    d.rectangle([ox + 16, oy + 16, ox + 31, oy + 31], fill=(64, 60, 86, 255))
    d.rectangle([ox + 16, oy, ox + 31, oy + 15], fill=(46, 42, 64, 255))
    d.rectangle([ox, oy + 16, ox + 15, oy + 31], fill=(46, 42, 64, 255))

    draw_rug(3, 0, (104, 22, 42, 255), (138, 32, 56, 255), (218, 174, 78, 255))   # (3,0) Crimson rug
    draw_rug(4, 0, (24, 74, 58, 255), (38, 102, 82, 255), (212, 176, 82, 255))   # (4,0) Emerald rug
    draw_rug(5, 0, (32, 42, 86, 255), (48, 62, 118, 255), (218, 178, 86, 255))   # (5,0) Navy rug

    # (6,0) Exit door welcome mat with golden chevron
    ox, oy = box(6, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(74, 48, 30, 255))
    d.rectangle([ox + 3, oy + 5, ox + 28, oy + 26], fill=(142, 34, 54, 255), outline=(228, 186, 84, 255))
    d.polygon([(ox + 10, oy + 13), (ox + 21, oy + 13), (ox + 15, oy + 21)], fill=(248, 212, 106, 255))

    # (7,0) Stone hearth tile
    ox, oy = box(7, 0)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(56, 46, 44, 255))
    d.rectangle([ox + 2, oy + 2, ox + 29, oy + 29], outline=(86, 72, 68, 255))

    # === ROW 1: INTERIOR WALLS & FIREPLACE ===
    # (0,1) Timber & plaster upper wall
    ox, oy = box(0, 1)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(154, 138, 118, 255))
    d.rectangle([ox, oy, ox + 31, oy + 31], outline=(72, 46, 30, 255), width=2)
    d.line([ox + 15, oy, ox + 15, oy + 31], fill=(72, 46, 30, 255), width=2)
    d.rectangle([ox + 1, oy + 24, ox + 30, oy + 30], fill=(82, 54, 34, 255))

    # (1,1) Interior wall with moonlit window
    ox, oy = box(1, 1)
    sheet.paste(sheet.crop(box(0, 1) + (box(0, 1)[0] + 32, box(0, 1)[1] + 32)), (ox, oy))
    d.rectangle([ox + 7, oy + 5, ox + 24, oy + 20], fill=(54, 34, 22, 255))
    d.rectangle([ox + 9, oy + 7, ox + 22, oy + 18], fill=(38, 52, 94, 255))
    d.ellipse([ox + 16, oy + 9, ox + 20, oy + 13], fill=(238, 232, 198, 255))
    d.line([ox + 15, oy + 7, ox + 15, oy + 18], fill=(64, 40, 26, 255))

    # (2,1) Dark wood wainscoting wall
    ox, oy = box(2, 1)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(86, 56, 36, 255))
    for wx in range(4, 31, 6):
        d.line([ox + wx, oy + 2, ox + wx, oy + 29], fill=(62, 38, 24, 255))
    d.rectangle([ox, oy, ox + 31, oy + 4], fill=(112, 74, 48, 255))

    # (3,1) Stone fireplace with blazing fire
    ox, oy = box(3, 1)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(68, 64, 86, 255))
    d.rectangle([ox + 5, oy + 9, ox + 26, oy + 30], fill=(24, 18, 28, 255))
    d.ellipse([ox + 9, oy + 14, ox + 22, oy + 29], fill=(236, 94, 32, 255))
    d.ellipse([ox + 12, oy + 18, ox + 19, oy + 28], fill=(255, 214, 92, 255))
    d.rectangle([ox + 2, oy + 5, ox + 29, oy + 9], fill=(96, 62, 40, 255))

    # (4,1) Wall torch sconce
    ox, oy = box(4, 1)
    sheet.paste(sheet.crop(box(0, 1) + (box(0, 1)[0] + 32, box(0, 1)[1] + 32)), (ox, oy))
    d.rectangle([ox + 14, oy + 12, ox + 17, oy + 22], fill=(64, 64, 84, 255))
    d.ellipse([ox + 12, oy + 5, ox + 19, oy + 14], fill=(255, 132, 44, 255))
    d.ellipse([ox + 14, oy + 7, ox + 17, oy + 12], fill=(255, 236, 152, 255))

    # (5,1) Crimson-gold wall tapestry
    ox, oy = box(5, 1)
    sheet.paste(sheet.crop(box(2, 1) + (box(2, 1)[0] + 32, box(2, 1)[1] + 32)), (ox, oy))
    d.rectangle([ox + 7, oy + 3, ox + 24, oy + 26], fill=(154, 28, 52, 255), outline=(222, 178, 78, 255))
    d.rectangle([ox + 13, oy + 10, ox + 18, oy + 17], fill=(238, 194, 86, 255))

    # (6,1) Dark stone border frame
    ox, oy = box(6, 1)
    d.rectangle([ox, oy, ox + 31, oy + 31], fill=(28, 26, 40, 255))
    d.rectangle([ox + 2, oy + 2, ox + 29, oy + 29], fill=(46, 44, 66, 255))

    # (7,1) Wall shelf with bottles & books
    ox, oy = box(7, 1)
    sheet.paste(sheet.crop(box(2, 1) + (box(2, 1)[0] + 32, box(2, 1)[1] + 32)), (ox, oy))
    d.rectangle([ox + 3, oy + 13, ox + 28, oy + 16], fill=(134, 86, 52, 255))
    d.rectangle([ox + 6, oy + 7, ox + 10, oy + 13], fill=(78, 224, 184, 255))
    d.rectangle([ox + 13, oy + 6, ox + 17, oy + 13], fill=(224, 58, 84, 255))
    d.rectangle([ox + 20, oy + 7, ox + 25, oy + 13], fill=(224, 182, 78, 255))

    # === ROW 2: FURNITURE & COUNTERS ===
    # (0,2) Wooden shop counter (center)
    ox, oy = box(0, 2)
    d.rectangle([ox, oy + 6, ox + 31, oy + 26], fill=(116, 72, 42, 255))
    d.rectangle([ox, oy + 6, ox + 31, oy + 14], fill=(156, 100, 58, 255))
    d.line([ox, oy + 6, ox + 31, oy + 6], fill=(186, 128, 78, 255))
    d.line([ox, oy + 26, ox + 31, oy + 26], fill=(56, 34, 20, 255))

    # (1,2) Wooden shop counter (boxed end)
    ox, oy = box(1, 2)
    d.rectangle([ox + 2, oy + 6, ox + 29, oy + 26], fill=(116, 72, 42, 255), outline=(56, 34, 20, 255))
    d.rectangle([ox + 3, oy + 7, ox + 28, oy + 14], fill=(156, 100, 58, 255))

    # (2,2) Tall wooden bookshelf
    ox, oy = box(2, 2)
    d.rectangle([ox + 2, oy + 2, ox + 29, oy + 29], fill=(82, 50, 30, 255), outline=(44, 26, 16, 255))
    for sy in (5, 14, 23):
        d.rectangle([ox + 4, oy + sy, ox + 27, oy + sy + 5], fill=(42, 26, 18, 255))
        for bx, bc in [(5, (186, 48, 68, 255)), (9, (64, 154, 188, 255)), (13, (218, 174, 68, 255)), (18, (142, 76, 202, 255)), (23, (78, 174, 118, 255))]:
            d.rectangle([ox + bx, oy + sy + 1, ox + bx + 3, oy + sy + 5], fill=bc)

    # (3,2) Wooden table with candle & mug
    ox, oy = box(3, 2)
    d.rectangle([ox + 4, oy + 9, ox + 27, oy + 22], fill=(144, 92, 54, 255), outline=(58, 36, 20, 255))
    d.rectangle([ox + 6, oy + 22, ox + 9, oy + 29], fill=(78, 48, 28, 255))
    d.rectangle([ox + 22, oy + 22, ox + 25, oy + 29], fill=(78, 48, 28, 255))
    d.rectangle([ox + 10, oy + 11, ox + 13, oy + 16], fill=(238, 224, 192, 255))
    d.rectangle([ox + 11, oy + 8, ox + 12, oy + 11], fill=(255, 204, 84, 255))
    d.rectangle([ox + 18, oy + 12, ox + 22, oy + 17], fill=(182, 134, 72, 255))

    # (4,2) Wooden stool / chair
    ox, oy = box(4, 2)
    d.rectangle([ox + 8, oy + 11, ox + 23, oy + 19], fill=(148, 96, 56, 255), outline=(56, 34, 20, 255))
    d.rectangle([ox + 9, oy + 19, ox + 12, oy + 27], fill=(78, 48, 28, 255))
    d.rectangle([ox + 19, oy + 19, ox + 22, oy + 27], fill=(78, 48, 28, 255))

    # (5,2) Medieval bed with crimson quilt
    ox, oy = box(5, 2)
    d.rectangle([ox + 5, oy + 3, ox + 26, oy + 29], fill=(104, 64, 38, 255), outline=(48, 28, 16, 255))
    d.rectangle([ox + 8, oy + 6, ox + 23, oy + 11], fill=(236, 226, 212, 255))
    d.rectangle([ox + 7, oy + 12, ox + 24, oy + 27], fill=(168, 34, 58, 255))
    d.line([ox + 7, oy + 14, ox + 24, oy + 14], fill=(218, 176, 82, 255))

    # (6,2) Alchemy brewing desk
    ox, oy = box(6, 2)
    d.rectangle([ox + 3, oy + 11, ox + 28, oy + 26], fill=(98, 62, 38, 255), outline=(48, 28, 18, 255))
    d.rectangle([ox + 6, oy + 5, ox + 11, oy + 13], fill=(76, 232, 188, 255))
    d.rectangle([ox + 14, oy + 4, ox + 19, oy + 13], fill=(186, 82, 248, 255))
    d.rectangle([ox + 22, oy + 7, ox + 26, oy + 13], fill=(242, 64, 96, 255))

    # (7,2) Indoor blacksmith forge furnace
    ox, oy = box(7, 2)
    d.rectangle([ox + 2, oy + 2, ox + 29, oy + 29], fill=(58, 56, 76, 255), outline=(28, 26, 38, 255))
    d.ellipse([ox + 7, oy + 10, ox + 24, oy + 27], fill=(236, 88, 24, 255))
    d.ellipse([ox + 11, oy + 14, ox + 20, oy + 25], fill=(255, 212, 88, 255))

    # === ROW 3: INTERIOR PROPS ===
    # (0,3) Blacksmith anvil
    ox, oy = box(0, 3)
    d.rectangle([ox + 7, oy + 20, ox + 24, oy + 27], fill=(84, 52, 32, 255))
    d.rectangle([ox + 5, oy + 12, ox + 26, oy + 18], fill=(92, 98, 118, 255))
    d.line([ox + 9, oy + 12, ox + 23, oy + 12], fill=(255, 168, 64, 255), width=2)

    # (1,3) Weapon & shield stand
    ox, oy = box(1, 3)
    d.rectangle([ox + 4, oy + 12, ox + 27, oy + 28], fill=(104, 64, 38, 255), outline=(52, 30, 18, 255))
    d.line([ox + 9, oy + 5, ox + 9, oy + 23], fill=(196, 212, 232, 255), width=2)
    d.ellipse([ox + 15, oy + 10, ox + 25, oy + 22], fill=(168, 36, 56, 255), outline=(218, 178, 82, 255))

    # (2,3) Guild Notice Board
    ox, oy = box(2, 3)
    d.rectangle([ox + 4, oy + 6, ox + 27, oy + 22], fill=(118, 74, 42, 255), outline=(52, 30, 18, 255))
    d.rectangle([ox + 7, oy + 9, ox + 13, oy + 16], fill=(238, 224, 184, 255))
    d.rectangle([ox + 16, oy + 10, ox + 23, oy + 18], fill=(238, 224, 184, 255))

    # (3,3) Tavern ale barrels
    ox, oy = box(3, 3)
    d.rectangle([ox + 3, oy + 10, ox + 15, oy + 27], fill=(124, 78, 46, 255), outline=(58, 34, 20, 255))
    d.rectangle([ox + 16, oy + 10, ox + 28, oy + 27], fill=(112, 70, 42, 255), outline=(58, 34, 20, 255))
    d.line([ox + 3, oy + 16, ox + 28, oy + 16], fill=(82, 86, 108, 255))

    # (4,3) Wooden chest
    ox, oy = box(4, 3)
    d.rectangle([ox + 5, oy + 11, ox + 26, oy + 26], fill=(128, 78, 44, 255), outline=(54, 32, 18, 255))
    d.line([ox + 5, oy + 16, ox + 26, oy + 16], fill=(224, 182, 72, 255), width=2)
    d.rectangle([ox + 14, oy + 15, ox + 17, oy + 19], fill=(242, 204, 92, 255))

    # (5,3) Potted indoor plant
    ox, oy = box(5, 3)
    d.rectangle([ox + 9, oy + 17, ox + 22, oy + 28], fill=(138, 72, 48, 255), outline=(64, 34, 22, 255))
    d.ellipse([ox + 6, oy + 6, ox + 25, oy + 19], fill=(38, 108, 78, 255))
    d.ellipse([ox + 10, oy + 4, ox + 21, oy + 14], fill=(64, 148, 104, 255))

    # (6,3) Standing golden candelabra
    ox, oy = box(6, 3)
    d.rectangle([ox + 14, oy + 10, ox + 17, oy + 28], fill=(208, 166, 68, 255))
    d.rectangle([ox + 9, oy + 11, ox + 22, oy + 13], fill=(208, 166, 68, 255))
    d.rectangle([ox + 9, oy + 5, ox + 11, oy + 10], fill=(255, 224, 118, 255))
    d.rectangle([ox + 15, oy + 4, ox + 16, oy + 9], fill=(255, 224, 118, 255))
    d.rectangle([ox + 20, oy + 5, ox + 22, oy + 10], fill=(255, 224, 118, 255))

    # (7,3) Merchant supply crates
    ox, oy = box(7, 3)
    d.rectangle([ox + 4, oy + 11, ox + 16, oy + 26], fill=(142, 92, 54, 255), outline=(64, 38, 22, 255))
    d.rectangle([ox + 15, oy + 14, ox + 27, oy + 27], fill=(124, 78, 46, 255), outline=(64, 38, 22, 255))

    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path)


def main() -> None:
    char_dir = ROOT / "assets" / "sprites" / "characters"
    enm_dir = ROOT / "assets" / "sprites" / "enemies"
    tile_dir = ROOT / "assets" / "tiles"

    # 1. Kuroha (4 idle + 4 walk = 8 frames)
    kuroha_frames = [
        draw_kuroha_frame(0, 0, 0, 0, 0),
        draw_kuroha_frame(0, 1, 0, 0, 0),
        draw_kuroha_frame(1, 1, 0, 0, 0),
        draw_kuroha_frame(0, 0, 0, 0, 0),
        draw_kuroha_frame(0, -1, -1, 1, -1),
        draw_kuroha_frame(1, 0, 0, 0, 0),
        draw_kuroha_frame(0, 1, 1, -1, 1),
        draw_kuroha_frame(1, 0, 0, 0, 0),
    ]
    stitch_sheet(
        kuroha_frames,
        char_dir / "kuroha_sheet.png",
        states=["idle:6:loop", "walk:10:loop"],
        state_frames=["idle=0-3", "walk=4-7"],
        cols=4,
    )

    # 2. Shadow Wisp (2 frames)
    stitch_sheet(
        [draw_wisp_frame(0, 0), draw_wisp_frame(-1, 1)],
        enm_dir / "shadow_wisp.png",
        states=["move:5:loop"],
        state_frames=["move=0-1"],
        cols=2,
    )

    # 3. Cursed Acolyte (2 frames)
    stitch_sheet(
        [draw_acolyte_frame(0, 0), draw_acolyte_frame(1, 1)],
        enm_dir / "cursed_acolyte.png",
        states=["move:5:loop"],
        state_frames=["move=0-1"],
        cols=2,
    )

    # 4. Oni Brute (2 frames)
    stitch_sheet(
        [draw_oni_frame(0, 1), draw_oni_frame(1, -1)],
        enm_dir / "oni_brute.png",
        states=["move:4:loop"],
        state_frames=["move=0-1"],
        cols=2,
    )

    extra_enemies = [
        ("kitsune_phantom.png", [draw_kitsune_frame(0, 0), draw_kitsune_frame(-1, 1)], "move:6:loop"),
        ("plague_crow.png", [draw_crow_frame(0, -1), draw_crow_frame(-1, 2)], "move:7:loop"),
        ("bone_samurai.png", [draw_samurai_frame(0, 1), draw_samurai_frame(1, -1)], "move:5:loop"),
        ("lantern_specter.png", [draw_lantern_frame(0, 0), draw_lantern_frame(-1, 1)], "move:5:loop"),
        ("crimson_tengu.png", [draw_tengu_frame(0, -1), draw_tengu_frame(-1, 2)], "move:6:loop"),
        ("soul_marionette.png", [draw_marionette_frame(0, 0), draw_marionette_frame(-1, 1)], "move:5:loop"),
        ("jorogumo_weaver.png", [draw_jorogumo_frame(0, 0), draw_jorogumo_frame(1, 1)], "move:6:loop"),
        ("void_stalker.png", [draw_void_stalker_frame(0, 0), draw_void_stalker_frame(-1, 1)], "move:6:loop"),
        ("blood_priest.png", [draw_blood_priest_frame(0, 0), draw_blood_priest_frame(-1, 1)], "move:4:loop"),
        ("dullahan_knight.png", [draw_dullahan_frame(0, 1), draw_dullahan_frame(1, -1)], "move:4:loop"),
        ("oni_shogun.png", [draw_oni_shogun_frame(0, 1), draw_oni_shogun_frame(1, -1)], "move:4:loop"),
    ]
    for fname, frames, state_spec in extra_enemies:
        stitch_sheet(frames, enm_dir / fname, states=[state_spec], state_frames=["move=0-1"], cols=2)

    # 5. Dark Shrine Tileset
    build_shrine_tileset(tile_dir / "shrine_tileset.png")

    # 6. Medieval Royal Kingdom Tileset, Interior Tileset & NPC Sprites
    build_kingdom_tileset(tile_dir / "kingdom_tileset.png")
    build_interior_tileset(tile_dir / "interior_tileset.png")
    npc_dir = ROOT / "assets" / "sprites" / "npcs"
    npc_specs = [
        ("blacksmith.png", (112, 54, 38, 255), (174, 118, 62, 255), (68, 52, 46, 255), "none", "hammer"),
        ("weapon_merchant.png", (42, 68, 114, 255), (212, 168, 68, 255), (124, 86, 56, 255), "none", "sword"),
        ("alchemist.png", (64, 42, 108, 255), (78, 212, 174, 255), (218, 212, 232, 255), "wizard", "potion"),
        ("guildmaster.png", (128, 28, 48, 255), (232, 186, 74, 255), (206, 198, 218, 255), "guild_cap", "scroll"),
        ("royal_guard.png", (52, 62, 98, 255), (192, 198, 218, 255), (84, 68, 56, 255), "helmet", "spear"),
        ("town_bard.png", (46, 104, 82, 255), (224, 178, 72, 255), (168, 106, 62, 255), "bard", "lute"),
    ]
    for fname, tunic, trim, hair, hat, prop in npc_specs:
        f0 = draw_npc_base(tunic, trim, hair, hat, prop, 0)
        f1 = draw_npc_base(tunic, trim, hair, hat, prop, 1)
        stitch_sheet([f0, f1], npc_dir / fname, states=["idle:3:loop"], state_frames=["idle=0-1"], cols=2)

    print("Generated all pixel-art sprites and tileset successfully.")


if __name__ == "__main__":
    main()
