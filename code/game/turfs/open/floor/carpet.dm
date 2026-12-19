/turf/open/floor/carpet
	name = "carpet"
	desc = "Plush fabric softens your step. Did you remember to wipe your shoes?"
	icon = 'icons/turf/floors.dmi'
	icon_state = "carpet"
	broken_states = list("damaged")

	flags_1 = NONE
	bullet_bounce_sound = null
	footstep = FOOTSTEP_CARPET
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	clawfootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/carpetland.wav'
	spread_chance = 15
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_CARPET
	smoothing_list = SMOOTH_GROUP_FLOOR_CARPET
	track_prob = 10
/turf/open/floor/carpet/examine(mob/user)
	. = ..()
//	. += "<span class='notice'>There's a <b>small crack</b> on the edge of it.</span>"

/turf/open/floor/carpet/Initialize(mapload)
	. = ..()
	update_icon()

/turf/open/floor/carpet/update_icon()
	if(!..())
		return FALSE
	if(smoothing_flags & SMOOTH_BITMASK)
		QUEUE_SMOOTH(src)

/turf/open/floor/carpet/purple
	icon = 'icons/turf/smooth/floors/carpet_purple.dmi'
	icon_state = MAP_SWITCH("carpet", "carpet-0")
	smoothing_flags = SMOOTH_BITMASK

/turf/open/floor/carpet/inn
	icon = 'icons/turf/floors/inn.dmi'

/turf/open/floor/carpet/stellar
	icon = 'icons/turf/smooth/floors/carpet_stellar.dmi'
	icon_state = MAP_SWITCH("carpet", "carpet-0")
	smoothing_flags = SMOOTH_BITMASK

/turf/open/floor/carpet/red
	icon = 'icons/turf/smooth/floors/carpet_red.dmi'
	icon_state = MAP_SWITCH("carpet", "carpet-0")
	smoothing_flags = SMOOTH_BITMASK

/turf/open/floor/carpet/royalblack
	icon = 'icons/turf/smooth/floors/carpet_royalblack.dmi'
	icon_state = MAP_SWITCH("carpet", "carpet-0")
	smoothing_flags = SMOOTH_BITMASK


/turf/open/floor/carpet/break_tile()
	broken = TRUE
	update_icon()

/turf/open/floor/carpet/burn_tile()
	burnt = TRUE
	update_icon()

/turf/open/floor/carpet/get_smooth_underlay_icon(mutable_appearance/underlay_appearance, turf/asking_turf, adjacency_dir)
	return FALSE

/turf/open/floor/rogue/carpet
	icon_state = "carpet"
	desc = "Plush fabric softens your step. Did you remember to wipe your shoes?"
	landsound = 'sound/foley/jumpland/carpetland.wav'
	footstep = FOOTSTEP_CARPET
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	clawfootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY

	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_CARPET

/turf/open/floor/rogue/carpet/lord
	icon_state = ""

/turf/open/floor/rogue/carpet/lord/Initialize(mapload)
	. = ..()
	if(GLOB.lordprimary)
		lordcolor(GLOB.lordprimary,GLOB.lordsecondary)
	GLOB.lordcolor += src

/turf/open/floor/rogue/carpet/lord/Destroy()
	GLOB.lordcolor -= src
	return ..()

/turf/open/floor/rogue/carpet/lord/lordcolor(primary,secondary)
	if(!primary || !secondary)
		return
	var/mutable_appearance/M = mutable_appearance(icon, "[icon_state]_primary", -(layer+0.1))
	M.color = primary
	add_overlay(M)

/turf/open/floor/rogue/carpet/lord/center
	icon_state = "carpet_c"

/turf/open/floor/rogue/carpet/lord/center/Initialize(mapload)
	dir = pick(GLOB.cardinals)
	..()

/turf/open/floor/rogue/carpet/lord/left
	icon_state = "carpet_l"

/turf/open/floor/rogue/carpet/lord/right
	icon_state = "carpet_r"
