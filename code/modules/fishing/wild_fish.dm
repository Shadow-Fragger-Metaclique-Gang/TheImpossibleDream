#define FISH_NOTICE_RANGE 2
#define FISH_DART_DELAY (0.4 SECONDS)

SUBSYSTEM_DEF(wild_fish)
	name = "Wild Fish"
	flags = SS_NO_INIT | SS_BACKGROUND
	priority = FIRE_PRIORITY_IDLE_NPC
	wait = 4
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME
	var/list/beds = list()
	var/list/swimming = list()
	var/list/currentrun = list()
	var/list/turf/eyes = list()
	var/list/species = list()
	var/beds_per_fish = 20
	var/sight_range = 10
	var/restock_time = 1 MINUTES
	var/restock_share = 0.1
	var/next_restock = 0
	var/stocked = FALSE
	var/to_spawn = 0

/datum/controller/subsystem/wild_fish/stat_entry(msg)
	msg = "F:[length(swimming)]|B:[length(beds)]"
	return ..()

/datum/controller/subsystem/wild_fish/fire(resumed)
	if(!resumed)
		currentrun = swimming.Copy()
		eyes = list()
		for(var/mob/player as anything in GLOB.player_list)
			var/turf/eye = get_turf(player)
			if(eye)
				eyes += eye
		if(world.time >= next_restock)
			next_restock = world.time + restock_time
			to_spawn = missing_fish()
			if(stocked)
				to_spawn = CEILING(to_spawn * restock_share, 1)
	while(to_spawn > 0)
		if(!spawn_fish() && !stocked)
			break
		to_spawn--
		if(MC_TICK_CHECK)
			return
	if(!to_spawn)
		stocked = TRUE
	while(length(currentrun))
		var/obj/item/reagent_containers/food/snacks/fish/fish = currentrun[length(currentrun)]
		currentrun.len--
		if(!QDELETED(fish) && !fish.dead && world.time >= fish.next_swim && in_sight(fish))
			fish.swim()
		if(MC_TICK_CHECK)
			return

/datum/controller/subsystem/wild_fish/proc/missing_fish()
	return max(round(length(beds) / beds_per_fish) - length(swimming), 0)

/datum/controller/subsystem/wild_fish/proc/in_sight(atom/thing)
	for(var/turf/eye as anything in eyes)
		if((eye.z == thing.z || eye.z == thing.z + 1) && max(abs(eye.x - thing.x), abs(eye.y - thing.y)) <= sight_range)
			return TRUE
	return FALSE

/datum/controller/subsystem/wild_fish/proc/spawn_fish()
	for(var/attempt in 1 to 5)
		if(!length(beds))
			return null
		var/turf/open/floor/rogue/water_bed/bed = pick(beds)
		if(!bed.holds_fish() || in_sight(bed))
			continue
		var/list/choices = species_of(bed.fishing_datum)
		if(!length(choices))
			continue
		var/fish_type = pickweight(choices)
		var/obj/item/reagent_containers/food/snacks/fish/fish = new fish_type(bed)
		fish.randomize_size_and_weight()
		fish.start_swimming()
		return fish
	return null

/datum/controller/subsystem/wild_fish/proc/species_of(source_type)
	if(species[source_type])
		return species[source_type]
	var/list/found = list()
	var/datum/fish_source/source = GLOB.preset_fish_sources[source_type]
	for(var/catch_type in source.fish_table)
		if(ispath(catch_type, /obj/item/reagent_containers/food/snacks/fish))
			found[catch_type] = source.fish_table[catch_type]
	species[source_type] = found
	return found

/turf/open/floor/rogue/water_bed/proc/holds_fish()
	return fishing_datum && surface_swimmable() && !is_blocked_turf(TRUE)

/turf/open/floor/rogue/water_bed/examine(mob/user)
	. = ..()
	var/turf/surface = GET_TURF_ABOVE(src)
	if(isopenspace(surface))
		surface.examine_fishing(user, .)

/turf/open/floor/rogue/water_bed/examine_more(mob/user)
	. = ..()
	var/turf/surface = GET_TURF_ABOVE(src)
	if(isopenspace(surface))
		surface.examine_catches(user, .)

/turf/open/transparent/openspace/examine(mob/user)
	. = ..()
	examine_fishing(user, .)

/turf/open/transparent/openspace/examine_more(mob/user)
	. = ..()
	examine_catches(user, .)

/turf/open/transparent/openspace/proc/fishing_bed()
	var/turf/open/floor/rogue/water_bed/bed = swim_bed()
	return istype(bed) && bed.fishing_datum ? bed : null

/turf/open/transparent/openspace/is_open_water()
	return !!fishing_bed()

/turf/open/transparent/openspace/get_fish_source()
	var/turf/open/floor/rogue/water_bed/bed = fishing_bed()
	if(!bed || !is_fishable())
		return null
	return get_regional_fish_source(bed.fishing_datum, get_area(src))

/turf/open/transparent/openspace/proc/prepare_fishing()
	var/datum/fish_source/source = get_fish_source()
	if(!source)
		return FALSE
	if(!GetComponent(/datum/component/fishing_spot))
		AddComponent(/datum/component/fishing_spot, source)
	return TRUE

/proc/water_surface_over(atom/target, level)
	var/turf/spot = get_turf(target)
	if(!spot || spot.z == level)
		return target
	var/turf/above = GET_TURF_ABOVE(spot)
	return above?.z == level && above.is_open_water() ? above : target

/obj/item/reagent_containers/food/snacks/fish
	var/swim_dir
	var/sprite_faces = WEST
	var/next_swim = 0

/obj/item/reagent_containers/food/snacks/fish/proc/start_swimming()
	if(!dead)
		return
	dead = FALSE
	anchored = TRUE
	SSwild_fish.swimming += src
	face(pick(EAST, WEST))

/obj/item/reagent_containers/food/snacks/fish/proc/stop_swimming()
	if(dead)
		return
	dead = TRUE
	anchored = FALSE
	SSwild_fish.swimming -= src
	if(QDELETED(src))
		return
	update_transform()
	var/turf/here = loc
	if(istype(here) && here.current_dir())
		SSliquid.currents[here] = TRUE

/obj/item/reagent_containers/food/snacks/fish/Moved(atom/OldLoc, Dir)
	. = ..()
	if(!dead && !istype(loc, /turf/open/floor/rogue/water_bed))
		stop_swimming()

/obj/item/reagent_containers/food/snacks/fish/proc/face(direction)
	if(!(direction & (EAST|WEST)))
		return
	swim_dir = direction & (EAST|WEST)
	update_transform()

/obj/item/reagent_containers/food/snacks/fish/proc/can_swim_to(direction)
	var/turf/open/floor/rogue/water_bed/next = get_step(src, direction)
	return istype(next) && next.holds_fish()

/obj/item/reagent_containers/food/snacks/fish/proc/swim()
	var/turf/open/floor/rogue/water_bed/here = loc
	if(!istype(here) || !here.holds_fish())
		stop_swimming()
		return
	for(var/mob/living/diver in range(FISH_NOTICE_RANGE, src))
		if(diver.stat != DEAD && prob(diver.m_intent == MOVE_INTENT_SNEAK ? 10 : 35))
			dart_from(diver)
			return
	var/direction = swim_dir
	if(prob(15))
		direction = pick(NORTH, SOUTH)
	if(!can_swim_to(direction))
		face(REVERSE_DIR(swim_dir))
		direction = swim_dir
	if(!can_swim_to(direction))
		direction = pick(NORTH, SOUTH)
	swim_step(direction, rand(8, 20))

/obj/item/reagent_containers/food/snacks/fish/proc/swim_step(direction, delay)
	next_swim = world.time + delay
	if(!can_swim_to(direction))
		return FALSE
	face(direction)
	set_glide_size(DELAY_TO_GLIDE_SIZE(delay))
	return Move(get_step(src, direction), direction)

/obj/item/reagent_containers/food/snacks/fish/proc/dart_from(atom/threat)
	var/list/away = list()
	for(var/direction in GLOB.cardinals)
		if(can_swim_to(direction) && get_dist_euclidian(get_step(src, direction), threat) > get_dist_euclidian(src, threat))
			away += direction
	return length(away) ? swim_step(pick(away), FISH_DART_DELAY) : FALSE

/obj/item/reagent_containers/food/snacks/fish/proc/grab_chance(mob/living/user)
	. = 20 + user.get_skill_level(/datum/skill/labor/fishing) * 8 + (user.STASPD - 10) * 3 - fishing_difficulty_modifier
	if(user.m_intent == MOVE_INTENT_SNEAK)
		. += 15
	return clamp(., 5, 90)

/obj/item/reagent_containers/food/snacks/fish/proc/try_grab(mob/living/user)
	if(!istype(user))
		return
	user.changeNext_move(CLICK_CD_MELEE)
	user.do_attack_animation(src)
	playsound(src, 'sound/foley/watermove (1).ogg', 60, TRUE)
	var/chance = grab_chance(user)
	var/roll = rand(1, 100)
	if(user.client?.prefs.showrolls)
		to_chat(user, span_smallnotice("[roll] vs [chance]"))
	if(roll > chance)
		dart_from(user)
		return
	stop_swimming()
	user.put_in_hands(src)
	user.mind?.add_sleep_experience(/datum/skill/labor/fishing, user.STAINT)
	user.earn_stat(STATKEY_SPD, GROWTH_FIND)
	record_featured_stat(FEATURED_STATS_FISHERS, user)
	record_round_statistic(STATS_FISH_CAUGHT)

#undef FISH_NOTICE_RANGE
#undef FISH_DART_DELAY
