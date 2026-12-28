/turf/ChangeTurf(path, list/new_baseturfs, flags)
	. = ..()
	nav_mark_dirty(.)

/turf/open/floor/rogue/wear_surface(path)
	. = ..()
	var/turf/look = path
	map_tint = initial(look.map_tint)
	nav_mark_dirty(src)

/atom/set_opacity(new_opacity)
	. = ..()
	nav_mark_dirty(get_turf(src))

/obj/structure/Initialize(mapload)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/Destroy()
	var/turf/old_turf = get_turf(src)
	. = ..()
	nav_mark_dirty(old_turf)

/obj/structure/Moved(atom/OldLoc, Dir, Forced = FALSE)
	. = ..()
	nav_mark_dirty(OldLoc)
	nav_mark_dirty(loc)

/obj/structure/stairs/Initialize(mapload)
	. = ..()
	if(isturf(loc))
		SSnav.stair_turfs[loc] = TRUE

/obj/structure/stairs/Moved(atom/OldLoc, Dir, Forced = FALSE)
	. = ..()
	if(isturf(loc))
		SSnav.stair_turfs[loc] = TRUE

/obj/machinery/Initialize(mapload)
	. = ..()
	nav_mark_dirty(loc)

/obj/machinery/Destroy()
	var/turf/old_turf = get_turf(src)
	. = ..()
	nav_mark_dirty(old_turf)

/obj/item/roguemachine/navigator/horde/Initialize(mapload)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/set_climbable(new_climbable)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/mineral_door/Open(silent = FALSE)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/mineral_door/Close(silent = FALSE, autobump = FALSE)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/mineral_door/force_open()
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/mineral_door/force_closed()
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/mineral_door/lock_toggle(mob/user)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/mineral_door/trykeylock(obj/item/I, mob/user, autobump = FALSE)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/mineral_door/trypicklock(obj/item/I, mob/user)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/mineral_door/repairdoor(obj/item/I, mob/user)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/mineral_door/obj_break(damage_flag, silent)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/closet/open(mob/living/user)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/closet/close(mob/living/user)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/roguetent/open_up(mob/user)
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/roguetent/close_up(mob/user)
	. = ..()
	nav_mark_dirty(loc)

/obj/machinery/light/rogue/extinguish()
	. = ..()
	nav_mark_dirty(loc)

/obj/machinery/light/rogue/burn_out()
	. = ..()
	nav_mark_dirty(loc)

/obj/machinery/light/rogue/on_ignited()
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/fence/update_cut_status()
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/fence/door/update_door_status()
	. = ..()
	nav_mark_dirty(loc)

/obj/structure/bars/passage/redstone_triggered()
	. = ..()
	nav_mark_dirty(loc)
