import math
import os
import random
import sys

import numpy as np
from PIL import Image
from PIL.PngImagePlugin import PngInfo

CELL = 32
HALF = 16
BANK = 12
MARGIN = 6
JUNCTIONS = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 21, 23, 29, 31, 38, 39, 46, 47, 55, 63, 74, 75, 78, 79, 95, 110, 111, 127, 137, 139, 141, 143, 157, 159, 175, 191, 203, 207, 223, 239, 255]
N, S, E, W, NE, SE, SW, NW = 1, 2, 4, 8, 16, 32, 64, 128
CORNER_TL, CORNER_TR, CORNER_BL, CORNER_BR = 17, 19, 2, 4
EDGE_TOP, EDGE_BOTTOM, EDGE_LEFT, EDGE_RIGHT = 18, 3, 6, 10
INNER_TL, INNER_TR, INNER_BR, INNER_BL = 21, 22, 23, 24
FILL, LONE = 12, 25
SPILL_TOP, SPILL_BOTTOM, SPILL_LEFT, SPILL_RIGHT = 20, 0, 1, 5
FLOOR = 26
FIELD = 8
FIELD_BLOCK = 40
FIELD_OVERLAP = 8
FIELD_SPREAD = 6
FIELD_SEED = 2
SHADE = (22, 14, 18)
SHADOW = (18, 11, 11)
SHADOW_ALPHA = (0, 150, 95, 45)


def load(path):
    sheet = Image.open(path).convert("RGBA")
    per_row = sheet.width // CELL
    count = per_row * (sheet.height // CELL)
    return [sheet.crop(((i % per_row) * CELL, (i // per_row) * CELL, (i % per_row) * CELL + CELL, (i // per_row) * CELL + CELL)) for i in range(count)]


def quad(tile, x, y):
    return tile.crop((x, y, x + HALF, y + HALF))


def corner_point(east, south):
    return (CELL - 0.5 if east else -0.5), (CELL - 0.5 if south else -0.5)


def wall(cells, junction, fill):
    tile = Image.new("RGBA", (CELL, CELL), fill)
    if not junction:
        tile.alpha_composite(cells[LONE])
        return tile
    north, south, east, west = junction & N, junction & S, junction & E, junction & W
    picks = (
        (0, 0, north, west, junction & NW, INNER_TL, EDGE_LEFT, EDGE_TOP, CORNER_TL),
        (HALF, 0, north, east, junction & NE, INNER_TR, EDGE_RIGHT, EDGE_TOP, CORNER_TR),
        (0, HALF, south, west, junction & SW, INNER_BL, EDGE_LEFT, EDGE_BOTTOM, CORNER_BL),
        (HALF, HALF, south, east, junction & SE, INNER_BR, EDGE_RIGHT, EDGE_BOTTOM, CORNER_BR),
    )
    for x, y, upright, sideways, diagonal, inner, upright_edge, sideways_edge, corner in picks:
        if upright and sideways:
            source = FILL if diagonal else inner
        elif upright:
            source = upright_edge
        elif sideways:
            source = sideways_edge
        else:
            source = corner
        tile.alpha_composite(quad(cells[source], x, y), (x, y))
        if not (upright and sideways):
            continue
        fillet = diagonal and not (south if y == 0 else north) and not (east if x == 0 else west)
        corner_x, corner_y = corner_point(x, y)
        for py in range(y, y + HALF):
            for px in range(x, x + HALF):
                reach = math.hypot(px - corner_x, py - corner_y)
                if not diagonal:
                    if reach > HALF:
                        tile.putpixel((px, py), fill)
                    continue
                if not fillet or reach <= HALF:
                    continue
                depth = max(0, min(HALF - 1, int(round(CELL - reach))))
                if (py - y if y else HALF - 1 - (py - y)) <= (px - x if x else HALF - 1 - (px - x)):
                    tile.putpixel((px, py), cells[EDGE_TOP if y else EDGE_BOTTOM].getpixel((px, depth if y else CELL - 1 - depth)))
                else:
                    tile.putpixel((px, py), cells[EDGE_LEFT if x else EDGE_RIGHT].getpixel((depth if x else CELL - 1 - depth, py)))
    return tile


def skirted(cells, tile, junction):
    north, south, east, west = junction & N, junction & S, junction & E, junction & W
    span = CELL * 3
    world = Image.new("RGBA", (span, span))
    world.paste(tile, (CELL, CELL))
    solid = np.zeros((span, span), dtype=bool)
    solid[CELL:CELL * 2, CELL:CELL * 2] = True
    for present, dx, dy in ((north, 0, -1), (south, 0, 1), (east, 1, 0), (west, -1, 0), (junction & NE, 1, -1), (junction & SE, 1, 1), (junction & SW, -1, 1), (junction & NW, -1, -1)):
        if present:
            solid[CELL + dy * CELL:CELL * 2 + dy * CELL, CELL + dx * CELL:CELL * 2 + dx * CELL] = True
    owned = np.zeros((span, span), dtype=bool)
    strips = (
        (north, SPILL_TOP, (0, CELL - MARGIN, CELL, CELL), 0, -MARGIN, (1, 0), east, west),
        (south, SPILL_BOTTOM, (0, 0, CELL, MARGIN), 0, CELL, (1, 0), east, west),
        (west, SPILL_LEFT, (CELL - MARGIN, 0, CELL, CELL), -MARGIN, 0, (0, 1), south, north),
        (east, SPILL_RIGHT, (0, 0, MARGIN, CELL), CELL, 0, (0, 1), south, north),
    )
    for blocked, source, box, dx, dy, along, ahead, behind in strips:
        if blocked:
            continue
        spill = cells[source].crop(box)
        mask = np.array(spill.getchannel("A")) > 0
        for shift, wanted in ((0, True), (1, ahead), (-1, behind)):
            if not wanted:
                continue
            left, top = CELL + dx + along[0] * shift * CELL, CELL + dy + along[1] * shift * CELL
            solid[top:top + mask.shape[0], left:left + mask.shape[1]] |= mask
            if not shift:
                world.alpha_composite(spill, (left, top))
                owned[top:top + mask.shape[0], left:left + mask.shape[1]] = True
    for upright, sideways, left, top in ((north, west, CELL - MARGIN, CELL - MARGIN), (north, east, CELL * 2, CELL - MARGIN), (south, west, CELL - MARGIN, CELL * 2), (south, east, CELL * 2, CELL * 2)):
        if not upright and not sideways:
            owned[top:top + MARGIN, left:left + MARGIN] = True
    reach = len(SHADOW_ALPHA) - 1
    for y, x in zip(*np.nonzero(owned & ~solid)):
        near = solid[y - reach:y + reach + 1, x - reach:x + reach + 1]
        ys, xs = np.nonzero(near)
        if not len(ys):
            continue
        gap = int(round(float(np.hypot(ys - reach, xs - reach).min())))
        if gap <= reach:
            world.putpixel((int(x), int(y)), SHADOW + (SHADOW_ALPHA[gap],))
    return world.crop((CELL - MARGIN, CELL - MARGIN, CELL * 2 + MARGIN, CELL * 2 + MARGIN))


def luma(pixels):
    return pixels[..., 0].astype(np.int32) * 3 + pixels[..., 1].astype(np.int32) * 4 + pixels[..., 2].astype(np.int32)


def wrapped(source, left, top, size):
    return source[np.ix_((np.arange(size) + top) % source.shape[0], (np.arange(size) + left) % source.shape[1])]


def seam(cost):
    rows, cols = cost.shape
    total = cost.astype(np.int64).copy()
    for y in range(1, rows):
        for x in range(cols):
            total[y, x] += total[y - 1, max(0, x - 1):min(cols, x + 2)].min()
    path = np.zeros(rows, dtype=np.int32)
    path[-1] = int(total[-1].argmin())
    for y in range(rows - 2, -1, -1):
        low = max(0, path[y + 1] - 1)
        path[y] = low + int(total[y, low:min(cols, path[y + 1] + 2)].argmin())
    return path


def field(tile):
    source = np.array(tile.convert("RGB"))
    shade = luma(source)
    rng = random.Random(FIELD_SEED)
    step = FIELD_BLOCK - FIELD_OVERLAP
    size = FIELD * CELL
    count = size // step
    out = np.zeros((size, size, 3), dtype=np.uint8)
    filled = np.zeros((size, size), dtype=bool)
    chosen = {}
    for gy in range(count):
        for gx in range(count):
            ys = (np.arange(FIELD_BLOCK) + gy * step) % size
            xs = (np.arange(FIELD_BLOCK) + gx * step) % size
            region = out[np.ix_(ys, xs)]
            mask = filled[np.ix_(ys, xs)]
            region_shade = luma(region)
            banned = set()
            for nx, ny in ((gx - 1, gy), (gx, gy - 1), ((gx + 1) % count, gy), (gx, (gy + 1) % count)):
                prior = chosen.get((nx % count, ny % count))
                if prior is None:
                    continue
                dx = ((gx - nx + count // 2) % count - count // 2) * step
                dy = ((gy - ny + count // 2) % count - count // 2) * step
                for jy in range(-FIELD_SPREAD, FIELD_SPREAD + 1):
                    for jx in range(-FIELD_SPREAD, FIELD_SPREAD + 1):
                        banned.add(((prior[0] + dx + jx) % CELL, (prior[1] + dy + jy) % CELL))
            scored = []
            for top in range(CELL):
                for left in range(CELL):
                    if (left, top) in banned:
                        continue
                    gap = wrapped(shade, left, top, FIELD_BLOCK) - region_shade
                    scored.append((int((gap * gap * mask).sum()), (left, top)))
            scored.sort(key=lambda item: item[0])
            pick = scored[rng.randrange(min(3, len(scored)))][1]
            chosen[(gx, gy)] = pick
            patch = wrapped(source, pick[0], pick[1], FIELD_BLOCK)
            cost = (wrapped(shade, pick[0], pick[1], FIELD_BLOCK) - region_shade) ** 2
            take = np.ones((FIELD_BLOCK, FIELD_BLOCK), dtype=bool)
            if mask[:, :FIELD_OVERLAP].any():
                path = seam(np.where(mask[:, :FIELD_OVERLAP], cost[:, :FIELD_OVERLAP], 0))
                for y in range(FIELD_BLOCK):
                    take[y, :path[y]] = False
            if mask[:FIELD_OVERLAP, :].any():
                path = seam(np.where(mask[:FIELD_OVERLAP, :], cost[:FIELD_OVERLAP, :], 0).T)
                for x in range(FIELD_BLOCK):
                    take[:path[x], x] = False
            if mask[:, -FIELD_OVERLAP:].any():
                path = seam(np.where(mask[:, -FIELD_OVERLAP:], cost[:, -FIELD_OVERLAP:], 0))
                for y in range(FIELD_BLOCK):
                    take[y, FIELD_BLOCK - FIELD_OVERLAP + path[y] + 1:] = False
            if mask[-FIELD_OVERLAP:, :].any():
                path = seam(np.where(mask[-FIELD_OVERLAP:, :], cost[-FIELD_OVERLAP:, :], 0).T)
                for x in range(FIELD_BLOCK):
                    take[FIELD_BLOCK - FIELD_OVERLAP + path[x] + 1:, x] = False
            take |= ~mask
            out[np.ix_(ys, xs)] = np.where(take[..., None], patch, region)
            filled[np.ix_(ys, xs)] = True
    return Image.fromarray(out, "RGB").convert("RGBA")


def faded(strip, depth_axis, outward):
    out = Image.new("RGBA", strip.size)
    for y in range(strip.height):
        for x in range(strip.width):
            step = (strip.width - 1 - x if outward < 0 else x) if depth_axis == "x" else (strip.height - 1 - y if outward < 0 else y)
            r, g, b, a = strip.getpixel((x, y))
            far = BANK - 1 - step
            if far < 3 and (x + y) % 2 == far % 2:
                r, g, b = SHADE
            out.putpixel((x, y), (r, g, b, a if far >= 2 else (190 if far == 1 else 120)))
    return out


def bank(cells, side):
    tile = Image.new("RGBA", (CELL, CELL))
    if side == "s":
        tile.paste(faded(cells[EDGE_TOP].crop((0, 15 - BANK, CELL, 15)), "y", -1), (0, CELL - BANK))
    elif side == "n":
        tile.paste(faded(cells[EDGE_BOTTOM].crop((0, 16, CELL, 16 + BANK)), "y", 1), (0, 0))
    elif side == "e":
        tile.paste(faded(cells[EDGE_LEFT].crop((15 - BANK, 0, 15, CELL)), "x", -1), (CELL - BANK, 0))
    else:
        tile.paste(faded(cells[EDGE_RIGHT].crop((16, 0, 16 + BANK, CELL)), "x", 1), (0, 0))
    return tile


def bank_corner(cells, corner):
    source, sx, sy, dx, dy, cx, cy = {
        "sw": (CORNER_TR, CELL - BANK, 0, 0, CELL - BANK, 0, CELL - 1),
        "se": (CORNER_TL, 0, 0, CELL - BANK, CELL - BANK, CELL - 1, CELL - 1),
        "nw": (CORNER_BR, CELL - BANK, CELL - BANK, 0, 0, 0, 0),
        "ne": (CORNER_BL, 0, CELL - BANK, CELL - BANK, 0, CELL - 1, 0),
    }[corner]
    chunk = cells[source].crop((sx, sy, sx + BANK, sy + BANK))
    tile = Image.new("RGBA", (CELL, CELL))
    for y in range(BANK):
        for x in range(BANK):
            reach = math.hypot(dx + x - cx, dy + y - cy)
            if reach > BANK - 0.5:
                continue
            r, g, b, a = chunk.getpixel((x, y))
            far = BANK - 1 - reach
            if far < 3 and (x + y) % 2 == int(far) % 2:
                r, g, b = SHADE
            tile.putpixel((dx + x, dy + y), (r, g, b, a if far >= 2 else (190 if far >= 1 else 120)))
    return tile


def save(path, states, size=CELL):
    per_row = max(1, math.ceil(math.sqrt(len(states))))
    sheet = Image.new("RGBA", (per_row * size, math.ceil(len(states) / per_row) * size))
    lines = ["# BEGIN DMI", "version = 4.0", "\twidth = %d" % size, "\theight = %d" % size]
    for index, (name, tile) in enumerate(states):
        sheet.paste(tile, ((index % per_row) * size, (index // per_row) * size))
        lines += ['state = "%s"' % name, "\tdirs = 1", "\tframes = 1"]
    lines.append("# END DMI")
    info = PngInfo()
    info.add_text("Description", "\n".join(lines) + "\n", zip=True)
    sheet.save(path, "PNG", pnginfo=info)
    print("wrote %s: %d states" % (path, len(states)))


def build(source, root):
    cells = load(source)
    fill = cells[FILL].getpixel((0, 0))
    save(os.path.join(root, "icons", "turf", "smooth", "walls", "mineral_earth.dmi"), [("mineral-%d" % junction, skirted(cells, wall(cells, junction, fill), junction)) for junction in JUNCTIONS], CELL + MARGIN * 2)
    ground = field(cells[FLOOR])
    floor = [("earth", ground.crop((0, (FIELD - 1) * CELL, CELL, FIELD * CELL)))]
    floor += [("earth-%d-%d" % (x, y), ground.crop((x * CELL, (FIELD - 1 - y) * CELL, x * CELL + CELL, (FIELD - y) * CELL))) for y in range(FIELD) for x in range(FIELD)]
    floor += [("earthbank-%s" % side, bank(cells, side)) for side in ("n", "s", "e", "w")]
    floor += [("earthbank-%s" % corner, bank_corner(cells, corner)) for corner in ("nw", "ne", "sw", "se")]
    save(os.path.join(root, "icons", "turf", "earth.dmi"), floor)


if __name__ == "__main__":
    build(sys.argv[1], os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
