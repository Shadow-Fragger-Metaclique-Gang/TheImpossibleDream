/turf/open/floor/rogue/wood
	worked = TRUE
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "boards"
	footstep = FOOTSTEP_WOOD
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_WOOD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/woodland.wav'
	icon = 'icons/turf/roguefloor_new.dmi'
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_WOOD
	smoothing_list = SMOOTH_GROUP_FLOOR_WOOD
	track_prob = 5

/turf/open/floor/rogue/wood/worn
	icon_state = "boards-worn"

/turf/open/floor/rogue/wood/nosmooth
	name = "wooden floorboards"
	desc = "Polished wooden floorboards scuffed by scratches and a persistent layer of grime."
	icon_state = "boards-dark"


/turf/open/floor/rogue/wood/turned
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "boards-sideways"
	neighborlay = "boards-sideways-trim"
	prettifyturf = TRUE
	smoothing_flags = SMOOTH_EDGE | SMOOTH_EDGE_CORNER
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_WOOD
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS + SMOOTH_GROUP_FLOOR_CARPET

/turf/open/floor/rogue/wood/diagonal
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "boards-diagonal"
	neighborlay = "boards-diagonal-trim"
	prettifyturf = TRUE
	smoothing_flags = SMOOTH_EDGE | SMOOTH_EDGE_CORNER
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_WOOD
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS + SMOOTH_GROUP_FLOOR_CARPET

/turf/open/floor/rogue/wood/turned/nosmooth
	name = "hardwood floorboards"
	desc = "Tiny interlocking wooden floorboards. Very fancy!"
	icon_state = "boards-small"
	smoothing_flags = null

/turf/open/floor/rogue/wood/aged
	name = "aged floorboards"
	desc = "Wooden boards worn mostly smooth through ages of neglect."
	icon_state = "boards-aged"
	smoothing_flags = null

/turf/open/floor/rogue/wood/herringbone
	footstep = FOOTSTEP_WOOD
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_WOOD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/woodland.wav'
	icon_state = "boards-herringbone"


//Ruined subtypes
/turf/open/floor/rogue/wood/ruined
	name = "wooden floorboards"
	desc = "Interlocking wooden floorboards scratched with thousands of steps."
	footstep = FOOTSTEP_WOOD
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_WOOD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/woodland.wav'
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "boards-worn"
	neighborlay = "dirtedge"
	prettifyturf = TRUE
	smoothing_flags = SMOOTH_EDGE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_WOOD
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_MINERAL_WALLS + SMOOTH_GROUP_FLOOR_CARPET + SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS

/turf/open/floor/rogue/wood/ruined/turned
	icon_state = "boards-sideways-ruined"
	name = "wooden floorboards"
	desc = "Interlocking wooden floorboards scratched with thousands of steps."

/turf/open/floor/rogue/wood/ruined/spiral
	icon_state = "boards-diagonal-ruined"
	name = "wooden floorboards"
	desc = "Interlocking wooden floorboards."
	neighborlay = "boards-diagonal-trim"
	smoothing_flags = SMOOTH_EDGE | SMOOTH_EDGE_CORNER

/turf/open/floor/rogue/wood/ruined/chevron //I don't have a sprite for this.
	icon_state = "boards-chevron"
	name = "floorboards"
	desc = "Interlocking wooden floorboards."

/turf/open/floor/rogue/wood/ruined/platform
	demolition_only = TRUE
	worked = FALSE
	name = "platform"
	desc = "A destructible platform."
	damage_deflection = 8
	break_sound = 'sound/combat/hits/onwood/destroywalldoor.ogg'
	attacked_sound = list('sound/combat/hits/onwood/woodimpact (1).ogg','sound/combat/hits/onwood/woodimpact (2).ogg')


/turf/open/floor/rogue/wood/ruined/platform/turf_destruction(damage_flag)
	. = ..()
	ScrapeAway(flags = CHANGETURF_INHERIT_AIR)

/turf/open/floor/rogue/wood/ruined/herringbone
	name = "wooden herringbone flooring"
	desc = "Thin planks of wood carefully arranged in a rather pleasing pattern."

	landsound = 'sound/foley/jumpland/woodland.wav'
	icon_state = "boards-herringbone-ruined"

/turf/open/floor/rogue/wood/ruined/neglected
	name = "boards-neglected"
	desc = "These planks are peeling apart!"

	landsound = 'sound/foley/jumpland/woodland.wav'
	icon_state = "boards-neglected"








