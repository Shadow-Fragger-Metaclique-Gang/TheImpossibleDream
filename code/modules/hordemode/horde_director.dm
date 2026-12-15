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
	for(var/datum/horde_march/march as anything in marches)
		var/mob/living/marcher = march.marcher
		if(QDELETED(marcher) || marcher.stat == DEAD)
			marches -= march
			continue
		enlist(marcher)
		var/datum/behavior_tree/node/parallel/root/brain = marcher.ai_root
		if(!brain)
			continue
		if(brain.blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET])
			march.waypoint = null
			continue
		var/turf/here = get_turf(marcher)
		if(here != march.last_turf)
			march.last_turf = here
			march.still_since = world.time
		if(march.waypoint && get_dist(here, march.waypoint) > 1 && world.time - march.still_since < stuck_grace)
			continue
		march.waypoint = next_waypoint(here, march.objective)
		march.still_since = world.time
		bt_direct_mob_to(marcher, march.waypoint)

/datum/controller/subsystem/horde/proc/next_waypoint(turf/here, turf/objective)
	var/distance = get_dist(here, objective)
	if(distance <= 3)
		return open_turf_near(locate(objective.x + rand(-6, 6), objective.y + rand(-6, 6), objective.z)) || objective
	if(distance <= march_leg)
		return objective
	var/ratio = march_leg / distance
	var/turf/leg = locate(here.x + round((objective.x - here.x) * ratio), here.y + round((objective.y - here.y) * ratio), here.z)
	return open_turf_near(leg) || objective

/datum/controller/subsystem/horde/proc/open_turf_near(turf/center)
	if(!center)
		return null
	for(var/turf/open/floor/spot in range(2, center))
		if(!spot.is_blocked_turf(TRUE))
			return spot
	return null

#undef HORDE_TRAIT
#undef HORDE_FACTION
