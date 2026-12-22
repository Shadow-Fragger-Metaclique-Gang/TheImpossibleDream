
/turf/open/floor/rogue/blocks
	worked = TRUE
	max_integrity = 800
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "stone-grid3"
	name = "stone flooring"
	desc = "These rough stone slabs have been arranged in a neat grid for a rustic yet tidy charm."
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS+ SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS
	track_prob = 3
/turf/open/floor/rogue/blocks/flipped
	dir = 8

/turf/open/floor/rogue/blocks/stonered
	icon_state = "stoneredlarge"
	icon = 'icons/turf/roguefloor.dmi'
	name = "large red tiles"
	desc = "Large red earthen tiles carefully set in a pleasantly symmetrical pattern."
/turf/open/floor/rogue/blocks/stonered/tiny
	icon_state = "stoneredtiny"
	icon = 'icons/turf/roguefloor.dmi'
	name = "square red tiles"
	desc = "Small square earthen tiles carefully arranged in a somewhat plain pattern."

/turf/open/floor/rogue/blocks/green
	icon_state = "stone-grid2"

/turf/open/floor/rogue/blocks/bluestone
	icon_state = "bluestone2"
	icon = 'icons/turf/roguefloor.dmi'

/turf/open/floor/rogue/blocks/newstone
	icon_state = "newstone2"
	icon = 'icons/turf/roguefloor.dmi'

/turf/open/floor/rogue/blocks/newstone/alt
	icon_state = "bluestone"
	icon = 'icons/turf/roguefloor.dmi'

/turf/open/floor/rogue/blocks/paving
	icon_state = "stone-paver"
	icon = 'icons/turf/roguefloor_new.dmi'
/turf/open/floor/rogue/blocks/paving/vert
	icon_state = "stone-paver-t"
	icon = 'icons/turf/roguefloor_new.dmi'


/turf/open/floor/rogue/blocks/swirl
	icon_state = "stone-swirl"
/turf/open/floor/rogue/blocks/diagonal
	icon_state = "stone-diagonal"
/turf/open/floor/rogue/blocks/diagonal2
	icon_state = "stone-diagonal-2"
/turf/open/floor/rogue/blocks/ornate
	icon_state = "stone-ornate"
/turf/open/floor/rogue/blocks/rows
	icon_state = "stone-rows"
/turf/open/floor/rogue/blocks/platform
	demolition_only = TRUE
	worked = FALSE
	icon = 'icons/turf/roguefloor.dmi'
	name = "platform"
	desc = "A destructible platform."
	damage_deflection = 10
	max_integrity = 800
	break_sound = 'sound/combat/hits/onstone/stonedeath.ogg'
	attacked_sound = list('sound/combat/hits/onstone/wallhit.ogg', 'sound/combat/hits/onstone/wallhit2.ogg', 'sound/combat/hits/onstone/wallhit3.ogg')

/turf/open/floor/rogue/blocks/platform/turf_destruction(damage_flag)
	. = ..()
	ScrapeAway(flags = CHANGETURF_INHERIT_AIR)
