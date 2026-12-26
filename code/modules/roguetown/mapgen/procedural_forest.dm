#define FOREST_CELL_OUTSIDE 0
#define FOREST_CELL_OPEN 1
#define FOREST_CELL_TRAIL 2
#define FOREST_CELL_SOLID 3
#define FOREST_CELL_LAKE 4
#define FOREST_CELL_RIVER 5
#define FOREST_CELL_BRIDGE 6
#define FOREST_IS_WATER(cell) ((cell) == FOREST_CELL_LAKE || (cell) == FOREST_CELL_RIVER)
#define FOREST_IS_LAND(cell) ((cell) == FOREST_CELL_OPEN || (cell) == FOREST_CELL_TRAIL)
#define SPAN_ALONG 1
#define SPAN_FROM 2
#define SPAN_UNTIL 3
#define SPAN_OVERHANG 4
#define FOREST_SHORE "shore"
#define FOREST_TRAIL "trail"
#define FOREST_TRAILSIDE "trailside"
#define FOREST_GLADE "glade"
#define FOREST_EDGE "edge"
#define FOREST_DEEP "deep"

/area/rogue/outdoors/woods/procedural
	name = "The Wild Wood"
	first_time_text = "THE WILD WOOD"
	var/thicket_fill = 52
	var/thicket_tree_chance = 70
	var/glade_tree_chance = 4
	var/undergrowth_chance = 22
	var/structure_margin = 3
	var/edge_margin = 2
	var/trail_sides = list(NORTH, SOUTH, EAST, WEST)
	var/trail_width = 2
	var/canopy_min = 1
	var/canopy_max = 3
	var/water_seed = 0
	var/rivers_min = 0
	var/rivers_max = 0
	var/river_width = 2
	var/river_clearance = 12
	var/road_clearance = 3
	var/river_meander = 6
	var/bridge_spacing = 190
	var/bridge_width = 3
	var/bridge_margin = 12
	var/bridge_out_chance = 10
	var/bridge_out_gap = 2
	var/list/bridge_gaps
	var/list/cut_off = list()
	var/bridges_made = 0
	var/bridge_type = /turf/open/floor/rogue/wood/ruined
	var/bridge_cross_type = /turf/open/floor/rogue/wood/ruined/turned
	var/list/trail_axes
	var/list/bridge_axes
	var/list/fords
	var/lakes_min = 0
	var/lakes_max = 0
	var/lake_size_min = 60
	var/lake_size_max = 220
	var/lake_clearance = 8
	var/islet_size = 12
	var/datum/strata_rng/water_rng
	var/list/undergrowth = list(
		/obj/structure/flora/roguegrass = 40,
		/obj/structure/flora/roguegrass/bush = 14,
		/obj/structure/flora/roguegrass/bush/westleach = 8,
		/obj/structure/flora/roguegrass/herb/random = 5,
		/obj/item/grown/log/tree/stick = 6,
		/obj/item/natural/stone = 6,
		/obj/structure/flora/roguetree/stump = 3,
		/obj/item/natural/rock = 2,
	)
	var/list/dense_undergrowth = list(
		/obj/structure/flora/roguetree/stump,
		/obj/structure/flora/roguetree/stump/log,
		/obj/item/natural/rock,
	)
	var/thicket_reach = 6
	var/canopy_step = 1
	var/shore_reach = 2
	var/trailside_reach = 2
	var/dirt_density = 0.55
	var/dirt_share = 35
	var/dirt_type = /turf/open/floor/rogue/dirt
	var/bank_type
	var/bank_dirt_bonus = 0.2
	var/list/bunches = list(
		/obj/structure/flora/roguegrass = 5,
		/obj/structure/flora/roguegrass/bush = 3,
		/obj/structure/flora/roguegrass/bush/westleach = 2,
		/obj/structure/flora/roguegrass/herb/random = 3,
		/obj/item/grown/log/tree/stick = 2,
		/obj/item/natural/stone = 3,
		/obj/structure/flora/roguetree/stump = 2,
	)
	var/list/habitats = list(
		/obj/structure/flora/roguegrass = list(FOREST_GLADE = 5, FOREST_SHORE = 14, FOREST_EDGE = 3, FOREST_DEEP = 2, FOREST_TRAILSIDE = 1),
		/obj/structure/flora/roguegrass/bush = list(FOREST_EDGE = 8, FOREST_DEEP = 2, FOREST_GLADE = 1),
		/obj/structure/flora/roguegrass/bush/westleach = list(FOREST_EDGE = 5, FOREST_GLADE = 2),
		/obj/structure/flora/roguegrass/herb/random = list(FOREST_GLADE = 8, FOREST_EDGE = 2, FOREST_SHORE = 2),
		/obj/item/grown/log/tree/stick = list(FOREST_DEEP = 5, FOREST_EDGE = 3, FOREST_TRAILSIDE = 3, FOREST_TRAIL = 2),
		/obj/item/natural/stone = list(FOREST_SHORE = 6, FOREST_TRAIL = 3, FOREST_TRAILSIDE = 2, FOREST_DEEP = 2, FOREST_GLADE = 1),
		/obj/structure/flora/roguetree/stump = list(FOREST_TRAILSIDE = 8, FOREST_EDGE = 3, FOREST_DEEP = 2),
		/obj/item/natural/rock = list(FOREST_SHORE = 4, FOREST_DEEP = 3, FOREST_GLADE = 1),
	)
	var/list/anywhere = list(FOREST_GLADE = 1, FOREST_SHORE = 1, FOREST_EDGE = 1, FOREST_DEEP = 1, FOREST_TRAILSIDE = 1)
	var/list/variants = list(
		/obj/structure/flora/roguegrass = list(
			FOREST_GLADE = list(
				/obj/structure/flora/roguegrass = 81,
				/obj/structure/flora/roguegrass/ausbushes/lavendergrass = 6,
				/obj/structure/flora/roguegrass/ausbushes/ppflowers = 5,
				/obj/structure/flora/roguegrass/ausbushes/ywflowers = 5,
				/obj/structure/flora/roguegrass/ausbushes/brflowers = 3,
			),
			FOREST_SHORE = list(
				/obj/structure/flora/roguegrass = 30,
				/obj/structure/flora/roguegrass/water = 40,
				/obj/structure/flora/roguegrass/water/reeds = 30,
			),
		),
		/obj/structure/flora/roguetree/stump = list(
			FOREST_DEEP = list(
				/obj/structure/flora/roguetree/stump = 60,
				/obj/structure/flora/roguetree/stump/log = 40,
			),
		),
	)
	var/list/bank_growth = list(
		/obj/structure/flora/roguegrass/water/reeds,
	)
	var/hive_type = /obj/structure/beehive/wild
	var/hive_spacing = 110
	var/hive_seclusion = 24
	var/hive_forage = 6
	var/hives_made = 0

/area/rogue/outdoors/woods/procedural/proc/generate_forest()
	var/list/turfs_by_z = list()
	for(var/turf/open/floor/ground in src)
		LAZYADD(turfs_by_z["[ground.z]"], ground)
	for(var/z_key in turfs_by_z)
		generate_level(turfs_by_z[z_key])

/area/rogue/outdoors/woods/procedural/proc/generate_level(list/ground_turfs)
	var/turf/first = ground_turfs[1]
	var/z = first.z
	var/min_x = world.maxx
	var/min_y = world.maxy
	var/max_x = 1
	var/max_y = 1
	for(var/turf/ground as anything in ground_turfs)
		min_x = min(min_x, ground.x)
		min_y = min(min_y, ground.y)
		max_x = max(max_x, ground.x)
		max_y = max(max_y, ground.y)
	var/width = max_x - min_x + 1
	var/height = max_y - min_y + 1

	var/list/cells = new /list(width * height)
	for(var/i in 1 to length(cells))
		cells[i] = FOREST_CELL_OUTSIDE
	for(var/turf/ground as anything in ground_turfs)
		if(is_natural_floor(ground) && !(locate(/obj) in ground))
			cells[(ground.x - min_x) + (ground.y - min_y) * width + 1] = FOREST_CELL_OPEN

	var/list/no_trees = new /list(width * height)
	trail_axes = new /list(width * height)
	bridge_axes = new /list(width * height)
	mark_clear_margins(cells, no_trees, width, height)
	carve_trails(cells, no_trees, width, height, min_x, min_y, z)
	var/list/flows = new /list(width * height)
	if(rivers_max || lakes_max)
		plan_waters(cells, flows, width, height, z)
		fill_waters(cells, flows, no_trees, width, height, min_x, min_y, z)
		if(length(bridge_gaps))
			find_cut_off(cells, width, height, min_x, min_y, z)
		bridge_gaps = null
	trail_axes = null
	bridge_axes = null

	for(var/i in 1 to length(cells))
		if(cells[i] == FOREST_CELL_TRAIL)
			var/turf/open/floor/trail = locate(min_x + (i - 1) % width, min_y + round((i - 1) / width), z)
			trail.ChangeTurf(/turf/open/floor/rogue/dirt/road)

	var/thicket = rustg_cnoise_generate("[thicket_fill]", "4", "4", "4", "[width]", "[height]")
	var/seed = "[rand(1, 1000000)]"
	var/list/wooded = new /list(width * height)
	for(var/i in 1 to min(length(thicket), width * height))
		wooded[i] = text2ascii(thicket, i) == 49
	var/list/order = list()
	var/list/boundary = list()
	var/list/banks = list()
	var/list/verges = list()
	var/list/busy = list()
	var/list/home = new /list(width * height)
	var/list/spots = list(FOREST_SHORE = list(), FOREST_TRAIL = list(), FOREST_TRAILSIDE = list(), FOREST_GLADE = list(), FOREST_EDGE = list(), FOREST_DEEP = list())
	for(var/i in 1 to length(cells))
		switch(cells[i])
			if(FOREST_CELL_OUTSIDE)
				busy += i
				continue
			if(FOREST_CELL_TRAIL)
				busy += i
				home[i] = FOREST_TRAIL
				spots[FOREST_TRAIL] += i
				continue
			if(FOREST_CELL_OPEN)
				order += i
			else
				continue
		var/edged = FALSE
		var/wet = FALSE
		var/worn = FALSE
		for(var/direction in GLOB.cardinals)
			var/next = beside(i, direction, width, height)
			if(!next)
				continue
			if(!wooded[next] != !wooded[i])
				edged = TRUE
			if(FOREST_IS_WATER(cells[next]))
				wet = TRUE
			else if(cells[next] == FOREST_CELL_TRAIL)
				worn = TRUE
		if(edged)
			boundary += i
		if(wet)
			banks += i
		if(worn)
			verges += i
	shuffle_inplace(order)
	var/list/depth = spread_from(boundary, width, height, thicket_reach)
	var/list/reach = spread_from(banks, width, height, shore_reach)
	var/list/wear = spread_from(verges, width, height, trailside_reach)
	var/list/wanted = list()
	var/list/soil = list()
	var/list/shores = list()
	var/list/richness = new /list(width * height)
	var/dirt_cells = 0

	for(var/index in order)
		var/cell_x = (index - 1) % width
		var/cell_y = round((index - 1) / width)
		var/in_thicket = wooded[index]
		var/deep = depth[index] || thicket_reach + 1
		var/density = clamp(text2num(rustg_noise_get_at_coordinates(seed, "[cell_x / 14]", "[cell_y / 14]")) || 0, 0, 1)
		if(!no_trees[index] && prob(in_thicket ? thicket_tree_chance * (0.35 + density) : glade_tree_chance) && can_place_solid(cells, width, height, cell_x, cell_y))
			cells[index] = FOREST_CELL_SOLID
			if(prob(80))
				new /obj/structure/flora/newtree(locate(min_x + cell_x, min_y + cell_y, z), in_thicket ? clamp(canopy_min + round((deep - 1) / canopy_step) + (prob(30) ? pick(-1, 1) : 0), canopy_min, canopy_max) : rand(canopy_min, canopy_max))
			else
				new /obj/structure/flora/roguetree(locate(min_x + cell_x, min_y + cell_y, z))
			continue
		home[index] = reach[index] ? FOREST_SHORE : (wear[index] ? FOREST_TRAILSIDE : (deep <= 1 ? FOREST_EDGE : (in_thicket ? FOREST_DEEP : FOREST_GLADE)))
		spots[home[index]] += index
		if(in_thicket && density > dirt_density)
			dirt_cells++
		if(bank_type && reach[index] == 1)
			shores += index
		else if(in_thicket || reach[index] == 1)
			soil += index
			richness[index] = density + (reach[index] == 1 ? bank_dirt_bonus : 0)
		if(prob(in_thicket ? undergrowth_chance : undergrowth_chance * 0.6))
			wanted[pickweight(undergrowth)]++

	lay_dirt(soil, richness, round(dirt_cells * dirt_share / 100), width, min_x, min_y, z)
	for(var/index in shores)
		var/turf/open/floor/shore = locate(min_x + (index - 1) % width, min_y + round((index - 1) / width), z)
		shore.ChangeTurf(bank_type)
	var/list/taken = grow_undergrowth(cells, no_trees, home, spots, reach, wanted, width, height, min_x, min_y, z)
	place_hives(cells, no_trees, home, wooded, taken, order, busy, width, height, min_x, min_y, z)

/area/rogue/outdoors/woods/procedural/proc/spread_from(list/frontier, width, height, limit)
	var/list/steps = new /list(width * height)
	for(var/index in frontier)
		steps[index] = 1
	var/cursor = 1
	while(cursor <= length(frontier))
		var/index = frontier[cursor++]
		if(steps[index] >= limit)
			continue
		for(var/direction in GLOB.cardinals)
			var/next = beside(index, direction, width, height)
			if(next && !steps[next])
				steps[next] = steps[index] + 1
				frontier += next
	return steps

/area/rogue/outdoors/woods/procedural/proc/lay_dirt(list/soil, list/richness, amount, width, min_x, min_y, z)
	if(amount <= 0)
		return
	var/list/tally = new /list(101 + round(bank_dirt_bonus * 100))
	for(var/index in soil)
		tally[round(richness[index] * 100) + 1]++
	var/cutoff = length(tally)
	var/spare = amount
	while(cutoff > 1 && tally[cutoff] <= spare)
		spare -= tally[cutoff]
		cutoff--
	for(var/index in soil)
		var/bucket = round(richness[index] * 100) + 1
		if(bucket < cutoff || (bucket == cutoff && --spare < 0))
			continue
		var/turf/open/floor/ground = locate(min_x + (index - 1) % width, min_y + round((index - 1) / width), z)
		ground.ChangeTurf(dirt_type)

/area/rogue/outdoors/woods/procedural/proc/grow_undergrowth(list/cells, list/no_trees, list/home, list/spots, list/reach, list/wanted, width, height, min_x, min_y, z)
	var/list/taken = new /list(width * height)
	for(var/growth in wanted)
		var/list/likes = habitats[growth] || anywhere
		var/list/odds = list()
		for(var/habitat in likes)
			if(length(spots[habitat]))
				odds[habitat] = likes[habitat] * length(spots[habitat])
		if(!length(odds))
			continue
		var/left = wanted[growth]
		var/mean = bunches[growth]
		for(var/attempt in 1 to left * 3)
			if(left <= 0)
				break
			var/habitat = pickweight(odds)
			var/list/looks = variants[growth]?[habitat]
			left -= grow_bunch(cells, no_trees, home, reach, taken, likes, pick(spots[habitat]), looks ? pickweight(looks) : growth, mean ? min(left, max(1, round(-mean * log(rand(1, 1000) / 1000), 1))) : 1, width, height, min_x, min_y, z)
	return taken

/area/rogue/outdoors/woods/procedural/proc/grow_bunch(list/cells, list/no_trees, list/home, list/reach, list/taken, list/likes, seed, kind, size, width, height, min_x, min_y, z)
	var/dense = (kind in dense_undergrowth)
	var/bankside = (kind in bank_growth)
	var/span = CEILING(sqrt(size), 1)
	. = 0
	for(var/attempt in 1 to size * 3)
		var/cell_x = (seed - 1) % width + (attempt == 1 ? 0 : round((rand() + rand() - 1) * span, 1))
		var/cell_y = round((seed - 1) / width) + (attempt == 1 ? 0 : round((rand() + rand() - 1) * span, 1))
		if(cell_x < 0 || cell_y < 0 || cell_x >= width || cell_y >= height)
			continue
		var/index = cell_x + cell_y * width + 1
		if(taken[index] || !home[index] || !likes[home[index]] || (bankside && reach[index] != 1))
			continue
		if(dense)
			if(no_trees[index] || !can_place_solid(cells, width, height, cell_x, cell_y))
				continue
			cells[index] = FOREST_CELL_SOLID
		taken[index] = kind
		new kind(locate(min_x + cell_x, min_y + cell_y, z))
		if(++. >= size)
			break

/area/rogue/outdoors/woods/procedural/proc/place_hives(list/cells, list/no_trees, list/home, list/wooded, list/taken, list/order, list/busy, width, height, min_x, min_y, z)
	var/list/herbs = list()
	for(var/index in order)
		if(ispath(taken[index], /obj/structure/flora/roguegrass/herb))
			herbs += index
	if(!hive_type || !length(herbs))
		return
	var/list/forage = spread_from(herbs, width, height, hive_forage)
	var/list/traffic = spread_from(busy, width, height, hive_seclusion)
	var/list/hives = list()
	for(var/index in order)
		if(home[index] != FOREST_EDGE || wooded[index] || taken[index] || no_trees[index] || !forage[index] || traffic[index])
			continue
		var/cell_x = (index - 1) % width
		var/cell_y = round((index - 1) / width)
		var/crowded = FALSE
		for(var/hive in hives)
			if(max(abs((hive - 1) % width - cell_x), abs(round((hive - 1) / width) - cell_y)) < hive_spacing)
				crowded = TRUE
				break
		if(crowded || !can_place_solid(cells, width, height, cell_x, cell_y))
			continue
		cells[index] = FOREST_CELL_SOLID
		hives += index
		new hive_type(locate(min_x + cell_x, min_y + cell_y, z))
	hives_made += length(hives)
	log_world("Forest [name] level [z]: [length(hives)] wild hives")

/area/rogue/outdoors/woods/procedural/proc/can_place_solid(list/cells, width, height, cell_x, cell_y)
	for(var/offset_y in -1 to 1)
		var/near_y = cell_y + offset_y
		if(near_y < 0 || near_y >= height)
			continue
		for(var/offset_x in -1 to 1)
			var/near_x = cell_x + offset_x
			if(near_x < 0 || near_x >= width)
				continue
			if(cells[near_x + near_y * width + 1] == FOREST_CELL_SOLID)
				return FALSE
	return TRUE

/area/rogue/outdoors/woods/procedural/proc/mark_clear_margins(list/cells, list/no_trees, width, height)
	for(var/cell_y in 0 to height - 1)
		for(var/cell_x in 0 to width - 1)
			var/index = cell_x + cell_y * width + 1
			if(cell_x < edge_margin || cell_y < edge_margin || cell_x >= width - edge_margin || cell_y >= height - edge_margin)
				no_trees[index] = TRUE
			if(cells[index] != FOREST_CELL_OUTSIDE)
				continue
			for(var/near_y in max(0, cell_y - structure_margin) to min(height - 1, cell_y + structure_margin))
				for(var/near_x in max(0, cell_x - structure_margin) to min(width - 1, cell_x + structure_margin))
					no_trees[near_x + near_y * width + 1] = TRUE

/area/rogue/outdoors/woods/procedural/proc/trail_start(list/cells, width, height, min_x, min_y, z, side, side_x, side_y)
	var/back = REVERSE_DIR(side)
	var/lowest
	for(var/index in 1 to length(cells))
		if(cells[index] != FOREST_CELL_OPEN)
			continue
		var/behind = beside(index, back, width, height)
		if(!behind || cells[behind] != FOREST_CELL_OUTSIDE)
			continue
		if(!is_surface(locate(min_x + (behind - 1) % width, min_y + round((behind - 1) / width), z), /turf/open/floor/rogue/dirt/road))
			continue
		var/lane = ((index - 1) % width) * side_x + round((index - 1) / width) * side_y
		if(!. || lane < lowest)
			. = index
			lowest = lane
	return . || 0

/area/rogue/outdoors/woods/procedural/proc/carve_trails(list/cells, list/no_trees, width, height, min_x, min_y, z)
	for(var/side in trail_sides)
		var/walk_x = round(width / 2)
		var/walk_y = round(height / 2)
		var/sideways = turn(side, 90)
		var/side_x = (sideways & EAST) ? 1 : ((sideways & WEST) ? -1 : 0)
		var/side_y = (sideways & NORTH) ? 1 : ((sideways & SOUTH) ? -1 : 0)
		var/ahead_x = (side & EAST) ? 1 : ((side & WEST) ? -1 : 0)
		var/ahead_y = (side & NORTH) ? 1 : ((side & SOUTH) ? -1 : 0)
		var/start = trail_start(cells, width, height, min_x, min_y, z, side, side_x, side_y)
		if(start)
			walk_x = (start - 1) % width
			walk_y = round((start - 1) / width)
		var/drift = 0
		while(walk_x >= 0 && walk_y >= 0 && walk_x < width && walk_y < height)
			for(var/lane in 0 to trail_width - 1)
				var/lane_x = walk_x + side_x * lane
				var/lane_y = walk_y + side_y * lane
				if(lane_x < 0 || lane_y < 0 || lane_x >= width || lane_y >= height)
					continue
				var/index = lane_x + lane_y * width + 1
				no_trees[index] = TRUE
				if(cells[index] != FOREST_CELL_OPEN)
					continue
				cells[index] = FOREST_CELL_TRAIL
				trail_axes[index] = ahead_x ? EAST : NORTH
			if(prob(30))
				drift = clamp(drift + pick(-1, 1), -1, 1)
				walk_x += side_x * drift
				walk_y += side_y * drift
			walk_x += ahead_x
			walk_y += ahead_y

/area/rogue/outdoors/woods/procedural/proc/plan_waters(list/cells, list/flows, width, height, z)
	if(!water_seed)
		water_seed = rand(1, 999999)
	water_rng = new(water_seed)
	bridges_made = 0
	bridge_gaps = list()
	var/rivers = water_rng.between(rivers_min, rivers_max)
	if(rivers)
		rivers = plan_rivers(cells, flows, width, height, rivers)
	var/lakes = water_rng.between(lakes_min, lakes_max)
	var/lakes_made = 0
	for(var/i in 1 to lakes)
		lakes_made += plan_lake(cells, width, height)
	connect_land(cells, flows, width, height)
	for(var/index in bridge_gaps)
		cells[index] = isnull(flows[index]) ? FOREST_CELL_TRAIL : FOREST_CELL_RIVER
	log_world("Forest waters [name] level [z] seed [water_seed]: [rivers] rivers, [bridges_made] bridges[length(bridge_gaps) ? " (one is out)" : ""], [lakes_made] lakes")
	water_rng = null

/area/rogue/outdoors/woods/procedural/proc/river_index(along, across, width, height, southward)
	var/cell_x = southward ? across : along
	var/cell_y = southward ? height - 1 - along : across
	if(cell_x < 0 || cell_y < 0 || cell_x >= width || cell_y >= height)
		return 0
	return cell_x + cell_y * width + 1

/area/rogue/outdoors/woods/procedural/proc/plan_rivers(list/cells, list/flows, width, height, rivers)
	var/southward = water_rng.chance(50)
	var/list/keep_out = built_span(cells, width, height, southward)
	var/side = water_rng.chance(50) ? 1 : -1
	var/list/courses = list()
	var/list/roads = list()
	for(var/i in 1 to rivers)
		fords = list()
		var/list/course = plan_river(cells, flows, width, height, southward, keep_out, side)
		if(course)
			courses += list(course)
			roads += list(fords)
		side = -side
	fords = null
	resolve_flows(flows, width, height, southward)
	plan_bridges(cells, flows, width, height, southward, courses, roads)
	return length(courses)

/area/rogue/outdoors/woods/procedural/proc/built_span(list/cells, width, height, southward)
	var/length = southward ? height : width
	var/breadth = southward ? width : height
	var/first_along = length
	var/last_along = -1
	var/first_across = breadth
	var/last_across = -1
	var/list/beyond = new /list(width * height)
	var/list/frontier = list()
	for(var/index in 1 to width * height)
		var/cell_x = (index - 1) % width
		var/cell_y = round((index - 1) / width)
		if(cells[index] == FOREST_CELL_OUTSIDE && (cell_x == 0 || cell_y == 0 || cell_x == width - 1 || cell_y == height - 1))
			beyond[index] = TRUE
			frontier += index
	var/cursor = 1
	while(cursor <= length(frontier))
		var/index = frontier[cursor++]
		for(var/direction in GLOB.cardinals)
			var/next = beside(index, direction, width, height)
			if(next && !beyond[next] && cells[next] == FOREST_CELL_OUTSIDE)
				beyond[next] = TRUE
				frontier += next
	for(var/along in 0 to length - 1)
		for(var/across in 0 to breadth - 1)
			var/index = river_index(along, across, width, height, southward)
			if(cells[index] != FOREST_CELL_OUTSIDE || beyond[index])
				continue
			first_along = min(first_along, along)
			last_along = max(last_along, along)
			first_across = min(first_across, across)
			last_across = max(last_across, across)
	if(last_along < 0)
		return null
	return list(first_along - river_clearance, last_along + river_clearance, first_across - river_clearance, last_across + river_clearance)

/area/rogue/outdoors/woods/procedural/proc/plan_river(list/cells, list/flows, width, height, southward, list/keep_out, side)
	var/length = southward ? height : width
	var/breadth = southward ? width : height
	var/inset = min(round(breadth / 4), river_width + river_meander + 2)
	var/pass_from = round(length / 2)
	var/pass_until = pass_from
	var/pass_across
	if(keep_out)
		pass_from = keep_out[1]
		pass_until = keep_out[2]
		var/near = side > 0 ? keep_out[4] + river_meander : keep_out[3] - river_meander
		var/far = side > 0 ? breadth - inset : inset
		pass_across = water_rng.between(min(near, far), max(near, far))
	else
		pass_across = water_rng.between(inset, breadth - inset)
		side = pass_across * 2 >= breadth ? 1 : -1
	var/list/roadside = road_banks(width, height, southward, side)
	var/swing = max(0, round(pass_from * 0.4))
	var/across = clamp(pass_across + water_rng.between(-swing, swing), inset, breadth - inset)
	swing = max(0, round((length - pass_until) * 0.4))
	var/mouth = clamp(pass_across + water_rng.between(-swing, swing), inset, breadth - inset)
	var/phase = water_rng.next() * 360
	var/drift = 0
	var/last = round(across, 1)
	var/list/course = list()
	var/carved = FALSE
	for(var/along in 0 to length - 1)
		var/passing = along <= pass_until
		var/left = max(1, passing ? pass_from - along : length - along)
		var/goal = (passing ? pass_across : mouth) + sin(phase + along * 7) * river_meander
		drift = clamp(drift * 0.7 + clamp((goal - across) / min(left, 40), -0.7, 0.7) * 0.4 + (water_rng.next() - 0.5) * 0.5, -1, 1)
		across = clamp(across + drift, river_width, breadth - 1 - river_width)
		if(keep_out && along >= pass_from && along <= pass_until)
			across = side > 0 ? max(across, keep_out[4]) : min(across, keep_out[3])
		var/bank = roadside[along + 1]
		if(!isnull(bank))
			across = side > 0 ? max(across, bank) : min(across, bank)
		var/center = round(across, 1)
		course += center
		for(var/cut in min(last, center) to max(last, center))
			if(carve_river_cell(cells, flows, width, height, southward, along, cut))
				carved = TRUE
		last = center
	return carved ? course : null

/area/rogue/outdoors/woods/procedural/proc/road_banks(width, height, southward, side)
	var/length = southward ? height : width
	var/breadth = southward ? width : height
	var/road_axis = southward ? NORTH : EAST
	var/clearance = (river_width + road_clearance) * side
	. = new /list(length)
	for(var/along in 0 to length - 1)
		for(var/across in 0 to breadth - 1)
			if(trail_axes[river_index(along, across, width, height, southward)] != road_axis)
				continue
			var/bank = across + clearance
			if(isnull(.[along + 1]) || (bank - .[along + 1]) * side > 0)
				.[along + 1] = bank

/area/rogue/outdoors/woods/procedural/proc/carve_river_cell(list/cells, list/flows, width, height, southward, along, across)
	for(var/offset_along in -river_width to river_width)
		var/reach = river_width - abs(offset_along)
		for(var/offset_across in -reach to reach)
			var/index = river_index(along + offset_along, across + offset_across, width, height, southward)
			if(!index)
				continue
			switch(cells[index])
				if(FOREST_CELL_OPEN)
					cells[index] = FOREST_CELL_RIVER
				if(FOREST_CELL_TRAIL)
					cells[index] = FOREST_CELL_RIVER
					if(trail_axes[index] == (southward ? EAST : NORTH))
						fords += along + offset_along
				else
					continue
			flows[index] = 0
			. = TRUE

/area/rogue/outdoors/woods/procedural/proc/plan_bridges(list/cells, list/flows, width, height, southward, list/courses, list/roads)
	for(var/river in 1 to length(courses))
		var/list/course = courses[river]
		var/list/crossing = road_span(cells, width, height, southward, course, roads[river])
		var/on_road = !!crossing
		if(!crossing)
			crossing = wild_span(cells, width, height, southward, course)
		if(!crossing)
			continue
		lay_span(cells, width, height, southward, crossing)
		if(on_road)
			join_road(cells, width, height, southward, crossing)
			if(water_rng.chance(bridge_out_chance))
				bridge_gaps += missing_end(flows, width, height, southward, crossing)
		for(var/heading in list(-1, 1))
			var/list/span = crossing
			while(span)
				span = next_span(cells, width, height, southward, course, span[SPAN_ALONG], heading)
				if(span)
					lay_span(cells, width, height, southward, span)

/area/rogue/outdoors/woods/procedural/proc/river_cell(list/cells, along, across, width, height, southward)
	var/index = river_index(along, across, width, height, southward)
	return index ? cells[index] : FOREST_CELL_OUTSIDE

/area/rogue/outdoors/woods/procedural/proc/survey_span(list/cells, width, height, southward, list/course, along)
	if(along < 0 || along + bridge_width > length(course))
		return null
	var/from = INFINITY
	var/until = -INFINITY
	var/water = 0
	for(var/lane in along to along + bridge_width - 1)
		var/low = course[lane + 1]
		if(river_cell(cells, lane, low, width, height, southward) != FOREST_CELL_RIVER)
			return null
		var/high = low
		while(river_cell(cells, lane, low - 1, width, height, southward) == FOREST_CELL_RIVER)
			low--
		while(river_cell(cells, lane, high + 1, width, height, southward) == FOREST_CELL_RIVER)
			high++
		from = min(from, low)
		until = max(until, high)
		water += high - low + 1
	for(var/lane in along to along + bridge_width - 1)
		for(var/across in from - 1 to until + 1)
			var/cell = river_cell(cells, lane, across, width, height, southward)
			if(FOREST_IS_LAND(cell))
				continue
			if(cell != FOREST_CELL_RIVER || across < from || across > until)
				return null
	return list(along, from, until, (until - from + 1) * bridge_width - water)

/area/rogue/outdoors/woods/procedural/proc/road_span(list/cells, width, height, southward, list/course, list/road)
	if(!length(road))
		return null
	var/total = 0
	for(var/along in road)
		total += along
	var/ideal = round(total / length(road) - (bridge_width - 1) / 2, 1)
	var/cheapest = INFINITY
	for(var/reach in 0 to length(course))
		if(. && reach > bridge_margin)
			return
		for(var/along in list(ideal - reach, ideal + reach))
			var/list/span = survey_span(cells, width, height, southward, course, along)
			if(!span)
				continue
			var/cost = span[SPAN_OVERHANG] + reach * 2
			if(cost < cheapest)
				cheapest = cost
				. = span

/area/rogue/outdoors/woods/procedural/proc/wild_span(list/cells, width, height, southward, list/course)
	var/start = water_rng.between(0, length(course) - bridge_width)
	for(var/reach in 0 to length(course))
		for(var/along in list(start + reach, start - reach))
			var/list/span = survey_span(cells, width, height, southward, course, along)
			if(span)
				return span

/area/rogue/outdoors/woods/procedural/proc/next_span(list/cells, width, height, southward, list/course, from, heading)
	var/room = heading > 0 ? length(course) - bridge_width - bridge_margin - from : from - bridge_margin
	for(var/distance in bridge_spacing to room)
		if(. && distance > bridge_spacing + bridge_margin * 2)
			return
		var/list/span = survey_span(cells, width, height, southward, course, from + distance * heading)
		if(span && (!. || span[SPAN_OVERHANG] < .[SPAN_OVERHANG]))
			. = span

/area/rogue/outdoors/woods/procedural/proc/lay_span(list/cells, width, height, southward, list/span)
	for(var/lane in span[SPAN_ALONG] to span[SPAN_ALONG] + bridge_width - 1)
		for(var/across in span[SPAN_FROM] to span[SPAN_UNTIL])
			var/index = river_index(lane, across, width, height, southward)
			cells[index] = FOREST_CELL_BRIDGE
			bridge_axes[index] = southward ? EAST : NORTH
	bridges_made++

/area/rogue/outdoors/woods/procedural/proc/join_road(list/cells, width, height, southward, list/span)
	var/first = span[SPAN_ALONG]
	var/last = first + bridge_width - 1
	for(var/outward in list(-1, 1))
		var/end = outward < 0 ? span[SPAN_FROM] : span[SPAN_UNTIL]
		var/road
		for(var/reach in 0 to max(width, height))
			if(river_cell(cells, last + reach, end + outward, width, height, southward) == FOREST_CELL_TRAIL)
				road = last + reach
				break
			if(river_cell(cells, first - reach, end + outward, width, height, southward) == FOREST_CELL_TRAIL)
				road = first - reach
				break
		if(isnull(road))
			continue
		for(var/lane in min(road, first) to max(road, last))
			for(var/step in 1 to trail_width)
				var/index = river_index(lane, end + outward * step, width, height, southward)
				if(index && cells[index] == FOREST_CELL_OPEN)
					cells[index] = FOREST_CELL_TRAIL

/area/rogue/outdoors/woods/procedural/proc/missing_end(list/flows, width, height, southward, list/span)
	var/outward = water_rng.chance(50) ? 1 : -1
	var/end = outward > 0 ? span[SPAN_UNTIL] : span[SPAN_FROM]
	var/longest = span[SPAN_UNTIL] - span[SPAN_FROM] - 1
	var/rows = 0
	for(var/lane in span[SPAN_ALONG] to span[SPAN_ALONG] + bridge_width - 1)
		var/bank = 0
		while(bank < longest && isnull(flows[river_index(lane, end - bank * outward, width, height, southward)]))
			bank++
		rows = max(rows, min(bank + bridge_out_gap, longest))
	. = list()
	for(var/lane in span[SPAN_ALONG] to span[SPAN_ALONG] + bridge_width - 1)
		for(var/row in 0 to rows - 1)
			. += river_index(lane, end - row * outward, width, height, southward)

/area/rogue/outdoors/woods/procedural/proc/find_cut_off(list/cells, width, height, min_x, min_y, z)
	var/list/reached = new /list(width * height)
	var/home = round(width / 2) + round(height / 2) * width + 1
	var/list/frontier = list(home)
	reached[home] = TRUE
	var/cursor = 1
	while(cursor <= length(frontier))
		var/index = frontier[cursor++]
		for(var/direction in GLOB.cardinals)
			var/next = beside(index, direction, width, height)
			if(next && !reached[next] && !FOREST_IS_WATER(cells[next]))
				reached[next] = TRUE
				frontier += next
	for(var/index in 1 to length(cells))
		if(!reached[index] && !FOREST_IS_WATER(cells[index]))
			cut_off[locate(min_x + (index - 1) % width, min_y + round((index - 1) / width), z)] = TRUE

/area/rogue/outdoors/woods/procedural/proc/beside(index, direction, width, height)
	switch(direction)
		if(NORTH)
			return index + width <= width * height ? index + width : 0
		if(SOUTH)
			return index > width ? index - width : 0
		if(EAST)
			return index % width ? index + 1 : 0
		if(WEST)
			return (index - 1) % width ? index - 1 : 0

/area/rogue/outdoors/woods/procedural/proc/resolve_flows(list/flows, width, height, southward)
	var/downstream = southward ? SOUTH : EAST
	var/list/probes = southward ? list(SOUTH, EAST, WEST, NORTH) : list(EAST, NORTH, SOUTH, WEST)
	var/list/distance = new /list(width * height)
	var/list/frontier = list()
	for(var/index in 1 to length(flows))
		if(isnull(flows[index]))
			continue
		flows[index] = downstream
		if(!beside(index, downstream, width, height))
			distance[index] = 0
			frontier += index
	var/cursor = 1
	while(cursor <= length(frontier))
		var/index = frontier[cursor++]
		for(var/direction in probes)
			var/next = beside(index, direction, width, height)
			if(!next || isnull(flows[next]) || !isnull(distance[next]))
				continue
			distance[next] = distance[index] + 1
			frontier += next
	for(var/index in frontier)
		if(!distance[index])
			continue
		for(var/direction in probes)
			var/next = beside(index, direction, width, height)
			if(next && !isnull(distance[next]) && distance[next] < distance[index])
				flows[index] = direction
				break

/area/rogue/outdoors/woods/procedural/proc/lake_fits(list/cells, width, height, index, clearance)
	var/cell_x = (index - 1) % width
	var/cell_y = round((index - 1) / width)
	if(cell_x < clearance || cell_y < clearance || cell_x >= width - clearance || cell_y >= height - clearance)
		return FALSE
	for(var/near_y in cell_y - clearance to cell_y + clearance)
		for(var/near_x in cell_x - clearance to cell_x + clearance)
			var/near = cells[near_x + near_y * width + 1]
			if(near != FOREST_CELL_OPEN && near != FOREST_CELL_LAKE)
				return FALSE
	return TRUE

/area/rogue/outdoors/woods/procedural/proc/lake_neighbours(list/cells, width, index)
	. = 0
	for(var/row in -1 to 1)
		for(var/column in -1 to 1)
			if((row || column) && cells[index + row * width + column] == FOREST_CELL_LAKE)
				.++

/area/rogue/outdoors/woods/procedural/proc/plan_lake(list/cells, width, height)
	var/start
	for(var/attempt in 1 to 40)
		var/index = water_rng.between(1, width * height)
		if(cells[index] == FOREST_CELL_OPEN && lake_fits(cells, width, height, index, lake_clearance))
			start = index
			break
	if(!start)
		return FALSE
	cells[start] = FOREST_CELL_LAKE
	var/list/pool = list(start)
	var/size = water_rng.between(lake_size_min, lake_size_max)
	for(var/drop in 1 to size * 6)
		if(length(pool) >= size)
			break
		var/next = beside(pool[water_rng.between(1, length(pool))], GLOB.cardinals[water_rng.between(1, 4)], width, height)
		if(!next || cells[next] != FOREST_CELL_OPEN || !lake_fits(cells, width, height, next, structure_margin))
			continue
		cells[next] = FOREST_CELL_LAKE
		pool += next
	var/list/filled = list()
	for(var/index in pool)
		for(var/direction in GLOB.cardinals)
			var/next = beside(index, direction, width, height)
			if(cells[next] == FOREST_CELL_OPEN && lake_neighbours(cells, width, next) >= 5 && lake_fits(cells, width, height, next, structure_margin))
				filled |= next
	for(var/index in filled)
		cells[index] = FOREST_CELL_LAKE
	var/list/loose = list()
	for(var/index in pool)
		if(lake_neighbours(cells, width, index) < 4)
			loose += index
	for(var/index in loose)
		cells[index] = FOREST_CELL_OPEN
	return TRUE

/area/rogue/outdoors/woods/procedural/proc/connect_land(list/cells, list/flows, width, height)
	var/list/labels = new /list(width * height)
	var/list/lands = list()
	var/mainland = 0
	for(var/start in 1 to length(cells))
		if(labels[start] || FOREST_IS_WATER(cells[start]))
			continue
		var/list/land = list(start)
		lands += list(land)
		var/label = length(lands)
		labels[start] = label
		var/cursor = 1
		while(cursor <= length(land))
			var/index = land[cursor++]
			for(var/direction in GLOB.cardinals)
				var/next = beside(index, direction, width, height)
				if(next && !labels[next] && !FOREST_IS_WATER(cells[next]))
					labels[next] = label
					land += next
		if(!mainland || length(land) > length(lands[mainland]))
			mainland = label
	var/list/joined = new /list(length(lands))
	joined[mainland] = TRUE
	var/progress = TRUE
	while(progress)
		progress = FALSE
		for(var/label in 1 to length(lands))
			if(joined[label])
				continue
			var/list/land = lands[label]
			if(length(land) <= islet_size)
				for(var/index in land)
					if(cells[index] != FOREST_CELL_OUTSIDE)
						cells[index] = isnull(flows[index]) ? FOREST_CELL_LAKE : FOREST_CELL_RIVER
			else if(!span_to(cells, flows, labels, joined, land, width, height))
				continue
			joined[label] = TRUE
			progress = TRUE

/area/rogue/outdoors/woods/procedural/proc/span_to(list/cells, list/flows, list/labels, list/joined, list/land, width, height)
	var/label = labels[land[1]]
	var/shortest = INFINITY
	var/span_start
	var/span_direction
	for(var/index in land)
		if(cells[index] == FOREST_CELL_OUTSIDE)
			continue
		for(var/direction in GLOB.cardinals)
			var/next = beside(index, direction, width, height)
			var/length = 0
			while(next && FOREST_IS_WATER(cells[next]) && length < shortest)
				length++
				next = beside(next, direction, width, height)
			if(!length || length >= shortest || !next || cells[next] == FOREST_CELL_OUTSIDE || !joined[labels[next]])
				continue
			shortest = length
			span_start = index
			span_direction = direction
	if(!span_start)
		return FALSE
	var/plank = beside(span_start, span_direction, width, height)
	for(var/i in 1 to shortest)
		cells[plank] = FOREST_CELL_BRIDGE
		bridge_axes[plank] = (span_direction & (EAST|WEST)) ? EAST : NORTH
		labels[plank] = label
		if(isnull(flows[plank]))
			flows[plank] = 0
		plank = beside(plank, span_direction, width, height)
	bridges_made++
	return TRUE

/area/rogue/outdoors/woods/procedural/proc/lay_bridge(list/cells, width, height, index, turf/ground)
	var/static/list/rails = list("[NORTH]" = /obj/structure/fluff/railing/border/north, "[SOUTH]" = /obj/structure/fluff/railing/border, "[EAST]" = /obj/structure/fluff/railing/border/east, "[WEST]" = /obj/structure/fluff/railing/border/west)
	var/upright = bridge_axes[index] == NORTH
	ground = ground.ChangeTurf(upright ? bridge_cross_type : bridge_type)
	for(var/side in GLOB.cardinals)
		if(!(side & (EAST|WEST)) != !upright)
			continue
		var/beyond = beside(index, side, width, height)
		if(beyond && cells[beyond] != FOREST_CELL_BRIDGE)
			var/rail_type = rails["[side]"]
			new rail_type(ground)

/area/rogue/outdoors/woods/procedural/proc/fill_waters(list/cells, list/flows, list/no_trees, width, height, min_x, min_y, z)
	for(var/index in 1 to length(cells))
		var/cell = cells[index]
		if(!FOREST_IS_WATER(cell) && cell != FOREST_CELL_BRIDGE)
			continue
		var/cell_x = (index - 1) % width
		var/cell_y = round((index - 1) / width)
		for(var/near_y in max(0, cell_y - 1) to min(height - 1, cell_y + 1))
			for(var/near_x in max(0, cell_x - 1) to min(width - 1, cell_x + 1))
				no_trees[near_x + near_y * width + 1] = TRUE
		var/turf/ground = locate(min_x + cell_x, min_y + cell_y, z)
		var/flow = flows[index]
		var/bed_type = flow ? /turf/open/floor/rogue/water_bed/river : /turf/open/floor/rogue/water_bed
		var/surface_type = flow ? /turf/open/water/river/flow/deep : /turf/open/water/cleanshallow/deep
		if(cell == FOREST_CELL_BRIDGE)
			if(!isnull(flow))
				ground.carve_water_bed(bed_type, flow || SOUTH)
			lay_bridge(cells, width, height, index, ground)
		else
			ground.carve_water(bed_type, surface_type, flow || SOUTH)

#undef FOREST_CELL_OUTSIDE
#undef FOREST_CELL_OPEN
#undef FOREST_CELL_TRAIL
#undef FOREST_CELL_SOLID
#undef FOREST_CELL_LAKE
#undef FOREST_CELL_RIVER
#undef FOREST_CELL_BRIDGE
#undef FOREST_IS_WATER
#undef FOREST_IS_LAND
#undef SPAN_ALONG
#undef SPAN_FROM
#undef SPAN_UNTIL
#undef SPAN_OVERHANG
#undef FOREST_SHORE
#undef FOREST_TRAIL
#undef FOREST_TRAILSIDE
#undef FOREST_GLADE
#undef FOREST_EDGE
#undef FOREST_DEEP
