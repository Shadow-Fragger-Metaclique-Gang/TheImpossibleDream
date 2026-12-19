import os

SIZE = 256
ROCK_LEVELS = 3
Z_GROUND = ROCK_LEVELS + 1
Z_UPPER = Z_GROUND + 1
Z_ROOF = Z_UPPER + 1
Z_TOP = Z_ROOF + 2

AREA_LODGE = "/area/rogue/indoors/horde_lodge"
AREA_CLEARING = "/area/rogue/outdoors/woods/horde_clearing"
AREA_FOREST = "/area/rogue/outdoors/woods/procedural/horde"
AREA_ROOF = "/area/rogue/outdoors/town/roofs"
AREA_ROCK = "/area/rogue/under/strata/horde"

ROCK = "/turf/closed/mineral/rogue"
GRASS = "/turf/open/floor/rogue/grass"
ROAD = "/turf/open/floor/rogue/dirt/road"
AIR = "/turf/open/transparent/openspace"
WOOD = "/turf/open/floor/rogue/wood"
WALL = "/turf/closed/wall/mineral/rogue/wooddark"
STONE_WALL = "/turf/closed/wall/mineral/rogue/stone"
ROOF = "/turf/open/floor/rogue/rooftop/green"
CELLAR = "/turf/open/floor/rogue/blocks"

GROUND = [
    "WWWWWWWWwWWWWWWWWW",
    "WRRZRXXW.rWOOHBkFW",
    "w..^...W..4......w",
    "Wr....XWlXWcccc.KW",
    "Wr...lXW..WTTTT.PW",
    "WWWW1WWW.SWcccc.YW",
    "Wi...i..l.Wl...lkW",
    "W.cccc....WWW1WWWW",
    "w.TTTT.l...F...F.w",
    "W.cccc..G..cccc.lW",
    "D..........TTTT..D",
    "Wl...l....rcccc.XW",
    "WWWwWWwWDDWWWWWwWW",
]
UPPER = [
    "oooooooooooooooooo",
    "oWWWwWWWwWWWWwWWWo",
    "oWbL.LbW..WRR.R.Wo",
    "ow..l..W..4.....Do",
    "oWbL.LbW.ZW..l.XWo",
    "oD.....W.^W....XWo",
    "oWbL.LbW..WWWWWWWo",
    "ow..l..8..4.....wo",
    "oWbL.LbW..WMN..bWo",
    "oWC...CW..WB.lbbWo",
    "oWWWwWWWDWWWWwWWWo",
    "oooooooooooooooooo",
    "oooooooooooooooooo",
]
CELLAR_PLAN = [
    "#######Vss########",
    "#qq.qqp.Am########",
    "#..S..l...########",
    "#l....+..l########",
    "#lppppp###########",
]
CELLAR_PLAN += ["#" * len(GROUND[0])] * (len(GROUND) - len(CELLAR_PLAN))

WIDTH = len(GROUND[0])
HEIGHT = len(GROUND)
LODGE_X = (SIZE - WIDTH) // 2 + 1
LODGE_Y = (SIZE - HEIGHT) // 2 + 1
CLEARING = 5
NORTH, SOUTH, EAST, WEST = 1, 2, 4, 8
STEPS = {NORTH: (-1, 0), SOUTH: (1, 0), EAST: (0, 1), WEST: (0, -1)}
WALLS = "W#Vs"
SOLID = "XCYpqkBHrTKPMN"
INNER_DOORS = {"1": NORTH, "2": SOUTH, "4": EAST, "8": WEST}


def cell(plan, row, col):
    return plan[row][col] if 0 <= row < HEIGHT and 0 <= col < WIDTH else "o"


def inward(plan, row, col):
    ch = plan[row][col]
    if ch in INNER_DOORS:
        return INNER_DOORS[ch]
    for side, (down, right) in STEPS.items():
        if cell(plan, row - down, col - right) == "o":
            return side
    raise ValueError("%s at row %d col %d is not in an outer wall" % (ch, row, col))


def railings(row, col):
    sides = []
    if row == 0:
        sides.append(1)
    if row == HEIGHT - 1:
        sides.append(2)
    if col == 0:
        sides.append(8)
    if col == WIDTH - 1:
        sides.append(4)
    return ["/obj/structure/fluff/railing/wood{\n\tdir = %d\n\t}" % side for side in sides]


def stair_railings(plan, row, col):
    sides = []
    if plan[row][col] == "S":
        sides = [side for side, step in ((4, 1), (8, -1)) if plan[row][col + step] not in "W#"]
    elif plan[row][col] not in "W#^oZ":
        if col > 0 and plan[row][col - 1] == "^":
            sides.append(8)
        if col < WIDTH - 1 and plan[row][col + 1] == "^":
            sides.append(4)
        if row > 0 and plan[row - 1][col] == "^":
            sides.append(1)
    return ["/obj/structure/fluff/railing/wood{\n\tdir = %d\n\t}" % side for side in sides]


def lodge_tile(plan, row, col, level):
    ch = plan[row][col]
    floor = WOOD
    area = AREA_LODGE
    if level == ROCK_LEVELS:
        floor = CELLAR
    objs = []
    if ch == "W":
        return [WALL], area
    if ch == "s":
        return [STONE_WALL], area
    if ch == "V":
        return ["/obj/structure/roguemachine/goldface/public/lodge", STONE_WALL], area
    if ch == "#":
        return [ROCK], AREA_ROCK
    if ch == "^":
        return [AIR], area
    if ch == "o":
        return railings(row, col) + [floor], AREA_CLEARING
    if ch == "w":
        objs.append("/obj/structure/roguewindow/openclose{\n\tdir = %d\n\t}" % inward(plan, row, col))
    elif ch == "D" or ch in INNER_DOORS:
        objs.append("/obj/structure/mineral_door/wood/deadbolt{\n\tdir = %d\n\t}" % inward(plan, row, col))
    elif ch in ("S", "Z"):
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
    elif ch == "r":
        objs.append("/obj/structure/rack/rogue/shelf/biggest")
    elif ch == "i":
        objs.append("/obj/machinery/light/rogue/candle")
    elif ch == "X":
        objs.append("/obj/structure/closet/crate/chest")
    elif ch == "Y":
        objs.append("/obj/structure/closet/crate/chest/crate/horde_rations")
    elif ch == "p":
        objs.append("/obj/structure/closet/crate/chest/crate/horde_rations/provisions")
    elif ch == "q":
        objs.append("/obj/structure/fermentation_keg/water")
    elif ch == "A":
        objs.append('/obj/structure/roguemachine/atm{\n\tlocation_tag = "The Last Lodge"\n\t}')
    elif ch == "m":
        objs.append("/obj/structure/roguemachine/mail/lodge")
    elif ch == "+":
        objs.append("/obj/effect/landmark/strata_origin")
    elif ch == "M":
        objs += ["/obj/structure/table/wood/poor", "/obj/item/natural/bundle/cloth/bandage/full", "/obj/item/needle", "/obj/item/natural/cloth", "/obj/item/natural/cloth"]
    elif ch == "N":
        objs += ["/obj/structure/table/wood/poor", "/obj/item/reagent_containers/glass/bottle/rogue/healthpot", "/obj/item/reagent_containers/glass/bottle/rogue/healthpot", "/obj/item/reagent_containers/glass/bottle/rogue/antidote"]
    elif ch != ".":
        raise ValueError("unknown plan glyph %r" % ch)
    return stair_railings(plan, row, col) + objs + [floor], area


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
        if z == ROCK_LEVELS and in_lodge(x, y):
            row, col = plan_cell(CELLAR_PLAN, x, y)
            return lodge_tile(CELLAR_PLAN, row, col, z)
        return [ROCK], AREA_ROCK
    if in_lodge(x, y):
        row, col = plan_cell(GROUND, x, y)
        if z == Z_GROUND:
            return lodge_tile(GROUND, row, col, z)
        if z == Z_UPPER:
            return lodge_tile(UPPER, row, col, z)
        if z == Z_ROOF:
            row, col = plan_cell(UPPER, x, y)
            if UPPER[row][col] == "o":
                return [AIR], AREA_CLEARING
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


def check_access(plan):
    tiles = {(row, col): ch for row, line in enumerate(plan) for col, ch in enumerate(line) if ch not in WALLS + "wo^"}
    seen = set()
    queue = [next(spot for spot, ch in tiles.items() if ch == ".")]
    while queue:
        spot = queue.pop()
        if spot in seen or tiles.get(spot, "X") in SOLID:
            continue
        seen.add(spot)
        queue += [(spot[0] + down, spot[1] + right) for down, right in STEPS.values()]
    for (row, col), ch in tiles.items():
        near = {(row + down, col + right) for down, right in STEPS.values()}
        assert (near & seen) if ch in SOLID else (row, col) in seen, "%s at row %d col %d cannot be reached" % (ch, row, col)
    for row, line in enumerate(plan):
        for col, ch in enumerate(line):
            if ch == "V":
                assert (row + 1, col) in seen, "%s at row %d col %d cannot be reached from its south" % (ch, row, col)
            if ch in "wD" or ch in INNER_DOORS:
                down, right = STEPS[inward(plan, row, col)]
                assert (row + down, col + right) in seen, "%s at row %d col %d cannot be worked from inside" % (ch, row, col)


def build():
    for plan in (CELLAR_PLAN, GROUND, UPPER):
        assert len(plan) == HEIGHT and all(len(r) == WIDTH for r in plan), "plan rows must be %dx%d" % (WIDTH, HEIGHT)
    for plan in (CELLAR_PLAN, GROUND, UPPER):
        for row, line in enumerate(plan):
            for col, ch in enumerate(line):
                if ch in "FRimA":
                    assert plan[row - 1][col] in WALLS, "%s at row %d col %d needs a wall to its north" % (ch, row, col)
        check_access(plan)
    for lower, upper in ((CELLAR_PLAN, GROUND), (GROUND, UPPER)):
        for row, line in enumerate(lower):
            for col, ch in enumerate(line):
                if ch == "S":
                    assert upper[row][col] == "^", "floor above needs an opening over the stair at row %d col %d" % (row, col)
                    top = min(r for r, l in enumerate(lower) if l[col] == "S")
                    assert upper[top - 1][col] == "Z", "floor above needs a landing stair north of the flight in col %d" % col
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
