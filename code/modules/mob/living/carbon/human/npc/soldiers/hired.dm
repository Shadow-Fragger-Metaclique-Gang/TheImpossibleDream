#define HIRED_LINES_FILE "rt/hired_lines.json"
#define HIRED_GREETING_GAP (5 MINUTES)
#define HIRED_LOOK_EVERY (2 SECONDS)
#define HIRED_SIGHT 7
#define HIRED_RING_MIN 3
#define HIRED_RING_MAX 8
#define HIRED_LEG_LIMIT (2 MINUTES)
#define HIRED_PAUSE_MIN (4 SECONDS)
#define HIRED_PAUSE_MAX (10 SECONDS)
#define HIRED_OUTSIDE_MIN (3 MINUTES)
#define HIRED_OUTSIDE_MAX (6 MINUTES)
#define HIRED_INSIDE_MIN (2 MINUTES)
#define HIRED_INSIDE_MAX (4 MINUTES)
#define HIRED_REPLAN (30 SECONDS)
#define HIRED_ALARM_EVERY (1 SECONDS)
#define HIRED_REACH_RETRY (10 SECONDS)
#define HIRED_DOOR_REACH 6
#define HIRED_FLOOR_COST 20

GLOBAL_LIST_INIT(hired_foe_kinds, list(
	/mob/living/carbon/human/species/npc/deadite = "deadite",
	/mob/living/carbon/human/species/skeleton = "skeleton",
	/mob/living/carbon/human/species/dwarfskeleton = "skeleton",
	/mob/living/simple_animal/hostile/rogue/dragger = "haunt",
	/mob/living/simple_animal/hostile/rogue/haunt = "haunt",
	/mob/living/simple_animal/hostile/retaliate/rogue/mudcrab/cabbit/undead = "dead_beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/bigrat/undead = "dead_beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/fox/undead = "dead_beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/wolf_undead = "dead_beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/saiga/undead = "dead_beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/boar/undead = "dead_beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/troll/undead = "dead_beast",
	/mob/living/carbon/human/species/human/northern/searaider = "searaider",
	/mob/living/carbon/human/species/human/northern/highwayman = "highwayman",
	/mob/living/carbon/human/species/elf/dark/drowraider = "drow",
	/mob/living/carbon/human/species/goblin = "goblin",
	/mob/living/carbon/human/species/hobgoblin = "goblin",
	/mob/living/carbon/human/species/orc = "orc",
	/mob/living/simple_animal/hostile/retaliate/rogue/troll = "troll",
	/mob/living/simple_animal/hostile/retaliate/rogue/spider = "spider",
	/mob/living/simple_animal/hostile/retaliate/rogue/mirespider = "spider",
	/mob/living/simple_animal/hostile/rogue/mirespider_paralytic = "spider",
	/mob/living/simple_animal/hostile/rogue/mirespider_lurker = "spider",
	/mob/living/simple_animal/hostile/retaliate/rogue/bigrat = "beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/wolf = "beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/mole = "beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/mossback = "beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/direbear = "beast",
	/mob/living/simple_animal/hostile/retaliate/rogue/elemental = "elemental",
	/mob/living/simple_animal/hostile/retaliate/rogue/fae = "fae",
	/mob/living/simple_animal/hostile/retaliate/rogue/infernal = "infernal",
))

GLOBAL_LIST_EMPTY(hired_foe_kind_by_type)

/proc/hired_foe_kind(foe_type)
	if(!foe_type)
		return "foe"
	. = GLOB.hired_foe_kind_by_type[foe_type]
	if(.)
		return
	. = "foe"
	for(var/family in GLOB.hired_foe_kinds)
		if(ispath(foe_type, family))
			. = GLOB.hired_foe_kinds[family]
			break
	GLOB.hired_foe_kind_by_type[foe_type] = .

/mob/living/carbon/human/species/human/northern/hired
	bt_tree = /datum/behavior_tree/node/selector/human_npc_tree
	faction = list(FACTION_NEUTRAL, FACTION_STATION)
	ambushable = FALSE
	dodgetime = 30
	d_intent = INTENT_PARRY
	var/voice = "soldier"
	var/turf/lodge
	var/list/turf/route
	var/route_step = 0
	var/route_ends = 0
	var/leg_ends = 0
	var/outside = FALSE
	var/on_watch = FALSE
	var/last_saw_player = 0
	var/next_look = 0
	var/alarmed = FALSE
	var/next_alarm_check = 0
	var/turf/alarm_station
	var/turf/alarm_spot
	var/list/unreachable

/mob/living/carbon/human/species/human/northern/hired/man_at_arms
	npc_archetype = /datum/npc_archetype/hired/man_at_arms

/mob/living/carbon/human/species/human/northern/hired/knight
	npc_archetype = /datum/npc_archetype/hired/knight
	voice = "knight"

/mob/living/carbon/human/species/human/northern/hired/marksman
	bt_tree = /datum/behavior_tree/node/selector/human_npc_tree/archer
	var/list/balcony

/mob/living/carbon/human/species/human/northern/hired/marksman/bowman
	npc_archetype = /datum/npc_archetype/hired/bowman

/mob/living/carbon/human/species/human/northern/hired/marksman/crossbowman
	npc_archetype = /datum/npc_archetype/hired/crossbowman

/mob/living/carbon/human/species/human/northern/hired/proc/lines(key)
	return strings(HIRED_LINES_FILE, "[voice]_[key]")

/mob/living/carbon/human/species/human/northern/hired/configure_ai_root()
	. = ..()
	ai_root.can_idle = FALSE
	ai_root.blackboard[AIBLK_OBSTACLE_TARGETING_WHITELIST] = list()

/mob/living/carbon/human/species/human/northern/hired/after_creation(mob/dead/new_player/new_player)
	..()
	AddComponent(/datum/component/npc_death_line, lines("death"), 50)
	last_saw_player = world.time
	take_post()
	say(pick(lines("hired")))

/mob/living/carbon/human/species/human/northern/hired/proc/take_post()
	var/list/rooms = SShorde.patrol_rooms()
	if(!length(rooms))
		return
	post_area = rooms
	lodge = pick(SShorde.objectives)
	post = lodge
	SShorde.guards |= src

/mob/living/carbon/human/species/human/northern/hired/Destroy()
	SShorde.guards -= src
	return ..()

/mob/living/carbon/human/species/human/northern/hired/marksman/take_post()
	..()
	if(!lodge)
		return
	var/datum/horde_building/building = SShorde.building_of(lodge)
	var/list/deck = building.balcony()
	if(!length(deck))
		return
	balcony = deck
	post_area = deck
	post = pick(deck)

/mob/living/carbon/human/species/human/northern/hired/npc_is_posted()
	return !!post

/mob/living/carbon/human/species/human/northern/hired/npc_in_post(turf/spot)
	return !post || SShorde.near_haven(spot)

/mob/living/carbon/human/species/human/northern/hired/marksman/npc_in_post(turf/spot)
	return balcony ? !!balcony[spot] : ..()

/mob/living/carbon/human/species/human/northern/hired/npc_loot_wanted(obj/item/candidate)
	return FALSE

/mob/living/carbon/human/species/human/northern/hired/npc_lines_against(atom/foe)
	return lines(hired_foe_kind(foe?.type))

/mob/living/carbon/human/species/human/northern/hired/proc/greeting(mob/living/carbon/human/player)
	return "Hail."

/mob/living/carbon/human/species/human/northern/hired/knight/greeting(mob/living/carbon/human/player)
	if(player.pronouns == SHE_HER || (player.pronouns != HE_HIM && player.gender == FEMALE))
		return "Greetings, milady."
	return "Greetings, milord."

/mob/living/carbon/human/species/human/northern/hired/proc/greet_players()
	if(world.time < next_look)
		return
	next_look = world.time + HIRED_LOOK_EVERY
	var/turf/here = get_turf(src)
	for(var/mob/living/carbon/human/player in GLOB.player_list)
		var/turf/there = get_turf(player)
		if(player.stat == DEAD || !there || there.z != here.z || get_dist(here, there) > HIRED_SIGHT || player.hidden_from(src) || los_blocked(here, there))
			continue
		if(world.time - last_saw_player > HIRED_GREETING_GAP)
			say(greeting(player))
		last_saw_player = world.time
		return

/mob/living/carbon/human/species/human/northern/hired/proc/keeps_watch()
	return GLOB.tod == "dusk" || GLOB.tod == "night"

/mob/living/carbon/human/species/human/northern/hired/npc_patrol(datum/behavior_tree/node/parallel/root/root, list/blackboard)
	greet_players()
	if(!post || root.order || answer_horde(root, blackboard))
		return
	if(keeps_watch() != on_watch)
		root.clear_blackboard_key(AIBLK_WANDER_POINT)
		blackboard -= AIBLK_PATROL_AT
	if(blackboard[AIBLK_WANDER_POINT])
		if(world.time < leg_ends)
			blackboard[AIBLK_PATROL_AT] = world.time + rand(HIRED_PAUSE_MIN, HIRED_PAUSE_MAX)
			return
		root.clear_blackboard_key(AIBLK_WANDER_POINT)
	if(world.time < blackboard[AIBLK_PATROL_AT])
		return
	var/turf/next = next_patrol_point()
	if(!next)
		return
	leg_ends = world.time + HIRED_LEG_LIMIT
	root.set_blackboard_key(AIBLK_WANDER_POINT, next)

/mob/living/carbon/human/species/human/northern/hired/npc_on_patrol()
	return !alarmed && ..()

/mob/living/carbon/human/species/human/northern/hired/proc/answer_horde(datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/mob/living/intruder = blackboard[AIBLK_WANDER_POINT]
	if(isliving(intruder))
		if(blackboard[AIBLK_FAILED_PATH_DEST] == intruder)
			LAZYSET(unreachable, REF(intruder), world.time + HIRED_REACH_RETRY)
		else
			var/datum/horde_march/march = SShorde.march_of(intruder)
			if(march?.raids(SShorde.building_of(lodge)))
				return TRUE
		root.clear_blackboard_key(AIBLK_WANDER_POINT)
		next_alarm_check = 0
	if(world.time < next_alarm_check)
		return alarmed
	next_alarm_check = world.time + HIRED_ALARM_EVERY
	intruder = nearest_intruder()
	if(intruder)
		alarmed = TRUE
		alarm_station = null
		alarm_spot = null
		root.set_blackboard_key(AIBLK_WANDER_POINT, intruder)
		return TRUE
	if(keeps_watch() && guard_threatened_door(root, blackboard))
		alarmed = TRUE
		return TRUE
	if(alarmed)
		alarmed = FALSE
		alarm_station = null
		alarm_spot = null
		unreachable = null
		root.clear_blackboard_key(AIBLK_WANDER_POINT)
		blackboard -= AIBLK_PATROL_AT
	return FALSE

/mob/living/carbon/human/species/human/northern/hired/marksman/answer_horde(datum/behavior_tree/node/parallel/root/root, list/blackboard)
	return balcony ? FALSE : ..()

/mob/living/carbon/human/species/human/northern/hired/proc/nearest_intruder()
	var/datum/horde_building/building = SShorde.building_of(lodge)
	var/nearest_gap = INFINITY
	for(var/datum/horde_march/march as anything in SShorde.marches)
		if(!march.raids(building))
			continue
		var/mob/living/raider = march.marcher
		if(world.time < LAZYACCESS(unreachable, REF(raider)))
			continue
		var/gap = max(abs(raider.x - x), abs(raider.y - y)) + abs(raider.z - z) * HIRED_FLOOR_COST
		if(gap < nearest_gap)
			nearest_gap = gap
			. = raider

/mob/living/carbon/human/species/human/northern/hired/proc/guard_threatened_door(datum/behavior_tree/node/parallel/root/root, list/blackboard)
	var/datum/horde_building/building = SShorde.building_of(lodge)
	var/list/mob/living/raiders = list()
	for(var/datum/horde_march/march as anything in SShorde.marches)
		if(march.raids(building, SShorde.yard) && march.marcher.z == lodge.z)
			raiders += march.marcher
	if(!length(raiders))
		return FALSE
	if(!alarm_station && on_watch && length(route))
		alarm_station = route[1]
	var/turf/station = threatened_station(raiders, building)
	if(!station)
		return FALSE
	if(station != alarm_station || !alarm_spot || spot_taken(alarm_spot))
		alarm_station = station
		alarm_spot = free_spot_by(station, building)
	if(alarm_spot && alarm_spot != get_turf(src))
		if(blackboard[AIBLK_WANDER_POINT] != alarm_spot)
			root.set_blackboard_key(AIBLK_WANDER_POINT, alarm_spot)
	else
		root.clear_blackboard_key(AIBLK_WANDER_POINT)
	return TRUE

/mob/living/carbon/human/species/human/northern/hired/proc/threatened_station(list/mob/living/raiders, datum/horde_building/building)
	if(alarm_station)
		for(var/mob/living/raider as anything in raiders)
			if(get_dist(raider, alarm_station) <= HIRED_DOOR_REACH)
				return alarm_station
	var/list/turf/stations = building.door_stations()
	var/nearest_gap = INFINITY
	for(var/mob/living/raider as anything in raiders)
		var/turf/closest
		for(var/turf/station as anything in stations)
			if(!closest || get_dist(raider, station) < get_dist(raider, closest))
				closest = station
		if(!closest)
			return null
		var/gap = z == closest.z ? get_dist(src, closest) : HIRED_FLOOR_COST + get_dist(locate(x, y, closest.z), closest)
		if(gap < nearest_gap)
			nearest_gap = gap
			. = closest
	if(alarm_station && get_dist(., alarm_station) <= 2)
		return alarm_station

/mob/living/carbon/human/species/human/northern/hired/proc/spot_taken(turf/spot)
	for(var/mob/living/occupant in spot)
		if(occupant != src)
			return TRUE
	for(var/mob/living/carbon/human/species/human/northern/hired/other in SShorde.guards)
		if(other != src && other.stat == CONSCIOUS && other.alarm_spot == spot)
			return TRUE
	return FALSE

/mob/living/carbon/human/species/human/northern/hired/proc/free_spot_by(turf/station, datum/horde_building/building)
	for(var/turf/open/floor/spot in spiral_range_turfs(2, station))
		if(building.reach_of(spot) == 0 && npc_can_stand(spot) && !spot_taken(spot) && !los_blocked(station, spot))
			return spot
	return null

/mob/living/carbon/human/species/human/northern/hired/proc/next_patrol_point()
	if(!npc_in_post(get_turf(src)))
		return post
	if(keeps_watch() != on_watch || world.time >= route_ends)
		on_watch = keeps_watch()
		plan_route()
	for(var/tries in 1 to length(route))
		route_step = route_step % length(route) + 1
		if(npc_can_stand(route[route_step]))
			return route[route_step]
	return null

/mob/living/carbon/human/species/human/northern/hired/proc/plan_route()
	var/datum/horde_building/building = SShorde.building_of(lodge)
	route_step = 0
	route_ends = INFINITY
	if(on_watch)
		route = list()
		var/list/turf/stations = building.door_stations()
		var/list/turf/free = stations.Copy()
		for(var/mob/living/carbon/human/species/human/northern/hired/other in SShorde.guards)
			if(other != src && other.on_watch && length(other.route))
				free -= other.route[1]
		if(length(free))
			route += pick(free)
		else if(length(stations))
			route += pick(stations)
	else
		outside = !outside
		if(outside)
			route = patrol_loop(building.ring(rand(HIRED_RING_MIN, HIRED_RING_MAX)), prob(50))
			route_ends = world.time + rand(HIRED_OUTSIDE_MIN, HIRED_OUTSIDE_MAX)
		if(!outside || length(route) < 3)
			outside = FALSE
			route = patrol_loop(largest_room(), prob(50))
			route_ends = world.time + rand(HIRED_INSIDE_MIN, HIRED_INSIDE_MAX)
	if(!length(route))
		route_ends = world.time + HIRED_REPLAN
	start_nearby()

/mob/living/carbon/human/species/human/northern/hired/proc/start_nearby()
	var/turf/here = get_turf(src)
	var/nearest_gap = INFINITY
	for(var/index in 1 to length(route))
		var/turf/point = route[index]
		var/gap = abs(point.x - here.x) + abs(point.y - here.y)
		if(gap < nearest_gap)
			nearest_gap = gap
			route_step = index - 1

/mob/living/carbon/human/species/human/northern/hired/marksman/plan_route()
	if(!balcony)
		return ..()
	route_step = 0
	route = patrol_loop(balcony, TRUE)
	route_ends = length(route) ? INFINITY : world.time + HIRED_REPLAN
	start_nearby()

/mob/living/carbon/human/species/human/northern/hired/proc/largest_room()
	var/list/rooms = SShorde.patrol_rooms()
	for(var/tries in 1 to 6)
		var/turf/start = pick(rooms)
		if(start.is_blocked_turf(TRUE))
			continue
		var/list/room = find_patrol_area(start, src)
		if(length(room) > length(.))
			. = room

#undef HIRED_LINES_FILE
#undef HIRED_GREETING_GAP
#undef HIRED_LOOK_EVERY
#undef HIRED_SIGHT
#undef HIRED_RING_MIN
#undef HIRED_RING_MAX
#undef HIRED_LEG_LIMIT
#undef HIRED_PAUSE_MIN
#undef HIRED_PAUSE_MAX
#undef HIRED_OUTSIDE_MIN
#undef HIRED_OUTSIDE_MAX
#undef HIRED_INSIDE_MIN
#undef HIRED_INSIDE_MAX
#undef HIRED_REPLAN
#undef HIRED_ALARM_EVERY
#undef HIRED_REACH_RETRY
#undef HIRED_DOOR_REACH
#undef HIRED_FLOOR_COST
