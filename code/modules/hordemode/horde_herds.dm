#define HERD_WALKING "walking"
#define HERD_GRAZING "grazing"
#define HERD_LEAVING "leaving"

/datum/controller/subsystem/horde
	var/list/datum/horde_herd/herds = list()
	var/herd_chance = 25
	var/herd_chance_falloff = 0.5
	var/herds_max = 3
	var/herd_size_min = 5
	var/herd_size_max = 10
	var/herd_leg_min = 8
	var/herd_leg_max = 14
	var/herd_stops = 9
	var/herd_spread = 4
	var/list/clearing_edge
	var/herd_graze_min = 15 SECONDS
	var/herd_graze_max = 35 SECONDS
	var/herd_leg_time = 40 SECONDS
	var/herd_exit_retry = 25 SECONDS
	var/herd_leg_retry = 10 SECONDS
	var/herd_exit_leg = 16
	var/herd_exit_time = 110 SECONDS

/datum/horde_herd
	var/name = "herd"
	var/weight = 10
	var/leader_type
	var/list/member_types = list()
	var/list/mob/living/simple_animal/members = list()
	var/entry_side
	var/exit_side
	var/turf/exit
	var/turf/pasture
	var/stage = HERD_WALKING
	var/stage_ends = 0
	var/list/advanced_at = list()
	var/list/sent_at = list()
	var/list/progress = list()
	var/list/turf/route
	var/route_step = 1
	var/route_order = 0
	var/left_at = 0

/datum/horde_herd/goats
	name = "goats"
	leader_type = /mob/living/simple_animal/hostile/retaliate/rogue/goatmale
	member_types = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/goat = 1,
	)

/datum/horde_herd/cattle
	name = "cattle"
	leader_type = /mob/living/simple_animal/hostile/retaliate/rogue/bull
	member_types = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/cow = 1,
	)

/datum/horde_herd/chickens
	name = "chickens"
	member_types = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/chicken = 1,
	)

/datum/controller/subsystem/horde/proc/roll_herds()
	var/chance = herd_chance
	while(length(herds) < herds_max && prob(chance))
		if(!spawn_herd())
			return
		chance *= herd_chance_falloff

/datum/controller/subsystem/horde/proc/spawn_herd(herd_type, side)
	RETURN_TYPE(/datum/horde_herd)
	var/list/sides = edge_sides()
	if(!length(sides))
		return null
	side ||= pick(sides)
	var/list/turf/spots
	for(var/attempt in 1 to 30)
		var/turf/origin = pick(sides[side])
		if(origin.is_blocked_turf(TRUE) || origin.is_flooded() || player_near(origin, spawn_distance))
			continue
		var/list/reachable = walkable_from(origin, herd_spread)
		if(length(reachable) >= herd_size_max)
			spots = reachable
			break
	if(!length(spots))
		return null
	if(!herd_type)
		var/list/choices = list()
		for(var/datum/horde_herd/option as anything in subtypesof(/datum/horde_herd))
			choices[option] = initial(option.weight)
		herd_type = pickweight(choices)
	var/datum/horde_herd/herd = new herd_type
	herd.entry_side = side
	for(var/i in 1 to rand(herd_size_min, herd_size_max))
		var/kind = (i == 1 && herd.leader_type) || pickweight(herd.member_types)
		herd.join(new kind(pick_n_take(spots)))
	herd.head_in()
	herds += herd
	log_game("Horde herd of [length(herd.members)] [herd.name] entered from the [dir2text(text2num(side))]")
	return herd

/datum/controller/subsystem/horde/proc/is_forest(turf/spot)
	return istype(spot.loc, /area/rogue/outdoors/woods/procedural)

/datum/controller/subsystem/horde/proc/find_clearing_edge()
	if(clearing_edge)
		return clearing_edge
	clearing_edge = list()
	for(var/area/rogue/outdoors/woods/horde_clearing/clearing in GLOB.areas)
		for(var/turf/open/ground in clearing)
			for(var/direction in GLOB.cardinals)
				var/turf/open/floor/beside = get_step(ground, direction)
				if(istype(beside) && is_forest(beside))
					clearing_edge[beside] = TRUE
	return clearing_edge

/datum/controller/subsystem/horde/proc/walking_route(turf/start, list/goals)
	var/list/came_from = list()
	came_from[start] = start
	var/list/turf/frontier = list(start)
	var/cursor = 1
	while(cursor <= length(frontier))
		CHECK_TICK
		var/turf/here = frontier[cursor++]
		if(goals[here])
			var/list/turf/backwards = list()
			while(here != start)
				backwards += here
				here = came_from[here]
			return reverseList(backwards)
		for(var/direction in GLOB.cardinals)
			var/turf/open/floor/next = get_step(here, direction)
			if(!istype(next) || came_from[next] || next.is_flooded() || next.is_blocked_turf(TRUE))
				continue
			if(!is_forest(next) && (is_forest(here) || off_limits(next)))
				continue
			came_from[next] = here
			frontier += next
	return null

/datum/controller/subsystem/horde/proc/dismiss_herds()
	for(var/datum/horde_herd/herd as anything in herds)
		herd.leave()

/datum/controller/subsystem/horde/proc/direct_herds()
	for(var/datum/horde_herd/herd as anything in herds)
		herd.direct()
		if(!length(herd.members))
			herds -= herd
			qdel(herd)

/datum/horde_herd/Destroy()
	for(var/mob/living/simple_animal/animal in members)
		release(animal)
	return ..()

/datum/horde_herd/proc/join(mob/living/simple_animal/animal)
	members += animal
	animal.next_scan_time = INFINITY
	if(animal.ai_root)
		animal.ai_root.can_idle = FALSE
		animal.ai_reset_status()

/datum/horde_herd/proc/forget(mob/living/simple_animal/animal)
	members -= animal
	advanced_at -= animal
	sent_at -= animal
	progress -= animal

/datum/horde_herd/proc/prune()
	for(var/mob/living/simple_animal/animal as anything in members)
		if(QDELETED(animal) || animal.stat == DEAD || claimed(animal))
			release(animal)

/datum/horde_herd/proc/send(mob/living/simple_animal/animal, turf/destination)
	if(!animal.ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET))
		SShorde.send_to(animal, destination)

/datum/horde_herd/proc/release(mob/living/simple_animal/animal)
	forget(animal)
	if(QDELETED(animal))
		return
	animal.next_scan_time = 0
	animal.move_base_delay = initial(animal.move_base_delay)
	animal.update_move_intent_slowdown()
	if(!animal.ai_root)
		return
	animal.ai_root.can_idle = TRUE
	animal.ai_root.scavenge_barred = FALSE
	animal.ai_bb_clear(AIBLK_WANDER_POINT)
	animal.ai_drop_tail(BT_TAIL_WANDER)
	animal.ai_cancel_actions()
	animal.ai_recalculate_idle()

/datum/horde_herd/proc/claimed(mob/living/simple_animal/animal)
	return animal.owner || animal.pulledby || animal.buckled || animal.has_buckled_mobs() || !isturf(animal.loc) || istype(get_area(animal), /area/rogue/indoors)

/datum/horde_herd/proc/direct()
	prune()
	if(!length(members))
		return
	switch(stage)
		if(HERD_WALKING)
			if(!pasture)
				walk_on()
			else if(world.time >= stage_ends || gathered())
				graze()
		if(HERD_GRAZING)
			if(world.time >= stage_ends)
				walk_on()
			else
				crop_grass()
		if(HERD_LEAVING)
			head_out()

/datum/horde_herd/proc/gathered()
	var/arrived = 0
	for(var/mob/living/simple_animal/animal in members)
		if(animal.z == pasture.z && get_dist(animal, pasture) <= SShorde.herd_spread + 1)
			arrived++
	return arrived >= length(members) * 0.75

/datum/horde_herd/proc/walk_on()
	var/turf/next = next_pasture(get_turf(members[1]))
	if(!next)
		graze()
		return
	pasture = next
	stage = HERD_WALKING
	stage_ends = world.time + SShorde.herd_leg_time
	var/list/turf/spots = pasture_spots()
	for(var/mob/living/simple_animal/animal in members)
		send(animal, length(spots) ? pick_n_take(spots) : pasture)

/datum/horde_herd/proc/graze()
	stage = HERD_GRAZING
	stage_ends = world.time + rand(SShorde.herd_graze_min, SShorde.herd_graze_max)
	pasture ||= get_turf(members[1])

/datum/horde_herd/proc/crop_grass()
	var/list/turf/spots
	for(var/mob/living/simple_animal/animal in members)
		if(animal.ai_bb_get(AIBLK_WANDER_POINT) || animal.doing)
			continue
		var/turf/here = get_turf(animal)
		if(prob(8) && is_grass_floor(here))
			playsound(animal, 'sound/misc/eat.ogg', rand(20, 35), TRUE)
			continue
		if(SShorde.is_forest(here) && !prob(20))
			continue
		spots ||= pasture_spots()
		if(length(spots))
			send(animal, pick_n_take(spots))

/datum/horde_herd/proc/pasture_spots()
	var/list/reachable = SShorde.walkable_from(pasture, SShorde.herd_spread)
	var/list/turf/bare = list()
	. = list()
	for(var/turf/spot as anything in reachable)
		if(!SShorde.is_forest(spot))
			continue
		if(is_grass_floor(spot))
			. += spot
		else
			bare += spot
	if(length(.) < length(members))
		. += bare

/datum/horde_herd/proc/next_pasture(turf/here)
	while(route_step < length(route))
		route_step = min(route_step + max(rand(SShorde.herd_leg_min, SShorde.herd_leg_max), round(length(route) / SShorde.herd_stops)), length(route))
		var/turf/ahead = route[route_step]
		if(roomy(ahead))
			return ahead
	var/list/reachable = SShorde.walkable_from(length(route) ? route[length(route)] : here, SShorde.herd_leg_max)
	var/list/turf/spots = list()
	for(var/turf/spot as anything in reachable)
		if(get_dist(here, spot) >= SShorde.herd_leg_min)
			spots += spot
	for(var/attempt in 1 to 10)
		if(!length(spots))
			break
		var/turf/spot = pick_n_take(spots)
		if(roomy(spot))
			return spot
	return null

/datum/horde_herd/proc/roomy(turf/spot)
	return SShorde.is_forest(spot) && length(SShorde.walkable_from(spot, SShorde.herd_spread)) >= length(members)

/datum/horde_herd/proc/head_in()
	set waitfor = FALSE
	var/order = ++route_order
	var/list/turf/found = SShorde.walking_route(get_turf(members[1]), SShorde.find_clearing_edge())
	if(order != route_order)
		return
	route = found
	route_step = 1

/datum/horde_herd/proc/leave()
	if(stage == HERD_LEAVING)
		return
	stage = HERD_LEAVING
	left_at = world.time
	pasture = null
	prune()
	for(var/mob/living/simple_animal/animal in members)
		animal.move_base_delay = MOVEMENT_DELAY_SPD_23
		animal.update_move_intent_slowdown()
		animal.ai_root?.scavenge_barred = TRUE
	pick_exit()

/datum/horde_herd/proc/pick_exit()
	set waitfor = FALSE
	if(!length(members))
		return
	var/order = ++route_order
	var/list/sides = SShorde.edge_sides()
	var/list/goals = list()
	for(var/side in sides)
		if(side == entry_side)
			continue
		for(var/turf/ground as anything in sides[side])
			goals[ground] = side
	for(var/turf/ground as anything in sides[entry_side])
		goals -= ground
	exit = null
	route = null
	progress.Cut()
	sent_at.Cut()
	for(var/mob/living/simple_animal/animal in members)
		advanced_at[animal] = world.time
	var/list/turf/found = SShorde.walking_route(get_turf(members[1]), goals)
	if(order != route_order || !length(found))
		return
	route = found
	exit = route[length(route)]
	exit_side = goals[exit]

/datum/horde_herd/proc/head_out()
	var/late = world.time - left_at > SShorde.herd_exit_time
	var/stuck = 0
	for(var/mob/living/simple_animal/animal in members)
		var/turf/here = get_turf(animal)
		if((exit && here.z == exit.z && get_dist(here, exit) <= 3) || (late && !SShorde.watched(animal)))
			forget(animal)
			qdel(animal)
			continue
		var/stalled = world.time - advanced_at[animal]
		if(stalled > SShorde.herd_exit_retry)
			stuck++
		if(!exit)
			continue
		var/at = progress[animal]
		var/arrived = !at || get_dist(here, route[at]) <= 4
		if(arrived)
			at = min(at + SShorde.herd_exit_leg, length(route))
			progress[animal] = at
			advanced_at[animal] = world.time
		else if(stalled <= SShorde.herd_leg_retry || world.time - sent_at[animal] <= SShorde.herd_leg_retry)
			continue
		sent_at[animal] = world.time
		send(animal, pick(SShorde.walkable_from(route[at], 1)))
	if(length(members) && stuck >= length(members) * 0.5)
		pick_exit()

#undef HERD_WALKING
#undef HERD_GRAZING
#undef HERD_LEAVING
