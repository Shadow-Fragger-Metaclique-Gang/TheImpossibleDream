/// Basins and painted liquid turfs are contained in their own z-level, so openspace above them, or above more openspace, is air rather than a surface.
/turf/proc/liquid_bed_below()
	if(!isopenspace(src))
		return null
	var/turf/below = GET_TURF_BELOW(src)
	if(!below || isopenspace(below) || below.liquid_art || below.liquid_cell?.basin_level)
		return null
	return below

/turf/proc/surface_swimmable()
	return fluid_depth() >= SUBMERSION_FLUID_THRESHOLD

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
	if(!isliving(AM) || AM.throwing || !swim_surface_bed())
		return
	var/mob/living/L = AM
	if(HAS_TRAIT(L, TRAIT_CURSE_ABYSSOR))
		L.freak_out()
		L.visible_message(span_warning("[L] spasms violently upon touching the water!"), span_danger("The water... it burns me!"))
		L.adjustFireLoss(25)
		return
	if(L.movement_type & FLYING)
		return
	L.SoakMob(FULL_BODY)
	if(istype(oldLoc, type))
		playsound(AM, pick('sound/foley/watermove (1).ogg','sound/foley/watermove (2).ogg'), 100, FALSE)
	else
		playsound(AM, 'sound/foley/waterenter.ogg', 100, FALSE)

/turf/open/transparent/openspace/Exited(atom/movable/AM, atom/newloc)
	. = ..()
	if(!isliving(AM) || AM.throwing)
		return
	var/turf/bed = swim_surface_bed()
	if(!bed)
		return
	var/mob/living/user = AM
	if(user.submersion_exempt)
		return
	var/drained = swim_stamina_drain(user, get_dir(src, newloc), bed)
	if(drained && !user.stamina_add(drained, skill_used = /datum/skill/misc/swimming))
		user.visible_message(span_danger("[user] is too exhausted to swim!"), span_danger("I'm too exhausted to swim!"))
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

/turf/open/transparent/openspace/get_heuristic_slowdown(mob/traverser, travel_dir)
	var/const/LOW_STAM_PENALTY = 7
	. = ..()
	var/turf/bed = swim_surface_bed()
	if(!bed || !isliving(traverser) || HAS_TRAIT(traverser, TRAIT_INFINITE_STAMINA))
		return
	var/mob/living/L = traverser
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
	else if(LIQUID_DEPTH(src) < SUBMERSION_FLUID_THRESHOLD || !surface_swimmable())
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

/mob/living/jump_action(atom/A)
	var/turf/T = get_turf(src)
	if(T?.swim_surface_bed() && !submersion_exempt)
		to_chat(src, span_warning("I can't jump while floating."))
		return FALSE
	return ..()
