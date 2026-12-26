import math
import os
import sys

from PIL import Image
from PIL.PngImagePlugin import PngInfo

CELL = 32
HALF = 16
BANK = 12
JUNCTIONS = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 21, 23, 29, 31, 38, 39, 46, 47, 55, 63, 74, 75, 78, 79, 95, 110, 111, 127, 137, 139, 141, 143, 157, 159, 175, 191, 203, 207, 223, 239, 255]
N, S, E, W, NE, SE, SW, NW = 1, 2, 4, 8, 16, 32, 64, 128
CORNER_TL, CORNER_TR, CORNER_BL, CORNER_BR = 17, 19, 2, 4
EDGE_TOP, EDGE_BOTTOM, EDGE_LEFT, EDGE_RIGHT = 18, 3, 6, 10
INNER_TL, INNER_TR, INNER_BR, INNER_BL = 21, 22, 23, 24
FILL, LONE = 12, 25
FLOORS = [26, 27, 29, 31, 33]
SHADE = (22, 14, 18)


def load(path):
    sheet = Image.open(path).convert("RGBA")
    per_row = sheet.width // CELL
    count = per_row * (sheet.height // CELL)
    return [sheet.crop(((i % per_row) * CELL, (i // per_row) * CELL, (i % per_row) * CELL + CELL, (i // per_row) * CELL + CELL)) for i in range(count)]


def quad(tile, x, y):
    return tile.crop((x, y, x + HALF, y + HALF))


def wall(cells, junction):
    if not junction:
        return cells[LONE].copy()
    north, south, east, west = junction & N, junction & S, junction & E, junction & W
    picks = (
        (0, 0, north, west, junction & NW, INNER_TL, EDGE_LEFT, EDGE_TOP, CORNER_TL),
        (HALF, 0, north, east, junction & NE, INNER_TR, EDGE_RIGHT, EDGE_TOP, CORNER_TR),
        (0, HALF, south, west, junction & SW, INNER_BL, EDGE_LEFT, EDGE_BOTTOM, CORNER_BL),
        (HALF, HALF, south, east, junction & SE, INNER_BR, EDGE_RIGHT, EDGE_BOTTOM, CORNER_BR),
    )
    tile = Image.new("RGBA", (CELL, CELL))
    for x, y, upright, sideways, diagonal, inner, upright_edge, sideways_edge, corner in picks:
        if upright and sideways:
            source = FILL if diagonal else inner
        elif upright:
            source = upright_edge
        elif sideways:
            source = sideways_edge
        else:
            source = corner
        tile.paste(quad(cells[source], x, y), (x, y))
    return tile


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


def save(path, states):
    per_row = max(1, math.ceil(math.sqrt(len(states))))
    sheet = Image.new("RGBA", (per_row * CELL, math.ceil(len(states) / per_row) * CELL))
    lines = ["# BEGIN DMI", "version = 4.0", "\twidth = %d" % CELL, "\theight = %d" % CELL]
    for index, (name, tile) in enumerate(states):
        sheet.paste(tile, ((index % per_row) * CELL, (index // per_row) * CELL))
        lines += ['state = "%s"' % name, "\tdirs = 1", "\tframes = 1"]
    lines.append("# END DMI")
    info = PngInfo()
    info.add_text("Description", "\n".join(lines) + "\n", zip=True)
    sheet.save(path, "PNG", pnginfo=info)
    print("wrote %s: %d states" % (path, len(states)))


def build(source, root):
    cells = load(source)
    save(os.path.join(root, "icons", "turf", "smooth", "walls", "mineral_earth.dmi"), [("mineral-%d" % junction, wall(cells, junction)) for junction in JUNCTIONS])
    floor = [("earth", cells[FLOORS[0]])] + [("earth%d" % (number + 1), cells[index]) for number, index in enumerate(FLOORS)]
    floor += [("earthbank-%s" % side, bank(cells, side)) for side in ("n", "s", "e", "w")]
    floor += [("earthbank-%s" % corner, bank_corner(cells, corner)) for corner in ("nw", "ne", "sw", "se")]
    save(os.path.join(root, "icons", "turf", "earth.dmi"), floor)


if __name__ == "__main__":
    build(sys.argv[1], os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
