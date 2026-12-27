/turf/proc/liquid_bed_below()
	if(!isopenspace(src))
		return null
	var/turf/below = GET_TURF_BELOW(src)
	if(!below || isopenspace(below) || below.liquid_art || below.liquid_cell?.basin_level)
		return null
	return below

/turf/proc/surface_swimmable()
	return DEPTH_REACHES(fluid_depth(), SUBMERSION_FLUID_THRESHOLD)

/turf/open/transparent/openspace/proc/swim_bed()
	var/turf/bed = liquid_bed_below()
	return bed?.surface_swimmable() ? bed : null

/turf/open/transparent/openspace/can_zFall(atom/movable/A, levels = 1, turf/target)
	if(isliving(A) && swim_bed())
		var/mob/living/L = A
		if(L.stat == CONSCIOUS && !L.incapacitated(ignore_restraints = TRUE))
			return FALSE
	return ..()

/turf/open/transparent/openspace/Entered(atom/movable/AM, atom/oldLoc)
	. = ..()
	if(isliving(AM) && !AM.throwing)
		enter_water(AM, oldLoc)

/turf/open/transparent/openspace/proc/enter_water(mob/living/L, atom/oldLoc)
	var/turf/bed = swim_surface_bed()
	if(!bed)
		return
	if(HAS_TRAIT(L, TRAIT_CURSE_ABYSSOR))
		L.freak_out()
		L.visible_message(span_warning("[L] spasms violently upon touching the water!"), span_danger("The water... it burns me!"))
		L.adjustFireLoss(25)
		return
	if(L.movement_type & FLYING)
		return
	if(bed.liquid_douse_depth())
		L.SoakMob(FULL_BODY)
	if(istype(oldLoc, type))
		playsound(L, pick('sound/foley/watermove (1).ogg','sound/foley/watermove (2).ogg'), 100, FALSE)
	else
		playsound(L, 'sound/foley/waterenter.ogg', 100, FALSE)
	if(SINKS_IN_WATER(L))
		L.sink_to_bed()

/turf/open/transparent/openspace/Exited(atom/movable/AM, atom/newloc)
	. = ..()
	if(!isliving(AM) || AM.throwing)
		return
	var/turf/bed = swim_surface_bed()
	if(!bed)
		return
	var/mob/living/user = AM
	if(user.submersion_exempt || SINKS_IN_WATER(user))
		return
	var/drained = swim_stamina_drain(user, get_dir(src, newloc), bed)
	if(drained && !user.stamina_add(drained, skill_used = /datum/skill/misc/swimming))
		user.Immobilize(30)
		addtimer(CALLBACK(user, TYPE_PROC_REF(/mob/living, Knockdown), 30), 1 SECONDS)

/turf/open/transparent/openspace/proc/swim_stamina_drain(mob/living/swimmer, travel_dir, turf/bed, grant_xp = TRUE)
	var/const/BASE_STAM_DRAIN = 15
	var/const/MIN_STAM_DRAIN = 1
	var/const/STAM_PER_LEVEL = 5
	var/const/UNSKILLED_ARMOR_PENALTY = 40
	if(!isliving(swimmer) || swimmer.submersion_exempt || swimmer.buckled)
		return 0
	if(bed.liquid_cell?.flow_dir && travel_dir == bed.liquid_cell.flow_dir)
		return 0
	var/abyssor_swim_bonus = HAS_TRAIT(swimmer, TRAIT_ABYSSOR_SWIM) ? 5 : 0
	. = max(BASE_STAM_DRAIN - (swimmer.get_skill_level(/datum/skill/misc/swimming) * STAM_PER_LEVEL) - abyssor_swim_bonus, MIN_STAM_DRAIN)
	if(grant_xp && swimmer.mind)
		swimmer.mind.add_sleep_experience(/datum/skill/misc/swimming, swimmer.STAINT * 0.5)
	if(!swimmer.check_armor_skill())
		. += UNSKILLED_ARMOR_PENALTY
	for(var/D in GLOB.cardinals)
		if(istype(get_step(src, D), /turf/open/floor))
			return 0

/mob/living/proc/swims_well()
	return !SINKS_IN_WATER(src) && (HAS_TRAIT(src, TRAIT_ABYSSOR_SWIM) || get_skill_level(/datum/skill/misc/swimming) >= SKILL_LEVEL_JOURNEYMAN)

/mob/living/proc/dares_swim()
	return swims_well() || (!SINKS_IN_WATER(src) && ai_bb_get(AIBLK_BASIC_MOB_FLEEING))

/turf/open/transparent/openspace/get_heuristic_slowdown(mob/traverser, travel_dir)
	var/const/LOW_STAM_PENALTY = 7
	var/const/LAST_RESORT_PENALTY = 200
	. = ..()
	var/turf/bed = swim_surface_bed()
	if(!bed || !isliving(traverser))
		return
	var/mob/living/L = traverser
	if(!L.swims_well())
		. += LAST_RESORT_PENALTY
	if(HAS_TRAIT(traverser, TRAIT_INFINITE_STAMINA))
		return
	if(L.max_stamina - L.stamina < swim_stamina_drain(L, travel_dir, bed, FALSE))
		. += LOW_STAM_PENALTY

/turf/proc/swim_surface_bed()
	if(istype(src, /turf/open/water))
		return null
	var/turf/bed = src
	if(isopenspace(src))
		bed = liquid_bed_below()
		if(!bed?.surface_swimmable())
			return null
	else if(!LIQUID_REACHES(src, SUBMERSION_FLUID_THRESHOLD) || !surface_swimmable())
		return null
	if(platform_atom_count > 0)
		return null
	return bed

/proc/liquid_swim_slowdown(mob/user)
	var/returned = initial(/turf/open/water/cleanshallow/deep::slowdown)
	if(ishuman(user))
		var/mob/living/carbon/human/H = user
		switch(H.highest_ac_worn())
			if(ARMOR_CLASS_HEAVY)
				returned += 1.5
			if(ARMOR_CLASS_MEDIUM)
				returned += 1
		if(HAS_TRAIT(user, TRAIT_ABYSSOR_SWIM))
			returned -= 1
	return max(returned, 0.5)

/turf/open/get_slowdown(mob/user)
	. = ..()
	if(swim_surface_bed())
		. = max(., liquid_swim_slowdown(user))

/mob/living/proc/swim_vertically(direction)
	var/turf/here = loc
	if(!isturf(here))
		return FALSE
	if(direction == UP && here.surface_swimmable() && istype(GET_TURF_ABOVE(here), /turf/open/floor/rogue/frozen_water))
		break_ice_overhead()
		return TRUE
	var/turf/open/transparent/openspace/surface = direction == DOWN ? here : GET_TURF_ABOVE(here)
	if(!istype(surface))
		return FALSE
	var/turf/bed = surface.swim_bed()
	if(!bed || (direction == UP && bed != here))
		return FALSE
	if(direction == UP && SINKS_IN_WATER(src))
		to_chat(src, span_warning("It's too heavy to swim up!"))
		return TRUE
	var/turf/destination = direction == DOWN ? bed : surface
	if(!can_zTravel(destination, direction))
		to_chat(src, span_warning("Something blocks the way."))
		return TRUE
	forceMove(destination)
	changeNext_move(CLICK_CD_MELEE)
	return TRUE

/mob/living/proc/break_ice_overhead()
	if(SINKS_IN_WATER(src))
		to_chat(src, span_warning("It's too heavy to swim up!"))
		return
	changeNext_move(CLICK_CD_MELEE)
	visible_message(span_warning("[src] pounds on the ice overhead!"), span_warning("I pound on the ice overhead!"))
	if(!do_after(src, 10 SECONDS, allow_movement = TRUE))
		return
	var/turf/open/floor/rogue/frozen_water/ice = GET_TURF_ABOVE(get_turf(src))
	if(!istype(ice) || length(ice.baseturfs) <= 1)
		return
	playsound(ice, 'sound/foley/hit_rock.ogg', 100, TRUE)
	ice.turf_destruction("blunt")

/mob/living/carbon/human/proc/fresh_body_ac()
	update_worn_ac_cache()
	return cached_body_ac

/mob/living/proc/sink_to_bed()
	var/turf/open/transparent/openspace/surface = loc
	if(!istype(surface))
		return FALSE
	var/turf/bed = surface.swim_bed()
	if(!bed || !can_zTravel(bed, DOWN))
		return FALSE
	forceMove(bed)
	to_chat(src, span_danger("The weight drags me under!"))
	return TRUE

/mob/living/carbon/human/update_equipment_speed_mods()
	. = ..()
	if(!QDELETED(src) && isopenspace(loc) && SINKS_IN_WATER(src))
		sink_to_bed()

/mob/living/jump_action(atom/A)
	var/turf/T = get_turf(src)
	if(T?.swim_surface_bed() && !submersion_exempt)
		return FALSE
	return ..()
