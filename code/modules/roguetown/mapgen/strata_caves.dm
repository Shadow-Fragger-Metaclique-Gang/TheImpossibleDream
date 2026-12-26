#define CAVE_ROCK 46
#define CAVE_SHAFT 42
#define CAVE_PATCHED 13

/datum/cave_biome
	var/area_type = /area/rogue/under/cave
	var/floor_type = /turf/open/floor/rogue/stone/naturalstone
	var/patch_type
	var/soil_type = /turf/open/floor/rogue/dirt
	var/bank_type
	var/datum/rock_look/rock_look
	var/patch_cover = 50
	var/pool = "."
	var/pool_cover = 0
	var/scatter_chance = 10
	var/list/scatter = list()
	var/bulk_chance = 4
	var/list/bulk = list()
	var/fringe_chance = 0
	var/list/fringe = list()
	var/shore_chance = 0
	var/list/shore = list()
	var/scene_chance = 0
	var/list/scenes = list()
	var/list/bunches = list(
		/obj/structure/flora/tinymushrooms = 9,
		/obj/structure/flora/roguegrass = 6,
		/obj/structure/spider/stickyweb/solo = 6,
		/obj/structure/flora/rogueshroom = 5,
		/obj/structure/glowshroom = 5,
		/obj/structure/flora/mushroomcluster = 4,
		/obj/item/natural/stone = 4,
		/obj/structure/flora/roguegrass/thorn_bush = 3,
	)
	var/list/alone = list(
		/obj/structure/flora/roguegrass = 50,
		/obj/item/natural/stone = 50,
	)

/datum/cave_room
	var/datum/cave_biome/biome
	var/turf/center
	var/size = 0
	var/exits = 0
	var/far = 0
	var/clear = 0
	var/list/turf/cells = list()

/datum/cave_scene
	var/min_clear = 3
	var/dead_end = FALSE
	var/far = 0
	var/reach = 3
	var/soil = FALSE
	var/soil_reach = 1
	var/list/heart = list()
	var/list/fill = list()
	var/rim_chance = 0
	var/list/rim = list()

/datum/cave_scene/proc/fits(datum/cave_room/room)
	return room.clear >= min_clear && room.far >= far && (!dead_end || room.exits == 1)

/area/rogue/under/strata
	var/cave_seed = 0
	var/list/cave_biomes = list()
	var/list/cave_mix = list()
	var/cave_links = 5
	var/cave_mouths = 0
	var/cave_bedrock = 0
	var/cave_mouth_margin = 16
	var/list/cave_apart = list()
	var/list/cave_spaced
	var/cave_keep_top = 26
	var/cave_keep_deep = 22
	var/cave_budget_top = 16
	var/cave_budget_step = 12
	var/cave_shape = "min_bsp=28;room_fill=56;corridor=1;loops=35;noise=37;coherence=6;steps=5"
	var/list/turf/cave_landings = list()
	var/cave_floors = 0
	var/cave_blend = 3
	var/cave_blend_share = 50
	var/cave_outcrop = 55
	var/cave_rubble_chance = 14
	var/list/cave_rubble = list(
		/obj/structure/roguerock = 5,
		/obj/item/natural/stone = 5,
		/obj/item/natural/rock = 2,
	)
	var/cave_path_reach = 40
	var/cave_path_stub = 8
	var/list/cave_finds = list()
	var/list/cave_scene_sites = list()

/area/rogue/under/strata/proc/generate_caves()
	if(!length(cave_biomes))
		return
	if(!impossible_rust_load())
		log_world("Caves [name] skipped: ImpossibleRust is unavailable")
		return
	var/started = REALTIMEOFDAY
	if(!cave_seed)
		cave_seed = rand(1, 999999)
	var/bottom = world.maxz
	var/top = 1
	for(var/turf/closed/mineral/rock in src)
		bottom = min(bottom, rock.z)
		top = max(top, rock.z)
	var/levels = top - bottom + 1
	if(levels <= cave_bedrock || length(cave_mix) != levels - cave_bedrock)
		stack_trace("[type] has [levels] rock levels, [cave_bedrock] of them solid, but [length(cave_mix)] cave mixes")
		return
	var/list/datum/cave_biome/biomes = list()
	var/list/pools = list()
	var/list/cover = list()
	var/list/patches = list()
	for(var/biome_type in cave_biomes)
		var/datum/cave_biome/biome = new biome_type
		biomes += biome
		pools += biome.pool
		cover += biome.pool_cover
		patches += biome.patch_type ? biome.patch_cover : 0
	var/list/settings = list("w=[world.maxx]", "h=[world.maxy]", "levels=[levels]", "solid=[cave_bedrock]", "seed=[cave_seed]", "links=[cave_links]", "mouths=[cave_mouths]", "keep_top=[cave_keep_top]", "keep_deep=[cave_keep_deep]", "pools=[pools.Join()]", "cover=[cover.Join(",")]", "patches=[patches.Join(",")]", cave_shape)
	for(var/level in 1 to levels)
		var/list/mix = cave_mix[max(level - cave_bedrock, 1)]
		settings += "mix[level - 1]=[mix.Join(",")]"
	for(var/turf/candidate as anything in GLOB.strata_origins)
		if(candidate.z >= bottom && candidate.z <= top)
			settings += "keep_x=[candidate.x - 1]"
			settings += "keep_y=[candidate.y - 1]"
			break
	var/list/planes = list()
	for(var/z in bottom to top)
		planes += plan_rock(z)
	if(cave_mouths)
		planes += plan_mouths(top + 1)
	var/plan = call_ext(IMPOSSIBLE_RUST, "byond:cave_generate")(settings.Join(";"), planes.Join())
	if(!istext(plan) || copytext(plan, 1, 5) == "ERR:")
		stack_trace("Cave generation failed: [plan]")
		return
	var/list/rows = splittext(plan, "\n")
	var/list/datum/cave_room/rooms = list()
	if(length(rows) >= levels * world.maxy * 2 + 2)
		for(var/entry in splittext(rows[levels * world.maxy * 2 + 2], ";"))
			if(!entry)
				continue
			var/list/fields = splittext(entry, ",")
			var/datum/cave_room/room = new
			room.center = locate(text2num(fields[3]) + 1, text2num(fields[4]) + 1, bottom + text2num(fields[2]))
			room.size = text2num(fields[5])
			room.exits = text2num(fields[6])
			room.far = text2num(fields[7])
			room.biome = biomes[text2num(fields[8]) + 1]
			room.clear = text2num(fields[9])
			rooms += room
	var/list/areas = list()
	var/list/roomy = list()
	var/list/narrow = list()
	var/list/wet = list()
	for(var/level in 1 to levels)
		areas += list(new /list(length(biomes)))
		paint_caves(rows, (level - 1) * world.maxy, bottom + level - 1, biomes, areas[level], roomy, narrow, wet, rooms, (levels + level - 1) * world.maxy + 1)
		for(var/area/cave as anything in areas[level])
			cave?.ambush_budget = cave_budget_top + cave_budget_step * (levels - level)
	for(var/turf/spot as anything in wet)
		fill_cave_pool(spot, wet[spot], spot.z > bottom)
	for(var/turf/spot as anything in wet)
		for(var/turf/near as anything in RANGE_TURFS(1, spot))
			var/datum/cave_biome/look = roomy[near] || narrow[near]
			if(look?.bank_type)
				near.ChangeTurf(look.bank_type, null, CHANGETURF_IGNORE_AIR)
	for(var/stair in splittext(rows[levels * world.maxy + 1], ";"))
		if(stair)
			carve_cave_stair(splittext(stair, ","), bottom, top)
	dress_caves(roomy, narrow, wet, rooms)
	cave_floors = length(roomy) + length(narrow)
	log_world("Caves [name] seed [cave_seed]: [cave_floors] floor turfs, [length(wet)] pool turfs, [length(rooms)] rooms, [length(cave_scene_sites)] scenes and [length(cave_landings)] mouths on [levels] levels in [(REALTIMEOFDAY - started) / 10]s")

/area/rogue/under/strata/proc/plan_rock(z)
	var/width = world.maxx
	var/list/cells = new /list(width * world.maxy)
	for(var/turf/spot as anything in block(locate(1, 1, z), locate(width, world.maxy, z)))
		cells[(spot.y - 1) * width + spot.x] = (spot.type == host_rock && spot.loc == src) ? "0" : "1"
	return cells.Join()

/area/rogue/under/strata/proc/plan_mouths(z)
	var/width = world.maxx
	var/list/cells = new /list(width * world.maxy)
	for(var/i in 1 to length(cells))
		cells[i] = "1"
	for(var/area/rogue/outdoors/woods/procedural/forest in world)
		for(var/turf/open/floor/rogue/ground in forest)
			if(ground.z != z || min(ground.x, ground.y, width + 1 - ground.x, world.maxy + 1 - ground.y) <= cave_mouth_margin)
				continue
			if(is_surface(ground, /turf/open/floor/rogue/dirt/road) || !(is_grass_floor(ground) || is_dirt_floor(ground)) || ground.is_flooded() || (locate(/obj/structure/flora/newtree) in ground))
				continue
			cells[(ground.y - 1) * width + ground.x] = "0"
	return cells.Join()

/area/rogue/under/strata/proc/paint_caves(list/rows, offset, z, list/datum/cave_biome/biomes, list/areas, list/roomy, list/narrow, list/wet, list/datum/cave_room/rooms, room_offset)
	var/width = world.maxx
	var/list/kinds = new /list(width * world.maxy)
	for(var/cell_y in 1 to world.maxy)
		var/row = rows[offset + cell_y]
		for(var/cell_x in 1 to length(row))
			var/code = text2ascii(row, cell_x)
			if(code == CAVE_ROCK || code == CAVE_SHAFT)
				continue
			var/kind = code - (code >= 97 ? 96 : (code < 65 ? 47 : 64))
			kinds[(cell_y - 1) * width + cell_x] = kind > CAVE_PATCHED ? kind - CAVE_PATCHED : kind
	var/list/lenders = blend_biomes(kinds, width)
	var/list/regions = list()
	for(var/kind in 1 to length(biomes))
		regions += list(list())
	for(var/cell_y in 1 to world.maxy)
		var/row = rows[offset + cell_y]
		for(var/cell_x in 1 to length(row))
			var/kind = kinds[(cell_y - 1) * width + cell_x]
			if(!kind)
				continue
			var/code = text2ascii(row, cell_x)
			var/pooled = code < 65
			var/patched = !pooled && code - (code >= 97 ? 96 : 64) > CAVE_PATCHED
			var/datum/cave_biome/biome = biomes[kind]
			var/datum/cave_biome/look = pooled ? biome : biomes[lenders[(cell_y - 1) * width + cell_x] || kind]
			var/turf/spot = locate(cell_x, cell_y, z)
			spot = spot.ChangeTurf((patched && look.patch_type) || look.floor_type, null, CHANGETURF_DEFER_CHANGE | CHANGETURF_IGNORE_AIR)
			regions[kind] += spot
			if(pooled)
				wet[spot] = biome.pool
				continue
			if(code >= 97)
				narrow[spot] = look
			else
				roomy[spot] = look
			if(!length(rooms))
				continue
			var/owner = (text2ascii(rows[room_offset + cell_y], cell_x * 2 - 1) - 48) * 75 + text2ascii(rows[room_offset + cell_y], cell_x * 2) - 48
			if(owner > 0 && owner <= length(rooms))
				var/datum/cave_room/room = rooms[owner]
				room.cells += spot
	for(var/kind in 1 to length(biomes))
		if(!length(regions[kind]))
			continue
		var/datum/cave_biome/biome = biomes[kind]
		var/area/cave = new biome.area_type
		cave.rock_look = biome.rock_look
		cave.contents += regions[kind]
		areas[kind] = cave
	wear_cave_rock(kinds, lenders, width, z, biomes)

/area/rogue/under/strata/proc/wear_cave_rock(list/kinds, list/lenders, width, z, list/datum/cave_biome/biomes)
	var/cells = length(kinds)
	var/list/owners = new /list(cells)
	var/list/frontier = list()
	for(var/index in 1 to cells)
		if(kinds[index])
			owners[index] = lenders[index] || kinds[index]
			frontier += index
	var/list/offsets = list(1, -1, width, -width)
	var/cursor = 1
	while(cursor <= length(frontier))
		var/index = frontier[cursor++]
		for(var/offset in offsets)
			var/next = index + offset
			if(next < 1 || next > cells || owners[next] || (offset == 1 && !(index % width)) || (offset == -1 && index % width == 1))
				continue
			owners[next] = owners[index]
			frontier += next
	for(var/index in frontier)
		if(kinds[index])
			continue
		var/datum/cave_biome/biome = biomes[owners[index]]
		if(!biome.rock_look)
			continue
		var/turf/closed/mineral/rogue/rock = locate((index - 1) % width + 1, round((index - 1) / width) + 1, z)
		if(istype(rock) && rock.loc == src)
			rock.wear_rock(biome.rock_look)

/area/rogue/under/strata/proc/blend_biomes(list/kinds, width)
	var/list/lenders = new /list(length(kinds))
	if(cave_blend <= 0)
		return lenders
	var/list/steps = new /list(length(kinds))
	var/list/offsets = list(1, -1, width, -width)
	var/list/frontier = list()
	for(var/index in 1 to length(kinds))
		if(!kinds[index])
			continue
		for(var/offset in offsets)
			if(index + offset < 1 || index + offset > length(kinds) || !kinds[index + offset] || kinds[index + offset] == kinds[index])
				continue
			lenders[index] = kinds[index + offset]
			steps[index] = 1
			frontier += index
			break
	var/cursor = 1
	while(cursor <= length(frontier))
		var/index = frontier[cursor++]
		if(steps[index] >= cave_blend)
			continue
		for(var/offset in offsets)
			if(index + offset < 1 || index + offset > length(kinds) || steps[index + offset] || kinds[index + offset] != kinds[index])
				continue
			steps[index + offset] = steps[index] + 1
			lenders[index + offset] = lenders[index]
			frontier += index + offset
	for(var/index in frontier)
		if(!prob(cave_blend_share / steps[index]))
			lenders[index] = null
	return lenders

/area/rogue/under/strata/proc/fill_cave_pool(turf/spot, pool, deep)
	switch(pool)
		if("w")
			spot.carve_water(/turf/open/floor/rogue/water_bed, /turf/open/water/cleanshallow/deep)
		if("l")
			if(deep)
				spot.carve_water(/turf/open/floor/rogue/water_bed/lava, /turf/open/lava)
			else
				spot.ChangeTurf(/turf/open/lava, null, CHANGETURF_IGNORE_AIR)
		if("a")
			if(deep)
				spot.carve_water(/turf/open/floor/rogue/water_bed/acid, /turf/open/lava/acid)
			else
				spot.ChangeTurf(/turf/open/lava/acid, null, CHANGETURF_IGNORE_AIR)

/area/rogue/under/strata/proc/carve_cave_stair(list/stair, bottom, top)
	var/direction = text2num(stair[4])
	var/turf/foot = locate(text2num(stair[2]) + 1, text2num(stair[3]) + 1, bottom + text2num(stair[1]))
	var/turf/shaft = GET_TURF_ABOVE(foot)
	if(foot.z == top)
		raise_cave_mouth(shaft, direction)
	shaft = shaft.ChangeTurf(/turf/open/transparent/openspace, null, CHANGETURF_IGNORE_AIR)
	var/turf/landing = get_step(shaft, direction)
	if(foot.z == top)
		cave_landings += landing
	else
		var/area/cave = landing.loc
		cave.contents += shaft
	for(var/turf/end as anything in list(foot, landing))
		var/obj/structure/stairs/stone/flight = new(end)
		flight.setDir(direction)
		flight.resistance_flags |= INDESTRUCTIBLE

/area/rogue/under/strata/proc/raise_cave_mouth(turf/shaft, direction)
	var/turf/landing = get_step(shaft, direction)
	var/turf/approach = get_step(landing, direction)
	for(var/turf/ground as anything in RANGE_TURFS(2, shaft))
		clear_cave_ground(ground)
	for(var/turf/ground as anything in RANGE_TURFS(1, shaft))
		if(ground != shaft && ground != landing)
			ground.ChangeTurf(host_rock, null, CHANGETURF_IGNORE_AIR)
	for(var/turf/ground as anything in list(landing, approach))
		ground.ChangeTurf(/turf/open/floor/rogue/dirt/road)
	for(var/turf/ground as anything in RANGE_TURFS(4, shaft))
		if(get_dist(ground, shaft) < 2 || !cave_mouth_ground(ground) || cave_mouth_lane(ground, landing, direction))
			continue
		if(get_dist(ground, shaft) == 2)
			if(prob(cave_outcrop))
				ground.ChangeTurf(host_rock, null, CHANGETURF_IGNORE_AIR)
		else if(prob(cave_rubble_chance))
			var/rubble = pickweight(cave_rubble)
			new rubble(ground)
	seal_cave_pockets(shaft)
	wear_cave_path(get_step(approach, direction), direction)

/area/rogue/under/strata/proc/clear_cave_ground(turf/ground)
	for(var/obj/growth in ground)
		if(!isstructure(growth) && !isitem(growth))
			continue
		if(istype(growth, /obj/structure/flora/newtree))
			for(var/turf/above = GET_TURF_ABOVE(ground), above, above = GET_TURF_ABOVE(above))
				var/obj/structure/flora/newtree/trunk = locate() in above
				if(!trunk)
					break
				qdel(trunk)
		qdel(growth)

/area/rogue/under/strata/proc/cave_mouth_ground(turf/open/floor/rogue/ground)
	if(!istype(ground) || !istype(ground.loc, /area/rogue/outdoors/woods/procedural))
		return FALSE
	if(is_surface(ground, /turf/open/floor/rogue/dirt/road) || !(is_grass_floor(ground) || is_dirt_floor(ground)))
		return FALSE
	return !ground.is_flooded() && !ground.is_blocked_turf(TRUE)

/area/rogue/under/strata/proc/cave_mouth_lane(turf/ground, turf/landing, direction)
	if(direction & (EAST|WEST))
		return abs(ground.y - landing.y) <= 1 && (ground.x - landing.x) * ((direction & EAST) ? 1 : -1) >= 1
	return abs(ground.x - landing.x) <= 1 && (ground.y - landing.y) * ((direction & NORTH) ? 1 : -1) >= 1

/area/rogue/under/strata/proc/cave_walkable(turf/ground)
	return !ground.density && !isopenspace(ground) && !ground.is_blocked_turf(TRUE)

/area/rogue/under/strata/proc/seal_cave_pockets(turf/shaft)
	var/list/reached = list()
	var/list/frontier = list()
	for(var/turf/ground as anything in RANGE_TURFS(5, shaft))
		if(get_dist(ground, shaft) == 5 && cave_walkable(ground))
			reached[ground] = TRUE
			frontier += ground
	var/cursor = 1
	while(cursor <= length(frontier))
		var/turf/here = frontier[cursor++]
		for(var/direction in GLOB.cardinals)
			var/turf/next = get_step(here, direction)
			if(next && !reached[next] && get_dist(next, shaft) < 5 && cave_walkable(next))
				reached[next] = TRUE
				frontier += next
	for(var/turf/ground as anything in RANGE_TURFS(4, shaft))
		if(!reached[ground] && cave_mouth_ground(ground))
			ground.ChangeTurf(host_rock, null, CHANGETURF_IGNORE_AIR)

/area/rogue/under/strata/proc/wear_cave_path(turf/from, direction)
	if(!cave_mouth_ground(from))
		return
	var/list/came = list()
	var/list/paces = list()
	var/list/frontier = list(from)
	var/turf/goal
	came[from] = from
	paces[from] = 0
	var/cursor = 1
	while(cursor <= length(frontier) && !goal)
		var/turf/here = frontier[cursor++]
		if(paces[here] >= cave_path_reach)
			break
		var/turn = rand(0, 3)
		for(var/i in 1 to 4)
			var/turf/next = get_step(here, GLOB.cardinals[(turn + i) % 4 + 1])
			if(!next || came[next])
				continue
			if(is_surface(next, /turf/open/floor/rogue/dirt/road))
				if(get_dist(next, from) > 2)
					came[next] = here
					goal = next
					break
				continue
			if(!cave_mouth_ground(next))
				continue
			came[next] = here
			paces[next] = paces[here] + 1
			frontier += next
	if(!goal)
		var/turf/ahead = from
		for(var/pace in 1 to cave_path_stub)
			if(!cave_mouth_ground(ahead))
				break
			pave_cave_path(ahead)
			ahead = get_step(ahead, direction)
		return
	var/turf/back = came[goal]
	while(back)
		pave_cave_path(back)
		if(back == from)
			break
		back = came[back]

/area/rogue/under/strata/proc/pave_cave_path(turf/ground)
	for(var/obj/structure/flora/roguegrass/growth in ground)
		qdel(growth)
	ground.ChangeTurf(/turf/open/floor/rogue/dirt/road)

/area/rogue/under/strata/proc/dress_caves(list/roomy, list/narrow, list/wet, list/datum/cave_room/rooms)
	var/list/grown = list()
	var/list/solid = list()
	var/list/crowded = list()
	cave_spaced = list()
	stage_caves(rooms, roomy, narrow, grown, solid, crowded)
	for(var/turf/spot as anything in roomy)
		if(grown[spot])
			continue
		var/datum/cave_biome/biome = roomy[spot]
		if(prob(biome.bulk_chance) && !crowded[spot] && grow_cave_bunch(spot, biome, pickweight(biome.bulk), TRUE, roomy, narrow, grown, solid, crowded))
			continue
		if(prob(biome.scatter_chance))
			grow_cave_bunch(spot, biome, pickweight(biome.scatter), FALSE, roomy, narrow, grown, solid, crowded)
	for(var/turf/spot as anything in narrow)
		var/datum/cave_biome/biome = narrow[spot]
		if(prob(biome.fringe_chance))
			dress_cave_wall(spot, pickweight(biome.fringe))
		if(grown[spot])
			continue
		if(prob(biome.shore_chance) && cave_poolside(spot, wet))
			var/growth = pickweight(biome.shore)
			if(!cave_piece_crowds(growth, spot))
				new growth(spot)
				note_cave_piece(growth, spot)
				grown[spot] = TRUE
			continue
		if(prob(biome.scatter_chance))
			grow_cave_bunch(spot, biome, pickweight(biome.scatter), FALSE, roomy, narrow, grown, solid, crowded)
	cave_spaced = null

/area/rogue/under/strata/proc/cave_piece_crowds(kind, turf/place)
	var/gap = cave_apart[kind]
	if(!gap)
		return FALSE
	for(var/turf/other as anything in cave_spaced[kind])
		if(other.z == place.z && get_dist(other, place) < gap)
			return TRUE
	return FALSE

/area/rogue/under/strata/proc/note_cave_piece(kind, turf/place)
	if(!cave_apart[kind])
		return
	cave_spaced[kind] ||= list()
	cave_spaced[kind] += place

/area/rogue/under/strata/proc/stage_caves(list/datum/cave_room/rooms, list/roomy, list/narrow, list/grown, list/solid, list/crowded)
	var/list/scenes = list()
	for(var/datum/cave_room/room as anything in rooms)
		if(!room.center || !length(room.cells))
			continue
		var/chosen
		for(var/find in cave_finds)
			scenes[find] ||= new find
			var/datum/cave_scene/scene = scenes[find]
			if(scene.fits(room) && prob(cave_finds[find]))
				chosen = find
				break
		if(!chosen && prob(room.biome.scene_chance))
			var/list/fitting = list()
			for(var/kind in room.biome.scenes)
				scenes[kind] ||= new kind
				var/datum/cave_scene/scene = scenes[kind]
				if(scene.fits(room))
					fitting[kind] = room.biome.scenes[kind]
			if(length(fitting))
				chosen = pickweight(fitting)
		if(!chosen)
			continue
		stage_cave_scene(scenes[chosen], room, roomy, narrow, grown, solid, crowded)
		cave_scene_sites[room.center] = chosen

/area/rogue/under/strata/proc/stage_cave_scene(datum/cave_scene/scene, datum/cave_room/room, list/roomy, list/narrow, list/grown, list/solid, list/crowded)
	var/list/rings = list()
	for(var/ring in 0 to scene.reach)
		rings += list(list())
	for(var/turf/spot as anything in room.cells)
		if(abs(spot.x - room.center.x) > scene.reach || abs(spot.y - room.center.y) > scene.reach || grown[spot] || (locate(/obj/structure/stairs) in spot))
			continue
		if(round(sqrt((spot.x - room.center.x) ** 2 + (spot.y - room.center.y) ** 2), 1) <= scene.reach)
			rings[round(sqrt((spot.x - room.center.x) ** 2 + (spot.y - room.center.y) ** 2), 1) + 1] += spot
	if(scene.soil)
		for(var/ring in 1 to min(scene.soil_reach, scene.reach) + 1)
			for(var/turf/spot as anything in rings[ring])
				spot.ChangeTurf(room.biome.soil_type, null, CHANGETURF_IGNORE_AIR)
	for(var/kind in scene.heart)
		for(var/piece in 1 to scene.heart[kind])
			for(var/list/ring as anything in rings)
				if(place_cave_piece(kind, ring, roomy, narrow, grown, solid, crowded))
					break
	if(scene.rim_chance)
		for(var/turf/spot as anything in rings[scene.reach + 1])
			if(prob(scene.rim_chance))
				place_cave_piece(pickweight(scene.rim), list(spot), roomy, narrow, grown, solid, crowded)
	for(var/list/ring as anything in rings)
		for(var/turf/spot as anything in ring)
			if(grown[spot])
				continue
			for(var/kind in scene.fill)
				if(prob(scene.fill[kind]))
					place_cave_piece(kind, list(spot), roomy, narrow, grown, solid, crowded)
					break

/area/rogue/under/strata/proc/place_cave_piece(kind, list/spots, list/roomy, list/narrow, list/grown, list/solid, list/crowded)
	var/atom/sample = kind
	for(var/attempt in 1 to min(length(spots), 6))
		var/turf/place = pick(spots)
		if(grown[place])
			continue
		if((ispath(kind, /obj) && initial(sample.density)) || ispath(kind, /obj/structure/flora/rogueshroom))
			if(cave_growth_splits(place, roomy, narrow, solid))
				continue
			solid[place] = TRUE
			for(var/turf/near as anything in RANGE_TURFS(2, place))
				crowded[near] = TRUE
		new kind(place)
		note_cave_piece(kind, place)
		grown[place] = TRUE
		return TRUE
	return FALSE

/area/rogue/under/strata/proc/cave_poolside(turf/spot, list/wet)
	if(locate(/obj/structure/stairs) in spot)
		return FALSE
	for(var/direction in GLOB.cardinals)
		if(wet[get_step(spot, direction)])
			return TRUE
	return FALSE

/area/rogue/under/strata/proc/dress_cave_wall(turf/spot, kind)
	var/walls = 0
	for(var/direction in GLOB.cardinals)
		if(isclosedturf(get_step(spot, direction)))
			walls |= direction
	if(!walls)
		return
	if(ispath(kind, /obj/effect/decal/cleanable/dirt/cobweb))
		if(!(walls & (NORTH|SOUTH)) || !(walls & (EAST|WEST)))
			return
		var/obj/effect/decal/cleanable/dirt/cobweb/web = new kind(spot)
		web.setDir((walls & NORTH) ? ((walls & WEST) ? SOUTH : NORTH) : ((walls & WEST) ? EAST : WEST))
		return
	var/list/sides = list()
	for(var/direction in GLOB.cardinals)
		if(walls & direction)
			sides += direction
	var/side = pick(sides)
	var/obj/growth = new kind(spot)
	growth.pixel_x = (side == EAST) ? 32 : ((side == WEST) ? -32 : 0)
	growth.pixel_y = (side == NORTH) ? 32 : ((side == SOUTH) ? -32 : 0)

/area/rogue/under/strata/proc/grow_cave_bunch(turf/spot, datum/cave_biome/biome, growth, bulky, list/roomy, list/narrow, list/grown, list/solid, list/crowded)
	var/size = 1
	var/mean = biome.bunches[growth]
	if(mean && !prob(biome.alone[growth]))
		if(!prob(100 / mean))
			return FALSE
		size = max(1, round(-mean * log(rand(1, 1000) / 1000), 1))
	var/reach = CEILING(sqrt(size), 1)
	var/placed = 0
	for(var/attempt in 1 to size * 3)
		var/turf/place = attempt == 1 ? spot : locate(spot.x + round((rand() + rand() - 1) * reach, 1), spot.y + round((rand() + rand() - 1) * reach, 1), spot.z)
		if(!place || grown[place] || (roomy[place] != biome && (bulky || narrow[place] != biome)))
			continue
		if((locate(/obj/structure/stairs) in place) || cave_piece_crowds(growth, place))
			continue
		if(bulky)
			if(cave_growth_splits(place, roomy, narrow, solid))
				continue
			solid[place] = TRUE
			for(var/turf/near as anything in RANGE_TURFS(2, place))
				crowded[near] = TRUE
		new growth(place)
		note_cave_piece(growth, place)
		grown[place] = TRUE
		if(++placed >= size)
			break
	return TRUE

/area/rogue/under/strata/proc/cave_growth_splits(turf/spot, list/roomy, list/narrow, list/solid)
	var/static/list/ring = list(NORTH, NORTHEAST, EAST, SOUTHEAST, SOUTH, SOUTHWEST, WEST, NORTHWEST)
	var/open = 0
	for(var/i in 1 to 8)
		var/turf/near = get_step(spot, ring[i])
		if(near && (roomy[near] || narrow[near]) && !solid[near])
			open |= 1 << (i - 1)
	if(open == 255)
		return FALSE
	var/start = 0
	while(open & (1 << start))
		start++
	var/pieces = 0
	var/reached = FALSE
	for(var/offset in 1 to 8)
		var/bit = (start + offset) % 8
		if(!(open & (1 << bit)))
			pieces += reached
			reached = FALSE
		else if(!(bit % 2))
			reached = TRUE
	return pieces > 1

#undef CAVE_ROCK
#undef CAVE_SHAFT
#undef CAVE_PATCHED
