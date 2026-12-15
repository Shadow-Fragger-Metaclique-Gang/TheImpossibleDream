#define FOREST_CELL_OUTSIDE 0
#define FOREST_CELL_OPEN 1
#define FOREST_CELL_TRAIL 2
#define FOREST_CELL_SOLID 3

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
		/obj/item/natural/rock,
	)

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
		cells[(ground.x - min_x) + (ground.y - min_y) * width + 1] = FOREST_CELL_OPEN

	var/list/no_trees = new /list(width * height)
	mark_clear_margins(cells, no_trees, width, height)
	carve_trails(cells, no_trees, width, height)

	for(var/i in 1 to length(cells))
		if(cells[i] == FOREST_CELL_TRAIL)
			var/turf/open/floor/trail = locate(min_x + (i - 1) % width, min_y + round((i - 1) / width), z)
			trail.ChangeTurf(/turf/open/floor/rogue/dirt/road)

	var/thicket = rustg_cnoise_generate("[thicket_fill]", "4", "4", "4", "[width]", "[height]")
	var/seed = "[rand(1, 1000000)]"
	var/list/order = list()
	for(var/i in 1 to length(cells))
		if(cells[i] == FOREST_CELL_OPEN)
			order += i
	shuffle_inplace(order)

	for(var/index in order)
		var/cell_x = (index - 1) % width
		var/cell_y = round((index - 1) / width)
		var/turf/open/floor/ground = locate(min_x + cell_x, min_y + cell_y, z)
		var/in_thicket = length(thicket) >= index && copytext(thicket, index, index + 1) == "1"
		var/density = clamp(text2num(rustg_noise_get_at_coordinates(seed, "[cell_x / 14]", "[cell_y / 14]")) || 0, 0, 1)
		if(!no_trees[index] && prob(in_thicket ? thicket_tree_chance * (0.35 + density) : glade_tree_chance) && can_place_solid(cells, width, height, cell_x, cell_y))
			cells[index] = FOREST_CELL_SOLID
			if(prob(80))
				new /obj/structure/flora/newtree(ground, rand(canopy_min, canopy_max))
			else
				new /obj/structure/flora/roguetree(ground)
			continue
		if(in_thicket && density > 0.55 && prob(35))
			ground.ChangeTurf(/turf/open/floor/rogue/dirt)
		if(!prob(in_thicket ? undergrowth_chance : undergrowth_chance * 0.6))
			continue
		var/growth = pickweight(undergrowth)
		if(growth in dense_undergrowth)
			if(no_trees[index] || !can_place_solid(cells, width, height, cell_x, cell_y))
				continue
			cells[index] = FOREST_CELL_SOLID
		new growth(ground)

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

/area/rogue/outdoors/woods/procedural/proc/carve_trails(list/cells, list/no_trees, width, height)
	for(var/side in trail_sides)
		var/walk_x = round(width / 2)
		var/walk_y = round(height / 2)
		var/sideways = turn(side, 90)
		var/side_x = (sideways & EAST) ? 1 : ((sideways & WEST) ? -1 : 0)
		var/side_y = (sideways & NORTH) ? 1 : ((sideways & SOUTH) ? -1 : 0)
		var/ahead_x = (side & EAST) ? 1 : ((side & WEST) ? -1 : 0)
		var/ahead_y = (side & NORTH) ? 1 : ((side & SOUTH) ? -1 : 0)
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
			if(prob(30))
				drift = clamp(drift + pick(-1, 1), -1, 1)
				walk_x += side_x * drift
				walk_y += side_y * drift
			walk_x += ahead_x
			walk_y += ahead_y

#undef FOREST_CELL_OUTSIDE
#undef FOREST_CELL_OPEN
#undef FOREST_CELL_TRAIL
#undef FOREST_CELL_SOLID
