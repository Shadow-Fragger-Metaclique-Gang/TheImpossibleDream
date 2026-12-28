/turf/proc/nav_cell_code()
	var/code = 0
	var/tint = MAP_TINT_NONE
	var/atom/shown = src
	if(density)
		code |= NAV_CELL_TURF_DENSE
		if(opacity)
			code |= NAV_CELL_LOS_HARD
		if(npc_scalable())
			code |= NAV_CELL_SCALABLE
	if(opacity)
		code |= NAV_CELL_LOS_SOFT
	if(isopenspace(src))
		code |= NAV_CELL_OPENSPACE
	var/rank = (istype(src, /turf/open/lava) || (BESIDE_LAVA(src) && !density) || (liquid_cell && scalding())) ? NAV_RANK_UNSAFE : (density && nav_breakable() ? NAV_RANK_BREAKABLE : 0)
	for(var/atom/movable/thing as anything in contents)
		if(thing.opacity)
			code |= NAV_CELL_LOS_SOFT
			if(thing.density)
				code |= NAV_CELL_LOS_HARD
		if(!isobj(thing))
			continue
		var/obj/blocker = thing
		if(blocker.map_tint > tint)
			tint = blocker.map_tint
			shown = blocker
		if(rank < NAV_RANK_UNSAFE)
			rank = max(rank, blocker.nav_obstacle_rank())
	if(density && rank != NAV_RANK_BREAKABLE)
		rank = nav_diggable() ? NAV_RANK_SOLID : 0
	switch(rank)
		if(0)
			var/turf/bed = isopenspace(src) ? swim_surface_bed() : null
			if(bed)
				code |= bed.scalding() ? NAV_CLASS_UNSAFE : NAV_CLASS_SWIM
		if(NAV_RANK_UNSAFE)
			code |= NAV_CLASS_UNSAFE
		if(NAV_RANK_SOLID)
			code |= NAV_CLASS_DENSE_OBJ
		if(NAV_RANK_BREAKABLE)
			code |= NAV_CLASS_BREAKABLE
		if(NAV_RANK_DOOR_LOCKED)
			code |= NAV_CLASS_DOOR_LOCKED
		if(NAV_RANK_DOOR)
			code |= NAV_CLASS_DOOR
		if(NAV_RANK_CLIMB)
			code |= NAV_CLASS_CLIMB
	var/name_id = SSnav.name_ids[shown.name] || SSnav.add_name(shown.name)
	return code | ((tint || map_tint) << NAV_CELL_TINT_SHIFT) | (name_id << NAV_CELL_NAME_SHIFT)

/turf/proc/nav_breakable()
	return FALSE

/turf/closed/wall/nav_breakable()
	return max_integrity > 0 && max_integrity <= NAV_BREAKABLE_LIMIT

/obj/proc/nav_breakable()
	return !(resistance_flags & INDESTRUCTIBLE) && max_integrity > 0 && max_integrity <= NAV_BREAKABLE_LIMIT

/turf/proc/nav_diggable()
	return FALSE

/turf/closed/mineral/nav_diggable()
	return max_integrity > 0 && max_integrity <= NAV_BREAKABLE_LIMIT

/turf/proc/nav_barrier(mob/living/breaker)
	if(density)
		if(nav_breakable())
			return breaker.breaks_in() ? src : null
		return (nav_diggable() && breaker.digs_rock()) ? src : null
	if(!breaker.breaks_in())
		return null
	for(var/obj/thing in src)
		if(thing.nav_obstacle_rank() == NAV_RANK_BREAKABLE)
			return thing

/turf/proc/pit_floor(direction)
	var/turf/open/transparent/openspace/gap = get_step(src, direction)
	if(!istype(gap) || gap.swim_surface_bed())
		return null
	var/turf/floor = GET_TURF_BELOW(gap)
	return isopenspace(floor) ? null : floor

/turf/proc/npc_scalable()
	return FALSE

/turf/closed/npc_scalable()
	return density && wallclimb && !climbdiff

/turf/proc/pit_rim(direction)
	var/turf/open/transparent/openspace/gap = GET_TURF_ABOVE(src)
	var/turf/face = get_step(src, direction)
	if(!istype(gap) || gap.swim_surface_bed() || !face?.npc_scalable())
		return null
	var/turf/rim = GET_TURF_ABOVE(face)
	return (rim && !isopenspace(rim)) ? rim : null

/turf/proc/nav_stair_links()
	var/obj/structure/stairs/stair = locate() in src
	var/turf/up = stair?.get_target_loc(stair.dir)
	var/turf/down = stair?.get_target_loc(REVERSE_DIR(stair.dir))
	return list(x, y, z, up?.x || 0, up?.y || 0, up?.z || 0, down?.x || 0, down?.y || 0, down?.z || 0)

/obj/proc/nav_obstacle_rank()
	if(!density)
		return 0
	return nav_breakable() ? NAV_RANK_BREAKABLE : NAV_RANK_SOLID

/obj/structure/nav_obstacle_rank()
	if(!density)
		return 0
	return climbable ? NAV_RANK_CLIMB : ..()

/obj/machinery/nav_obstacle_rank()
	if(!density)
		return 0
	return climbable ? NAV_RANK_CLIMB : ..()

/obj/machinery/light/rogue/nav_obstacle_rank()
	if(on && crossfire)
		return NAV_RANK_UNSAFE
	return ..()

/obj/structure/glowshroom/nav_obstacle_rank()
	return NAV_RANK_UNSAFE

/obj/structure/plasticflaps/nav_obstacle_rank()
	return NAV_RANK_UNSAFE

/obj/structure/flora/roguegrass/bush/nav_obstacle_rank()
	if(occupied)
		return NAV_RANK_UNSAFE
	return ..()

/obj/structure/closet/nav_obstacle_rank()
	if(wall_mounted)
		return 0
	return ..()

/obj/structure/closet/crate/chest/autogrinder/nav_obstacle_rank()
	return 0

/obj/structure/closet/crate/chest/autosmither/nav_obstacle_rank()
	return 0

/obj/structure/roguetent/nav_obstacle_rank()
	return density ? NAV_RANK_DOOR : 0

/obj/structure/mineral_door/nav_obstacle_rank()
	if(!density)
		return 0
	if(!anchored)
		return ..()
	return locked ? NAV_RANK_DOOR_LOCKED : NAV_RANK_DOOR

/mob/living/proc/nav_path_profile()
	var/profile = NAV_PROFILE_CARDINAL
	if(HAS_TRAIT(src, TRAIT_BASHDOORS))
		profile |= NAV_PROFILE_PROVOKED | (255 << NAV_PROFILE_STRENGTH_SHIFT)
	else if(!ishuman(src))
		profile |= NAV_PROFILE_NO_DOORS
	if(ai_root?.short_sighted)
		profile |= NAV_PROFILE_SHORT_SIGHTED
		if(ai_root.order)
			profile |= NAV_PROFILE_SEEKS_WAY_IN
	if(swims_well())
		profile |= NAV_PROFILE_SWIMS
	else if(dares_swim())
		profile |= NAV_PROFILE_SWIMS_IF_TRAPPED
	profile |= nav_leap() << NAV_PROFILE_LEAP_SHIFT
	return profile

/mob/living/proc/nav_abilities()
	return (npc_on_patrol() ? NAV_ABILITY_NO_CLIMB : 0) | (digs_rock() ? NAV_ABILITY_DIGS : 0) | (smashes_walls() ? NAV_ABILITY_SMASHES : 0) | (breach_pace() << NAV_ABILITY_PACE_SHIFT) | (scales_walls() ? NAV_ABILITY_SCALES : 0) | (clings_walls() ? NAV_ABILITY_CLINGS : 0)

/mob/living/proc/scales_walls()
	return FALSE

/mob/living/carbon/human/scales_walls()
	return !npc_on_patrol()

/mob/living/simple_animal/scales_walls()
	return dextrous && !npc_on_patrol()

/mob/living/proc/clings_walls()
	return FALSE

/mob/living/carbon/human/clings_walls()
	return scales_walls() && highest_ac_worn() <= ARMOR_CLASS_LIGHT && grip_cost() * 6 < max_stamina

/mob/living/proc/grip_cost()
	return round(30 / max(get_skill_level(/datum/skill/misc/climbing), SKILL_LEVEL_NOVICE), 1)

/mob/living/proc/grip_ready()
	return stamina + grip_cost() * 6 < max_stamina

/mob/living/proc/grip_failing()
	return stamina + grip_cost() * 4 >= max_stamina

/mob/living/proc/nav_leap()
	return 0

/mob/living/proc/ai_leap(turf/landing)
	return FALSE

/mob/living/proc/can_leap_gap(turf/from, turf/into)
	if(get_dist(from, into) > nav_leap() + 1 || (from.x != into.x && from.y != into.y))
		return FALSE
	if(into.density || into.is_blocked_turf(TRUE) || !into.can_traverse_safely(src))
		return FALSE
	var/direction = get_dir(from, into)
	var/turf/over = get_step(from, direction)
	while(over && over != into)
		if(over.density || over.is_blocked_turf(TRUE))
			return FALSE
		over = get_step(over, direction)
	return !!over

/mob/living/proc/nav_has_relaxed_passage()
	if(pass_flags & (PASSTABLE | PASSGRILLE | PASSMOB))
		return TRUE
	if(movement_type & (FLYING | FLOATING))
		return TRUE
	if(HAS_TRAIT(src, TRAIT_NOFIRE) || HAS_TRAIT(src, TRAIT_KNEESTINGER_IMMUNITY) || HAS_TRAIT(src, TRAIT_BOGWALKER))
		return TRUE
	return mob_size <= MOB_SIZE_TINY
