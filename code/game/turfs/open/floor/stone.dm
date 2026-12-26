/turf/open/floor/rogue/stone
	worked = TRUE
	max_integrity = 800
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'

/turf/open/floor/rogue/stone/cobblerock
	substrate = /turf/open/floor/rogue/stone/cobblerock
	icon_state = "cobblerock"
	name = "cobbled rock path"
	desc = "A crude path of lumpy rocks that allows feet and cart wheels alike to escape the treacherous mud."
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "cobblerock"
	neighborlay = "cobblerock-trim"
	winter_type = /turf/open/floor/rogue/stone/cobblerock/winter
	smoothing_flags = SMOOTH_EDGE
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_SAND +SMOOTH_GROUP_FLOOR_WOOD+ SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS + SMOOTH_GROUP_FLOOR_CARPET

/turf/open/floor/rogue/stone/cobblerock/winter
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "snowcobblerock"
	neighborlay = "snowcobblerockedge"
	winter_type = null
	summer_type = /turf/open/floor/rogue/stone/cobblerock
	snowy = TRUE

/turf/open/floor/rogue/stone/cobble
	substrate = /turf/open/floor/rogue/stone/cobble
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "stone-small"
	name = "cobblestone"
	desc = "Stone bricks carefully inlaid upon the ground for a more refined and resilient path."
	layer = MID_TURF_LAYER


	neighborlay = "stone-small-trim"
	smoothing_flags = SMOOTH_EDGE | SMOOTH_EDGE_CORNER
	winter_type = /turf/open/floor/rogue/stone/cobble/winter
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_SAND + SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS + SMOOTH_GROUP_FLOOR_CARPET
	prettifyturf = TRUE
	track_prob = 3
/// Same subtype-not-icon-swap approach as dirt/winter, kept for one shared SSseason code path.
/turf/open/floor/rogue/stone/cobble/winter
	icon = 'icons/turf/roguefloor.dmi'
	neighborlay = "snowcobbleedge"
	winter_type = null
	summer_type = /turf/open/floor/rogue/stone/cobble
	snowy = TRUE
	prettifyturf = FALSE
	variant_state = "snowcobblestone"
	variant_count = 3

/turf/open/floor/rogue/stone/cobble/mossy
	icon = 'icons/turf/roguefloor.dmi'
	name = "mossy cobblestone"
	desc = "Dirt and moss have crept between the gaps of this stone-brick flooring."
	icon_state = "mossystone1"


	neighborlay = "mossystone_edges"
	winter_type = /turf/open/floor/rogue/stone/cobble/mossy/winter
	variant_state = "mossystone"
	variant_count = 3

/// No dedicated "snow-mossy" sprite exists yet, so this reuses plain cobble's snowcobblestone
/// family rather than leaving mossy cobblestone with no Winter look at all.
/turf/open/floor/rogue/stone/cobble/mossy/winter
	neighborlay = "snowcobbleedge"
	winter_type = null
	summer_type = /turf/open/floor/rogue/stone/cobble/mossy
	snowy = TRUE
	variant_state = "snowcobblestone"


/turf/open/floor/rogue/stone/concrete
	icon_state = "concretefloor1"
	name = "slab flooring"
	desc = "Solid stone slabs have been carefully carved and laid to rest with nary a hair's breadth between them."


	prettifyturf = TRUE
	track_prob = 1
/turf/open/floor/rogue/stone/concrete/Initialize(mapload)
	. = ..()
	icon_state = "concretefloor[rand(1,2)]"
/turf/open/floor/rogue/stone/concrete/bronze
	color = "#ff9100"

//Masoned Stone floor.

/turf/open/floor/rogue/stone/masoned
	name = "masoned stone floor"
	desc = "A finely dressed floor of flat, almost gleaming stone. Scratch this and perish."
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "stone-masoned"
	neighborlay = "stone-masoned-trim"
	winter_type = /turf/open/floor/rogue/stone/masoned/winter
	smoothing_flags = SMOOTH_EDGE | SMOOTH_EDGE_CORNER
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_SAND +SMOOTH_GROUP_FLOOR_WOOD+ SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS + SMOOTH_GROUP_FLOOR_CARPET
/turf/open/floor/rogue/stone/masoned/winter
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "snow"
	neighborlay = "snowedge"
	winter_type = null
	summer_type = /turf/open/floor/rogue/stone/masoned
	snowy = TRUE
	prettifyturf = FALSE

//big stone road
/turf/open/floor/rogue/stone/road
	name = "paved stone road"
	desc = "This road has been made of large, nigh cyclopean pavings, and can stand just about any abuse you give it."
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "stone-bigroad"
	neighborlay = null
	winter_type = /turf/open/floor/rogue/stone/road/winter
	smoothing_flags = null
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_SAND +SMOOTH_GROUP_FLOOR_WOOD+ SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS + SMOOTH_GROUP_FLOOR_CARPET
/turf/open/floor/rogue/stone/road/winter
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "snow"
	neighborlay = "snowedge"
	smoothing_flags = SMOOTH_EDGE
	winter_type = null
	summer_type = /turf/open/floor/rogue/stone/road
	snowy = TRUE
	prettifyturf = FALSE

//stone brick road
/turf/open/floor/rogue/stone/brick
	name = "stone brick floor"
	desc = "Some rough flagstones, nothing too special."
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "stone-brick"
	neighborlay = "stone-brick-trim"
	winter_type = /turf/open/floor/rogue/stone/brick/winter
	smoothing_flags = null
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_SAND +SMOOTH_GROUP_FLOOR_WOOD+ SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS + SMOOTH_GROUP_FLOOR_CARPET
/turf/open/floor/rogue/stone/brick/winter
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "snow"
	neighborlay = "snowedge"
	smoothing_flags = SMOOTH_EDGE
	winter_type = null
	summer_type = /turf/open/floor/rogue/stone/brick
	snowy = TRUE
	prettifyturf = FALSE




//Church floors

/turf/open/floor/rogue/stone/churchmarble
	icon_state = "church_marble"
	name = "marble flooring"
	desc = "Polished marble tiling clacks softly with every footstep. A prized material for vaunted halls."
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS
	track_prob = 5

/turf/open/floor/rogue/stone/church
	icon_state = "church"
	name = "polished tile floor"
	desc = "Glazed tiling that has withstood the decades with barely a scratch despite the steady accumulation of dirt and grime."
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS

/turf/open/floor/rogue/stone/churchbrick
	icon_state = "church_brick"

	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS
	track_prob = 5

/turf/open/floor/rogue/stone/churchrough
	icon_state = "church_rough"

	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS


/turf/open/floor/rogue/stone/herringbone
	icon_state = "herringbone"
	name = "stone herringbone flooring"
	desc = "These stone bricks have been carefully arranged in a rather pleasing pattern."
	neighborlay = "herringedge"
	smoothing_flags = null
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS


/turf/open/floor/rogue/stone/green
	icon_state = "greenstone"
	icon = 'icons/turf/greenstone.dmi'
/turf/open/floor/rogue/stone/green/runed
	icon_state = "greenstoneruned"
/turf/open/floor/rogue/stone/green/glyph1
	icon_state = "glyph1"
/turf/open/floor/rogue/stone/green/glyph2
	icon_state = "glyph2"
/turf/open/floor/rogue/stone/green/glyph3
	icon_state = "glyph3"
/turf/open/floor/rogue/stone/green/glyph4
	icon_state = "glyph4"
/turf/open/floor/rogue/stone/green/glyph5
	icon_state = "glyph5"
/turf/open/floor/rogue/stone/green/glyph6
	icon_state = "glyph6"

/turf/open/floor/rogue/stone/hexstone
	icon_state = "hexstone"
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS

/turf/open/floor/rogue/stone/naturalstone
	worked = FALSE
	max_integrity = 500
	landsound = 'sound/foley/jumpland/grassland.wav'
	name = "rough stone ground"
	desc = "Rough stone that's been exposed to the air either through erosion or the swing of a pickaxe. A few patchy lichens eke out a living between the cracks."
	icon_state = "digstone"
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR +  SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS

