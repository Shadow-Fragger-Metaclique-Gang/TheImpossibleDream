/turf/open/floor/rogue/dirt
	parent_type = /turf/open/floor/rogue/soil
	name = "dirt"
	desc = "The dirt is pocked with the scars of countless wars."
	icon_state = "dirt"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/dirtland.wav'
	slowdown = 1
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "dirt"
	prettifyturf = TRUE
//	smoothing_flags = SMOOTH_EDGE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_DIRT
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_DIRT + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_SAND + SMOOTH_GROUP_FLOOR_STONE \
	+ SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_FLOOR_SNOW+  SMOOTH_GROUP_WALLS + SMOOTH_GROUP_FLOOR_DIRT_ROAD_SNOW
	winter_type = /turf/open/floor/rogue/dirt/winter
	track_prob = 10

/turf/open/floor/rogue/dirt/Initialize(mapload)
	. = ..()
	update_water()
	bury_truffles()


/turf/open/floor/rogue/dirt/ambush
	name = "dirt"
	desc = "The dirt is pocked with the scars of countless wars."
	icon_state = "dirt"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/dirtland.wav'
	slowdown = 1
	neighborlay = "dirtedge"
	muddy = FALSE
	bloodiness = 20
	dirt_amt = 3
	spread_chance = 8



/turf/open/floor/rogue/dirt/road
	name = "dirt"
	desc = "The dirt is pocked with the scars of countless steps."
	icon_state = "road"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_SAND
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/dirtland.wav'
	icon = 'icons/turf/roguefloor.dmi'
	neighborlay = "roadedge"
	prettifyturf = TRUE
	smoothing_flags = SMOOTH_EDGE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_DIRT_ROAD
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_SAND \
	+ SMOOTH_GROUP_FLOOR_STONE+ SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS
	winter_type = /turf/open/floor/rogue/dirt/road/winter
	slowdown = 0

/// Sprite and edge family match plain snow's exactly, to avoid a jagged seam between two spritesheets.
///
/// Left out of its own canSmoothWith (only dirt's list includes this type, not the reverse) so
/// its snowedge spills onto an adjacent indoor dirt tile instead of both sides drawing a border -
/// see verdantsmooth().
/turf/open/floor/rogue/dirt/winter
	name = "snow"
	desc = "A gentle blanket of snow."
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "snow"
	neighborlay = "snowedge"
	winter_type = null
	summer_type = /turf/open/floor/rogue/dirt
	snowy = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_DIRT_ROAD
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_LIQUID

/// Same reasoning as dirt/winter, for dirt/road - sprite/edge family is snowrough's instead.
/turf/open/floor/rogue/dirt/road/winter
	icon_state = "snowrough"
	neighborlay = "snowroughedge"
	winter_type = null
	summer_type = /turf/open/floor/rogue/dirt/road
	snowy = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_DIRT_ROAD + SMOOTH_GROUP_FLOOR_DIRT_ROAD_SNOW
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_STONE

/turf/open/floor/rogue/dirt/earth
	name = "earth"
	desc = "Dark earth packed hard around stones."
	icon = 'icons/turf/earth.dmi'
	icon_state = "earth"
	variant_state = "earth"
	variant_count = 5
	neighborlay = "earthbank"
	smoothing_flags = SMOOTH_EDGE | SMOOTH_EDGE_CORNER
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_DIRT
	smoothing_list = SMOOTH_GROUP_FLOOR_DIRT + SMOOTH_GROUP_FLOOR_DIRT_ROAD + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_SAND + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_NATURAL_STONE + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_DIRT_ROAD_SNOW + SMOOTH_GROUP_CLOSED + SMOOTH_GROUP_WALLS
	winter_type = null

/turf/open/floor/rogue/dirt/earth/bank
	name = "bank"
	desc = "A lip of stony earth at the water's edge."
	slowdown = 0
