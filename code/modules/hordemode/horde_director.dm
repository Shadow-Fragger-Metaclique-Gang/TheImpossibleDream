#define HORDE_TRAIT "horde"
#define HORDE_FACTION "horde"

SUBSYSTEM_DEF(horde)
	name = "Horde"
	wait = 2 SECONDS
	runlevels = RUNLEVEL_GAME
	var/enabled = FALSE
	var/list/turf/objectives = list()
	var/list/turf/spawn_turfs
	var/list/datum/horde_march/marches = list()
	var/first_wave_delay = 5 MINUTES
	var/wave_unit = 1 MINUTES
	var/wave_die = 6
	var/tier_die = 6
	var/march_leg = 24
	var/stuck_grace = 15 SECONDS
	var/spawn_ring = 2
	var/search_radius = 16
	var/search_spread = 4
	var/list/floors_by_objective = list()
	var/list/mob/living/occupants_by_objective = list()
	var/group_dice = "3d4"
	var/tier = 1
	var/waves_spawned = 0
	var/waves_until_upgrade = 0
	var/next_wave_at = 0
	var/list/tiers = list(
		list(
			/mob/living/simple_animal/hostile/retaliate/rogue/wolf,
			/mob/living/simple_animal/hostile/retaliate/rogue/spider,
		),
		list(
			/mob/living/carbon/human/species/goblin/npc,
			/mob/living/carbon/human/species/skeleton/npc,
		),
		list(
			/mob/living/carbon/human/species/orc/npc,
			/mob/living/carbon/human/species/human/northern/highwayman,
		),
		list(
			/mob/living/simple_animal/hostile/retaliate/rogue/troll,
			/mob/living/simple_animal/hostile/retaliate/rogue/minotaur,
		),
	)

/datum/horde_march
	var/mob/living/marcher
	var/turf/objective
	var/turf/waypoint
	var/turf/last_turf
	var/still_since = 0
	var/mob/living/quarry

/datum/horde_march/New(mob/living/new_marcher, turf/new_objective)
	marcher = new_marcher
	objective = new_objective
	still_since = world.time

/datum/controller/subsystem/horde/Initialize(timeofday)
	if(!enabled)
		can_fire = FALSE
		return ..()
	SSmigrants.can_fire = FALSE
	waves_until_upgrade = rand(1, tier_die)
	return ..()

/datum/controller/subsystem/horde/stat_entry(msg)
	if(enabled)
		msg += "Tier [tier] | Wave [waves_spawned] | Next in [max(0, round((next_wave_at - world.time) / 10))]s | Marching [length(marches)]"
	return ..()

/datum/controller/subsystem/horde/fire(resumed)
	if(!SSticker.round_start_time)
		return
	if(!next_wave_at)
		next_wave_at = SSticker.round_start_time + first_wave_delay + rand(1, wave_die) * wave_unit
	if(world.time >= next_wave_at)
		floors_by_objective.Cut()
		spawn_wave()
		next_wave_at = world.time + rand(1, wave_die) * wave_unit
	direct_marches()

/datum/controller/subsystem/horde/proc/spawn_wave()
	if(!length(objectives))
		CRASH("Horde wave due but the map has no /obj/effect/landmark/horde_objective")
	var/turf/objective = pick(objectives)
	if(isnull(spawn_turfs))
		find_spawn_turfs(objective.z)
	var/groups = 1
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat != DEAD)
			groups++
	var/list/roster = tiers[tier]
	for(var/group in 1 to groups)
		spawn_group(pick(roster), roll(group_dice), objective)
	waves_spawned++
	to_chat(world, span_userdanger("The horde stirs in the wood! (wave [waves_spawned], [groups] packs)"))
	if(--waves_until_upgrade <= 0 && tier < length(tiers))
		tier++
		waves_until_upgrade = rand(1, tier_die)
		to_chat(world, span_userdanger("Something worse answers the horde's call."))

/datum/controller/subsystem/horde/proc/find_spawn_turfs(z)
	spawn_turfs = list()
	var/min_x = world.maxx
	var/min_y = world.maxy
	var/max_x = 1
	var/max_y = 1
	var/list/forest_floor = list()
	for(var/area/rogue/outdoors/woods/procedural/forest in world)
		for(var/turf/open/floor/ground in forest)
			if(ground.z != z)
				continue
			forest_floor += ground
			min_x = min(min_x, ground.x)
			min_y = min(min_y, ground.y)
			max_x = max(max_x, ground.x)
			max_y = max(max_y, ground.y)
	for(var/turf/open/floor/ground as anything in forest_floor)
		if(ground.x - min_x < spawn_ring || ground.y - min_y < spawn_ring || max_x - ground.x < spawn_ring || max_y - ground.y < spawn_ring)
			spawn_turfs += ground

/datum/controller/subsystem/horde/proc/spawn_group(recruit_type, count, turf/objective)
	var/turf/origin
	for(var/attempt in 1 to 20)
		var/turf/candidate = pick(spawn_turfs)
		if(!candidate.is_blocked_turf(TRUE))
			origin = candidate
			break
	if(!origin)
		return
	var/list/spots = list()
	for(var/turf/open/floor/spot in range(2, origin))
		if(!spot.is_blocked_turf(TRUE))
			spots += spot
	for(var/i in 1 to count)
		var/mob/living/recruit = new recruit_type(length(spots) ? pick(spots) : origin)
		marches += new /datum/horde_march(recruit, objective)
		enlist(recruit)

/datum/controller/subsystem/horde/proc/enlist(mob/living/recruit)
	if(!(HORDE_FACTION in recruit.faction))
		recruit.faction += HORDE_FACTION
	if(!HAS_TRAIT_FROM(recruit, TRAIT_BASHDOORS, HORDE_TRAIT))
		ADD_TRAIT(recruit, TRAIT_BASHDOORS, HORDE_TRAIT)
	var/datum/behavior_tree/node/parallel/root/brain = recruit.ai_root
	if(brain?.can_idle)
		brain.can_idle = FALSE
		recruit.ai_reset_status()

/datum/controller/subsystem/horde/proc/direct_marches()
	occupants_by_objective.Cut()
	for(var/datum/horde_march/march as anything in marches)
		var/mob/living/marcher = march.marcher
		if(QDELETED(marcher) || marcher.stat == DEAD)
			marches -= march
			continue
		enlist(marcher)
		var/datum/behavior_tree/node/parallel/root/brain = marcher.ai_root
		if(!brain)
			continue
		if(brain.blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET] || brain.blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC])
			march.waypoint = null
			continue
		var/turf/here = get_turf(marcher)
		if(here != march.last_turf)
			march.last_turf = here
			march.still_since = world.time
		if(march.waypoint && get_dist(here, march.waypoint) > 1 && world.time - march.still_since < stuck_grace)
			continue
		var/turf/next = next_waypoint(march, here)
		if(!next)
			continue
		march.waypoint = next
		march.still_since = world.time
		send_to(marcher, next)

/datum/controller/subsystem/horde/proc/send_to(mob/living/marcher, turf/destination)
	marcher.ai_cancel_actions()
	marcher.ai_bb_set(AIBLK_WANDER_POINT, destination)
	marcher.ai_append_tail(BT_TAIL_WANDER)
	marcher.ai_bb_set(AIBLK_AI_ALERT_MODE_UNTIL, world.time + 30 SECONDS)
	marcher.ai_wake_for_combat()

/datum/controller/subsystem/horde/proc/next_waypoint(datum/horde_march/march, turf/here)
	var/turf/objective = march.objective
	var/distance = max(abs(here.x - objective.x), abs(here.y - objective.y))
	if(distance <= search_radius || here.z != objective.z)
		return search_waypoint(march)
	if(distance <= march_leg)
		return open_turf_near(objective) || objective
	var/ratio = march_leg / distance
	var/turf/leg = locate(here.x + round((objective.x - here.x) * ratio), here.y + round((objective.y - here.y) * ratio), here.z)
	return open_turf_near(leg) || objective

/datum/controller/subsystem/horde/proc/search_waypoint(datum/horde_march/march)
	var/turf/objective = march.objective
	if(!in_building(march.quarry, objective))
		var/list/quarries = building_occupants(objective)
		march.quarry = length(quarries) ? pick(quarries) : null
	if(march.quarry)
		var/turf/hunted = get_turf(march.quarry)
		return open_turf_near(locate(hunted.x + rand(-search_spread, search_spread), hunted.y + rand(-search_spread, search_spread), hunted.z))
	var/list/floors = building_floors(objective)
	for(var/attempt in 1 to 5)
		var/turf/spot = open_turf_near(locate(objective.x + rand(-search_radius, search_radius), objective.y + rand(-search_radius, search_radius), pick(floors)))
		if(spot)
			return spot
	return null

/datum/controller/subsystem/horde/proc/in_building(mob/living/player, turf/objective)
	if(QDELETED(player) || player.stat == DEAD || !isturf(player.loc))
		return FALSE
	if(max(abs(player.x - objective.x), abs(player.y - objective.y)) > search_radius)
		return FALSE
	return player.z in building_floors(objective)

/datum/controller/subsystem/horde/proc/building_occupants(turf/objective)
	var/list/occupants = occupants_by_objective[objective]
	if(occupants)
		return occupants
	occupants = list()
	for(var/mob/living/player in GLOB.player_list)
		if(in_building(player, objective))
			occupants += player
	occupants_by_objective[objective] = occupants
	return occupants

/datum/controller/subsystem/horde/proc/building_floors(turf/objective)
	var/list/floors = floors_by_objective[objective]
	if(floors)
		return floors
	floors = list(objective.z)
	for(var/turf/stair_turf as anything in SSnav.stair_turfs)
		if(max(abs(stair_turf.x - objective.x), abs(stair_turf.y - objective.y)) <= search_radius)
			floors |= stair_turf.z
	floors_by_objective[objective] = floors
	return floors

/datum/controller/subsystem/horde/proc/open_turf_near(turf/center)
	if(!center)
		return null
	for(var/turf/open/floor/spot in range(2, center))
		if(!spot.is_blocked_turf(TRUE))
			return spot
	return null

#undef HORDE_TRAIT
#undef HORDE_FACTION
