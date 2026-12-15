import os

SIZE = 128
ROCK_LEVELS = 3
Z_GROUND = ROCK_LEVELS + 1
Z_UPPER = Z_GROUND + 1
Z_ROOF = Z_UPPER + 1
Z_TOP = Z_ROOF + 2

AREA_LODGE = "/area/rogue/indoors/horde_lodge"
AREA_CLEARING = "/area/rogue/outdoors/woods/horde_clearing"
AREA_FOREST = "/area/rogue/outdoors/woods/procedural"
AREA_ROOF = "/area/rogue/outdoors/town/roofs"
AREA_ROCK = "/area/rogue/under/cave"

ROCK = "/turf/closed/mineral/random/rogue"
GRASS = "/turf/open/floor/rogue/grass"
ROAD = "/turf/open/floor/rogue/dirt/road"
AIR = "/turf/open/transparent/openspace"
WOOD = "/turf/open/floor/rogue/wood"
WALL = "/turf/closed/wall/mineral/rogue/wooddark"
ROOF = "/turf/open/floor/rogue/rooftop/green"

GROUND = [
    "WWWwWWWwWWWWWWWWWWwWDWWW",
    "Wb.b.b.b.bW..WBOOH...kkW",
    "Wl.......lW..W........lW",
    "W.L.L.L.L.W..W.KKK.PP.Rw",
    "wC.......CW.SW........RW",
    "W.L.L.L.L.W.SW.......lXW",
    "W.........W.SW........Xw",
    "Wb.b...b.bW..W.........W",
    "WWWWWDWW$WW..WWWWWDWWWWW",
    "WRR.....l........F....RW",
    "w......................w",
    "W..TTTT.......TTTT.....W",
    "D..cccc.......cccc.....D",
    "W..........G...........W",
    "w..TTTT.......TTTT.....w",
    "W..cccc.......cccc.....W",
    "Wl..........X.........lW",
    "WWWWwWWwWWWDDWWWWwWWwWWW",
]

UPPER = [
    "WWwWWwWWwWWwWWwWWwWWwWWW",
    "Wb.b.b.b.b......RRXX.XXW",
    "w.....................lw",
    "Wl..........S..........W",
    "W...........^..........W",
    "w...........^.....TT...w",
    "W...........^.....cc...W",
    "Wb.b.b.b.b.............W",
    "W......................W",
    "w..TTT.................w",
    "W..ccc...........RR.RR.W",
    "W......................W",
    "w..b.b.b.b.......XX.XX.w",
    "W......................W",
    "Wl....................lW",
    "w......................w",
    "W..........l...........W",
    "WWwWWwWWwWWwWWwWWwWWwWWW",
]

WIDTH = len(GROUND[0])
HEIGHT = len(GROUND)
LODGE_X = (SIZE - WIDTH) // 2 + 1
LODGE_Y = (SIZE - HEIGHT) // 2 + 1
CLEARING = 5


def window_dir(row, col):
    if row == 0:
        return 1
    if row == HEIGHT - 1:
        return 2
    if col == 0:
        return 8
    return 4


def lodge_tile(plan, row, col, level):
    ch = plan[row][col]
    floor = WOOD
    objs = []
    if ch == "W":
        return [WALL], AREA_LODGE
    if ch == "$":
        return ["/obj/structure/roguemachine/goldface/public", WALL], AREA_LODGE
    if ch == "^":
        return [AIR], AREA_LODGE
    if ch == "w":
        objs.append("/obj/structure/roguewindow/openclose/reinforced{\n\tdir = %d\n\t}" % window_dir(row, col))
    elif ch == "D":
        objs.append("/obj/structure/mineral_door/wood")
    elif ch == "S":
        objs.append("/obj/structure/stairs{\n\tdir = 1\n\t}")
    elif ch == "b":
        objs += ["/obj/structure/bed/rogue/inn", "/obj/item/bedsheet/rogue/fabric"]
    elif ch == "L":
        objs.append("/obj/effect/landmark/start/adventurerlate")
    elif ch == "G":
        objs.append("/obj/effect/landmark/horde_objective")
    elif ch == "l":
        objs.append("/obj/machinery/light/rogue/candle/floorcandle")
    elif ch == "T":
        objs.append("/obj/structure/table/wood/poor")
    elif ch == "c":
        objs.append("/obj/structure/chair/stool/rogue")
    elif ch == "F":
        objs.append("/obj/machinery/light/rogue/campfire/fireplace")
    elif ch == "O":
        objs.append("/obj/machinery/light/rogue/oven/south")
    elif ch == "H":
        objs += ["/obj/machinery/light/rogue/hearth", "/obj/item/reagent_containers/glass/bucket/pot"]
    elif ch == "K":
        objs += ["/obj/structure/table/wood/poor", "/obj/item/cooking/pan", "/obj/item/rogueweapon/huntingknife/chefknife", "/obj/item/kitchen/rollingpin"]
    elif ch == "P":
        objs += ["/obj/structure/table/wood/poor", "/obj/item/cooking/platter", "/obj/item/reagent_containers/glass/bowl", "/obj/item/kitchen/spoon", "/obj/item/reagent_containers/glass/cup/wooden"]
    elif ch == "k":
        objs.append("/obj/structure/fermentation_keg/random/water")
    elif ch == "B":
        objs.append("/obj/item/roguebin/water")
    elif ch == "C":
        objs.append("/obj/structure/closet/crate/roguecloset/inn")
    elif ch == "R":
        objs.append("/obj/structure/rack/rogue/shelf")
    elif ch == "X":
        objs.append("/obj/structure/closet/crate/chest")
    elif ch != ".":
        raise ValueError("unknown plan glyph %r" % ch)
    return objs + [floor], AREA_LODGE


def in_lodge(x, y):
    return LODGE_X <= x < LODGE_X + WIDTH and LODGE_Y <= y < LODGE_Y + HEIGHT


def in_clearing(x, y):
    return LODGE_X - CLEARING <= x < LODGE_X + WIDTH + CLEARING and LODGE_Y - CLEARING <= y < LODGE_Y + HEIGHT + CLEARING


def plan_cell(plan, x, y):
    return HEIGHT - 1 - (y - LODGE_Y), x - LODGE_X


def door_columns():
    cols = set()
    rows = set()
    for row, line in enumerate(GROUND):
        for col, ch in enumerate(line):
            if ch != "D":
                continue
            if row in (0, HEIGHT - 1):
                cols.add((row, LODGE_X + col))
            if col in (0, WIDTH - 1):
                rows.add((col, LODGE_Y + HEIGHT - 1 - row))
    return cols, rows


def ground_path(x, y):
    cols, rows = door_columns()
    for row, cx in cols:
        if x == cx:
            if row == HEIGHT - 1 and y < LODGE_Y:
                return True
            if row == 0 and y >= LODGE_Y + HEIGHT:
                return True
    for col, cy in rows:
        if y == cy:
            if col == 0 and x < LODGE_X:
                return True
            if col == WIDTH - 1 and x >= LODGE_X + WIDTH:
                return True
    return False


def tile(x, y, z):
    if z <= ROCK_LEVELS:
        return [ROCK], AREA_ROCK
    if in_lodge(x, y):
        row, col = plan_cell(GROUND, x, y)
        if z == Z_GROUND:
            return lodge_tile(GROUND, row, col, z)
        if z == Z_UPPER:
            return lodge_tile(UPPER, row, col, z)
        if z == Z_ROOF:
            return [ROOF], AREA_ROOF
        return [AIR], AREA_CLEARING
    if z == Z_GROUND:
        if in_clearing(x, y):
            extra = []
            if (x, y) == (LODGE_X - 2, LODGE_Y - 2):
                extra = ["/obj/effect/landmark/observer_start"]
            elif (x, y) == (LODGE_X - 2, LODGE_Y + HEIGHT + 1):
                extra = ["/obj/effect/landmark/latejoin"]
            elif (x, y) == (LODGE_X + WIDTH + 1, LODGE_Y - 2):
                extra = ["/obj/effect/landmark/deaths_door/exit"]
            elif (x, y) == (LODGE_X + WIDTH + 1, LODGE_Y + HEIGHT + 1):
                extra = ["/obj/effect/landmark/forlorne"]
            return extra + [ROAD if ground_path(x, y) else GRASS], AREA_CLEARING
        return [GRASS], AREA_FOREST
    return [AIR], AREA_CLEARING


def key_name(index):
    letters = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
    return letters[index // len(letters)] + letters[index % len(letters)]


def build():
    for plan in (GROUND, UPPER):
        assert len(plan) == HEIGHT and all(len(r) == WIDTH for r in plan), "plan rows must be %dx%d" % (WIDTH, HEIGHT)
    for row, line in enumerate(GROUND):
        for col, ch in enumerate(line):
            if ch == "S":
                assert UPPER[row][col] == "^", "upper floor needs an opening above the stair at row %d col %d" % (row, col)
                top = min(r for r, l in enumerate(GROUND) if l[col] == "S")
                assert UPPER[top - 1][col] == "S", "upper floor needs a landing stair north of the flight in col %d" % col
    keys = {}
    grid = {}
    for z in range(1, Z_TOP + 1):
        for x in range(1, SIZE + 1):
            for y in range(1, SIZE + 1):
                parts, area = tile(x, y, z)
                content = tuple(parts + [area])
                if content not in keys:
                    keys[content] = key_name(len(keys))
                grid[(x, y, z)] = keys[content]
    out = ["//MAP CONVERTED BY dmm2tgm.py THIS HEADER COMMENT PREVENTS RECONVERSION, DO NOT REMOVE"]
    for content, key in sorted(keys.items(), key=lambda kv: kv[1]):
        out.append('"%s" = (\n%s)' % (key, ",\n".join(content)))
    for z in range(1, Z_TOP + 1):
        for x in range(1, SIZE + 1):
            out.append("")
            out.append('(%d,1,%d) = {"' % (x, z))
            for y in range(SIZE, 0, -1):
                out.append(grid[(x, y, z)])
            out.append('"}')
    root = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    target = os.path.join(root, "_maps", "map_files", "hordemode", "hordemode.dmm")
    os.makedirs(os.path.dirname(target), exist_ok=True)
    with open(target, "w", newline="\n") as handle:
        handle.write("\n".join(out) + "\n")
    print("wrote %s: %d keys, lodge at (%d,%d) %dx%d" % (target, len(keys), LODGE_X, LODGE_Y, WIDTH, HEIGHT))


if __name__ == "__main__":
    build()
