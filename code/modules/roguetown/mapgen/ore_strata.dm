#define STRATA_SEAM 1
#define STRATA_VEIN 2
#define STRATA_CLUSTER 3

GLOBAL_LIST_EMPTY(strata_origins)

/obj/effect/landmark/strata_origin
	name = "strata origin"
	icon_state = "x4"

/obj/effect/landmark/strata_origin/Initialize(mapload)
	. = ..()
	GLOB.strata_origins += get_turf(src)
	return INITIALIZE_HINT_QDEL

/datum/strata_rng
	var/s1
	var/s2
	var/s3

/datum/strata_rng/New(seed)
	s1 = (seed % 30268) + 1
	s2 = (round(seed / 30268) % 30306) + 1
	s3 = (round(seed / 917) % 30322) + 1

/datum/strata_rng/proc/next()
	s1 = (171 * s1) % 30269
	s2 = (172 * s2) % 30307
	s3 = (170 * s3) % 30323
	var/value = s1 / 30269 + s2 / 30307 + s3 / 30323
	return value - round(value)

/datum/strata_rng/proc/between(low, high)
	return min(high, low + round(next() * (high - low + 1)))

/datum/strata_rng/proc/chance(percent)
	return next() * 100 < percent

/datum/ore_deposit
	var/turf_type
	var/shape = STRATA_CLUSTER
	var/depth = 0.5
	var/spread = 0.3
	var/frequency = 1
	var/size_min = 1
	var/size_max = 2
	var/quota = 0

/datum/ore_deposit/coal
	turf_type = /turf/closed/mineral/rogue/coal
	shape = STRATA_SEAM
	depth = 0.15
	spread = 0.35
	frequency = 5
	size_min = 16
	size_max = 36
	quota = 2

/datum/ore_deposit/salt
	turf_type = /turf/closed/mineral/rogue/salt
	shape = STRATA_SEAM
	depth = 0.35
	frequency = 2
	size_min = 8
	size_max = 18

/datum/ore_deposit/copper
	turf_type = /turf/closed/mineral/rogue/copper
	shape = STRATA_VEIN
	depth = 0.25
	spread = 0.35
	frequency = 4
	size_min = 12
	size_max = 24
	quota = 2

/datum/ore_deposit/tin
	turf_type = /turf/closed/mineral/rogue/tin
	shape = STRATA_VEIN
	depth = 0.4
	spread = 0.35
	frequency = 3
	size_min = 10
	size_max = 20
	quota = 2

/datum/ore_deposit/iron
	turf_type = /turf/closed/mineral/rogue/iron
	depth = 0.5
	spread = 0.35
	frequency = 4
	size_min = 1
	size_max = 3
	quota = 2

/datum/ore_deposit/silver
	turf_type = /turf/closed/mineral/rogue/silver
	shape = STRATA_VEIN
	depth = 0.8
	spread = 0.25
	frequency = 1.5
	size_min = 8
	size_max = 16

/datum/ore_deposit/cinnabar
	turf_type = /turf/closed/mineral/rogue/cinnabar
	depth = 0.7
	spread = 0.25
	frequency = 1.2
	size_min = 1
	size_max = 2

/datum/ore_deposit/gold
	turf_type = /turf/closed/mineral/rogue/gold
	shape = STRATA_VEIN
	depth = 1
	spread = 0.2
	frequency = 1
	size_min = 6
	size_max = 14

/datum/ore_deposit/gem
	turf_type = /turf/closed/mineral/rogue/gem
	depth = 1
	spread = 0.2
	frequency = 1
	size_min = 1
	size_max = 1

/datum/ore_deposit/elementalmote
	turf_type = /turf/closed/mineral/rogue/elementalmote
	depth = 0.9
	spread = 0.2
	frequency = 0.6
	size_min = 1
	size_max = 1

/area/rogue/under/strata
	name = "deep rock"
	icon_state = "cave"
	var/seed = 0
	var/host_rock = /turf/closed/mineral/rogue
	var/starter_radius = 18
	var/list/deposits = list(
		/datum/ore_deposit/coal,
		/datum/ore_deposit/salt,
		/datum/ore_deposit/copper,
		/datum/ore_deposit/tin,
		/datum/ore_deposit/iron,
		/datum/ore_deposit/silver,
		/datum/ore_deposit/cinnabar,
		/datum/ore_deposit/gold,
		/datum/ore_deposit/gem,
		/datum/ore_deposit/elementalmote,
	)
	var/aquifer_frequency = 3
	var/aquifer_span_min = 6
	var/aquifer_span_max = 14
	var/aquifer_heavy_chance = 20
	var/aquifer_clearance = 14
	var/datum/strata_rng/rng
	var/turf/origin
	var/min_x
	var/min_y
	var/min_z
	var/max_x
	var/max_y
	var/max_z
	var/placed = 0

/area/rogue/under/strata/proc/generate_ores()
	if(!seed)
		seed = rand(1, 999999)
	rng = new(seed)
	min_x = world.maxx
	min_y = world.maxy
	min_z = world.maxz
	max_x = 1
	max_y = 1
	max_z = 1
	var/rock_count = 0
	for(var/turf/closed/mineral/rock in src)
		if(rock.type != host_rock)
			continue
		rock_count++
		min_x = min(min_x, rock.x)
		min_y = min(min_y, rock.y)
		min_z = min(min_z, rock.z)
		max_x = max(max_x, rock.x)
		max_y = max(max_y, rock.y)
		max_z = max(max_z, rock.z)
	if(!rock_count)
		return
	for(var/turf/candidate as anything in GLOB.strata_origins)
		if(candidate.z >= min_z && candidate.z <= max_z)
			origin = candidate
			break
	for(var/deposit_type in deposits)
		var/datum/ore_deposit/deposit = new deposit_type
		var/count = round(deposit.frequency * rock_count / 10000 + rng.next())
		for(var/i in 1 to count)
			carve(deposit, rng.between(min_x, max_x), rng.between(min_y, max_y), pick_depth(deposit))
		if(!origin)
			continue
		for(var/i in 1 to deposit.quota)
			var/angle = rng.next() * 360
			var/distance = rng.between(4, starter_radius)
			carve(deposit, round(origin.x + cos(angle) * distance), round(origin.y + sin(angle) * distance), origin.z)
	var/ores = placed
	generate_aquifers(rock_count)
	log_world("Ore strata [name] seed [seed]: [ores] ore turfs and [placed - ores] aquifer turfs in [rock_count] rock")
	rng = null

/area/rogue/under/strata/proc/generate_aquifers(rock_count)
	var/count = round(aquifer_frequency * rock_count / 10000 + rng.next())
	for(var/i in 1 to count)
		var/turf_type = rng.chance(aquifer_heavy_chance) ? /turf/closed/mineral/rogue/aquifer/heavy : /turf/closed/mineral/rogue/aquifer
		var/x = rng.between(min_x, max_x)
		var/y = rng.between(min_y, max_y)
		var/z = rng.between(min_z, max_z)
		var/span = rng.between(aquifer_span_min, aquifer_span_max)
		var/angle = rng.next() * 360
		carve_seam(turf_type, x, y, z, span, span * (0.4 + rng.next() * 0.4), angle)
		if(z > min_z && rng.chance(40))
			carve_seam(turf_type, x, y, z - 1, span * 0.7, span * 0.35, angle)

/area/rogue/under/strata/proc/holds_aquifer(turf/closed/mineral/rock)
	if(origin && rock.z == origin.z && get_dist(rock, origin) <= aquifer_clearance)
		return FALSE
	for(var/direction in GLOB.cardinals)
		var/turf/beside = get_step(rock, direction)
		if(beside && !beside.density)
			return FALSE
	var/turf/below = GET_TURF_BELOW(rock)
	return !below || below.density

/area/rogue/under/strata/proc/pick_depth(datum/ore_deposit/deposit)
	var/levels = max_z - min_z + 1
	if(levels == 1)
		return min_z
	var/list/weights = list()
	var/total = 0
	for(var/z in min_z to max_z)
		var/depth = (max_z - z) / (levels - 1)
		var/weight = NUM_E ** (-((depth - deposit.depth) ** 2) / (2 * deposit.spread ** 2))
		weights += weight
		total += weight
	var/roll = rng.next() * total
	for(var/i in 1 to levels)
		roll -= weights[i]
		if(roll <= 0)
			return min_z + i - 1
	return max_z

/area/rogue/under/strata/proc/carve(datum/ore_deposit/deposit, x, y, z)
	switch(deposit.shape)
		if(STRATA_SEAM)
			var/size = rng.between(deposit.size_min, deposit.size_max)
			var/span = sqrt(size * 1.2)
			var/angle = rng.next() * 360
			carve_seam(deposit.turf_type, x, y, z, span, max(1, span / 3.2), angle)
			if(rng.chance(45))
				carve_seam(deposit.turf_type, x + rng.between(-1, 1), y + rng.between(-1, 1), neighbour_z(deposit, z), span * 0.6, max(1, span / 5), angle)
		if(STRATA_VEIN)
			carve_vein(deposit, x, y, z, rng.between(deposit.size_min, deposit.size_max))
		if(STRATA_CLUSTER)
			var/radius = rng.between(deposit.size_min, deposit.size_max)
			carve_cluster(deposit.turf_type, x, y, z, radius)
			if(radius >= 2 && rng.chance(50))
				carve_cluster(deposit.turf_type, x, y, neighbour_z(deposit, z), radius - 1)

/area/rogue/under/strata/proc/neighbour_z(datum/ore_deposit/deposit, z)
	if(z == min_z)
		return min(max_z, z + 1)
	if(z == max_z)
		return max(min_z, z - 1)
	var/levels = max_z - min_z + 1
	var/depth = (max_z - z) / (levels - 1)
	if(rng.chance(70))
		return deposit.depth > depth ? z - 1 : z + 1
	return deposit.depth > depth ? z + 1 : z - 1

/area/rogue/under/strata/proc/carve_seam(turf_type, x, y, z, span, width, angle)
	var/reach = round(span) + 1
	var/along_x = cos(angle)
	var/along_y = sin(angle)
	for(var/dx in -reach to reach)
		for(var/dy in -reach to reach)
			var/along = dx * along_x + dy * along_y
			var/across = dy * along_x - dx * along_y
			if((along / span) ** 2 + (across / width) ** 2 <= 1 + (rng.next() - 0.5) * 0.5)
				place(turf_type, x + dx, y + dy, z)

/area/rogue/under/strata/proc/carve_vein(datum/ore_deposit/deposit, x, y, z, span)
	var/bias = rng.next() * 360
	var/heading = bias
	var/walk_x = x
	var/walk_y = y
	for(var/stride in 1 to span)
		var/cell_x = round(walk_x + 0.5)
		var/cell_y = round(walk_y + 0.5)
		if(cell_x < min_x || cell_x > max_x || cell_y < min_y || cell_y > max_y)
			return
		place(deposit.turf_type, cell_x, cell_y, z)
		if(rng.chance(30))
			place(deposit.turf_type, round(walk_x + cos(heading + 90) + 0.5), round(walk_y + sin(heading + 90) + 0.5), z)
		if(rng.chance(6))
			var/next_z = neighbour_z(deposit, z)
			if(next_z != z)
				place(deposit.turf_type, cell_x, cell_y, next_z)
				z = next_z
		heading = clamp(heading + (rng.next() - 0.5) * 50, bias - 60, bias + 60)
		walk_x += cos(heading)
		walk_y += sin(heading)

/area/rogue/under/strata/proc/carve_cluster(turf_type, x, y, z, radius)
	for(var/dx in -radius - 1 to radius + 1)
		for(var/dy in -radius - 1 to radius + 1)
			if(sqrt(dx * dx + dy * dy) + (rng.next() - 0.5) * 0.9 <= radius)
				place(turf_type, x + dx, y + dy, z)

/area/rogue/under/strata/proc/place(turf_type, x, y, z)
	var/turf/rock = locate(x, y, z)
	if(!rock || rock.type != host_rock || rock.loc != src)
		return
	if(ispath(turf_type, /turf/closed/mineral/rogue/aquifer) && !holds_aquifer(rock))
		return
	rock.ChangeTurf(turf_type, null, CHANGETURF_DEFER_CHANGE)
	placed++

#undef STRATA_SEAM
#undef STRATA_VEIN
#undef STRATA_CLUSTER
