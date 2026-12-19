/turf/proc/nav_cell_code()
	var/code = 0
	if(density)
		code |= NAV_CELL_TURF_DENSE
		if(opacity)
			code |= NAV_CELL_LOS_HARD
	if(opacity)
		code |= NAV_CELL_LOS_SOFT
	if(isopenspace(src))
		code |= NAV_CELL_OPENSPACE
	var/rank = istype(src, /turf/open/lava) ? 5 : 0
	for(var/atom/movable/thing as anything in contents)
		if(thing.opacity)
			code |= NAV_CELL_LOS_SOFT
			if(thing.density)
				code |= NAV_CELL_LOS_HARD
		if(rank < 5 && isobj(thing))
			var/obj/blocker = thing
			rank = max(rank, blocker.nav_obstacle_rank())
	switch(rank)
		if(5)
			code |= NAV_CLASS_UNSAFE
		if(4)
			code |= NAV_CLASS_DENSE_OBJ
		if(3)
			code |= NAV_CLASS_DOOR_LOCKED
		if(2)
			code |= NAV_CLASS_DOOR
		if(1)
			code |= NAV_CLASS_CLIMB
	return code

/turf/proc/nav_stair_links()
	var/obj/structure/stairs/stair = locate() in src
	var/turf/up = stair?.get_target_loc(stair.dir)
	var/turf/down = stair?.get_target_loc(REVERSE_DIR(stair.dir))
	return list(x, y, z, up?.x || 0, up?.y || 0, up?.z || 0, down?.x || 0, down?.y || 0, down?.z || 0)

/obj/proc/nav_obstacle_rank()
	if(!density)
		return 0
	return 4

/obj/structure/nav_obstacle_rank()
	if(!density)
		return 0
	return climbable ? 1 : 4

/obj/machinery/nav_obstacle_rank()
	if(!density)
		return 0
	return climbable ? 1 : 4

/obj/machinery/light/rogue/nav_obstacle_rank()
	if(on && crossfire)
		return 5
	return ..()

/obj/structure/glowshroom/nav_obstacle_rank()
	return 5

/obj/structure/plasticflaps/nav_obstacle_rank()
	return 5

/obj/structure/flora/roguegrass/bush/nav_obstacle_rank()
	if(occupied)
		return 5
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
	return density ? 2 : 0

/obj/structure/mineral_door/nav_obstacle_rank()
	if(!density)
		return 0
	if(!anchored)
		return 4
	return locked ? 3 : 2

/mob/living/proc/nav_path_profile()
	var/profile = NAV_PROFILE_CARDINAL
	if(HAS_TRAIT(src, TRAIT_BASHDOORS))
		profile |= NAV_PROFILE_PROVOKED | (255 << NAV_PROFILE_STRENGTH_SHIFT)
	else if(!ishuman(src))
		profile |= NAV_PROFILE_NO_DOORS
	if(ai_root?.short_sighted)
		profile |= NAV_PROFILE_SHORT_SIGHTED
		if(!ai_root.target || ai_root.order)
			profile |= NAV_PROFILE_SEEKS_WAY_IN
	return profile

/mob/living/proc/nav_has_relaxed_passage()
	if(pass_flags & (PASSTABLE | PASSGRILLE | PASSMOB))
		return TRUE
	if(movement_type & (FLYING | FLOATING))
		return TRUE
	if(HAS_TRAIT(src, TRAIT_NOFIRE) || HAS_TRAIT(src, TRAIT_KNEESTINGER_IMMUNITY) || HAS_TRAIT(src, TRAIT_BOGWALKER))
		return TRUE
	return mob_size <= MOB_SIZE_TINY
