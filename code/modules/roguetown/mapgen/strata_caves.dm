#define CAVE_ROCK 46
#define CAVE_SHAFT 42
#define CAVE_PATCHED 13

/datum/cave_biome
	var/area_type = /area/rogue/under/cave
	var/floor_type = /turf/open/floor/rogue/stone/naturalstone
	var/patch_type
	var/patch_cover = 50
	var/pool = "."
	var/pool_cover = 0
	var/scatter_chance = 10
	var/list/scatter = list()
	var/bulk_chance = 4
	var/list/bulk = list()

/area/rogue/under/strata
	var/cave_seed = 0
	var/list/cave_biomes = list()
	var/list/cave_mix = list()
	var/cave_links = 5
	var/cave_mouths = 0
	var/cave_mouth_margin = 16
	var/cave_keep_top = 26
	var/cave_keep_deep = 22
	var/cave_budget_top = 16
	var/cave_budget_step = 12
	var/cave_shape = "min_bsp=28;room_fill=56;corridor=1;loops=35;noise=37;coherence=6;steps=5"
	var/list/turf/cave_landings = list()
	var/cave_floors = 0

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
	if(levels < 1 || length(cave_mix) != levels)
		stack_trace("[type] has [levels] rock levels but [length(cave_mix)] cave mixes")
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
	var/list/settings = list("w=[world.maxx]", "h=[world.maxy]", "levels=[levels]", "seed=[cave_seed]", "links=[cave_links]", "mouths=[cave_mouths]", "keep_top=[cave_keep_top]", "keep_deep=[cave_keep_deep]", "pools=[pools.Join()]", "cover=[cover.Join(",")]", "patches=[patches.Join(",")]", cave_shape)
	for(var/level in 1 to levels)
		var/list/mix = cave_mix[level]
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
	var/list/areas = list()
	var/list/roomy = list()
	var/list/narrow = list()
	var/list/wet = list()
	for(var/level in 1 to levels)
		areas += list(new /list(length(biomes)))
		paint_caves(rows, (level - 1) * world.maxy, bottom + level - 1, biomes, areas[level], roomy, narrow, wet)
		for(var/area/cave as anything in areas[level])
			cave?.ambush_budget = cave_budget_top + cave_budget_step * (levels - level)
	for(var/turf/spot as anything in wet)
		fill_cave_pool(spot, wet[spot])
	for(var/stair in splittext(rows[levels * world.maxy + 1], ";"))
		if(stair)
			carve_cave_stair(splittext(stair, ","), bottom, top)
	dress_caves(roomy, narrow)
	cave_floors = length(roomy) + length(narrow)
	log_world("Caves [name] seed [cave_seed]: [cave_floors] floor turfs, [length(wet)] pool turfs and [length(cave_landings)] mouths on [levels] levels in [(REALTIMEOFDAY - started) / 10]s")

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
			var/surface = SURFACE_OF(ground)
			if((surface != /turf/open/floor/rogue/grass && surface != /turf/open/floor/rogue/dirt) || ground.is_flooded() || (locate(/obj/structure/flora/newtree) in ground))
				continue
			cells[(ground.y - 1) * width + ground.x] = "0"
	return cells.Join()

/area/rogue/under/strata/proc/paint_caves(list/rows, offset, z, list/datum/cave_biome/biomes, list/areas, list/roomy, list/narrow, list/wet)
	var/list/regions = list()
	for(var/kind in 1 to length(biomes))
		regions += list(list())
	for(var/cell_y in 1 to world.maxy)
		var/row = rows[offset + cell_y]
		for(var/cell_x in 1 to length(row))
			var/code = text2ascii(row, cell_x)
			if(code == CAVE_ROCK || code == CAVE_SHAFT)
				continue
			var/narrows = code >= 97
			var/pooled = code < 65
			var/kind = code - (narrows ? 96 : (pooled ? 47 : 64))
			var/patched = kind > CAVE_PATCHED
			if(patched)
				kind -= CAVE_PATCHED
			var/datum/cave_biome/biome = biomes[kind]
			var/turf/spot = locate(cell_x, cell_y, z)
			spot = spot.ChangeTurf(patched ? biome.patch_type : biome.floor_type, null, CHANGETURF_DEFER_CHANGE | CHANGETURF_IGNORE_AIR)
			regions[kind] += spot
			if(pooled)
				wet[spot] = biome.pool
			else if(narrows)
				narrow[spot] = biome
			else
				roomy[spot] = biome
	for(var/kind in 1 to length(biomes))
		if(!length(regions[kind]))
			continue
		var/datum/cave_biome/biome = biomes[kind]
		var/area/cave = new biome.area_type
		cave.contents += regions[kind]
		areas[kind] = cave

/area/rogue/under/strata/proc/fill_cave_pool(turf/spot, pool)
	switch(pool)
		if("w")
			spot.carve_water(/turf/open/floor/rogue/water_bed, /turf/open/water/cleanshallow/deep)
		if("l")
			spot.ChangeTurf(/turf/open/lava, null, CHANGETURF_IGNORE_AIR)
		if("a")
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
		for(var/obj/growth in ground)
			if(isstructure(growth) || isitem(growth))
				qdel(growth)
	for(var/turf/ground as anything in RANGE_TURFS(1, shaft))
		if(ground != shaft && ground != landing)
			ground.ChangeTurf(host_rock, null, CHANGETURF_IGNORE_AIR)
	for(var/turf/ground as anything in list(landing, approach))
		ground.ChangeTurf(/turf/open/floor/rogue/dirt/road)

/area/rogue/under/strata/proc/dress_caves(list/roomy, list/narrow)
	var/list/crowded = list()
	for(var/turf/spot as anything in roomy)
		var/datum/cave_biome/biome = roomy[spot]
		if(!prob(biome.bulk_chance) || crowded[spot])
			scatter_cave(spot, biome)
			continue
		var/growth = pickweight(biome.bulk)
		new growth(spot)
		for(var/turf/near as anything in RANGE_TURFS(2, spot))
			crowded[near] = TRUE
	for(var/turf/spot as anything in narrow)
		if(!(locate(/obj/structure/stairs) in spot))
			scatter_cave(spot, narrow[spot])

/area/rogue/under/strata/proc/scatter_cave(turf/spot, datum/cave_biome/biome)
	if(!prob(biome.scatter_chance))
		return
	var/growth = pickweight(biome.scatter)
	new growth(spot)

#undef CAVE_ROCK
#undef CAVE_SHAFT
#undef CAVE_PATCHED
