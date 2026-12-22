
/turf/open/floor/rogue/rooftop
	name = "roof"
	desc = "Overlapping wooden shingles protect the building and its inhabitants from the rain."
	icon_state = "roof-arw"
	footstep = FOOTSTEP_WOOD
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_WOOD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	track_prob = 10
/turf/open/floor/rogue/rooftop/north
	dir = 1
/turf/open/floor/rogue/rooftop/east
	dir = 4
/turf/open/floor/rogue/rooftop/west
	dir = 8
/turf/open/floor/rogue/rooftop/Initialize(mapload)
	. = ..()
	icon_state = "roof"
/turf/open/floor/rogue/rooftop/green
	icon_state = "roofg-arw"
/turf/open/floor/rogue/rooftop/green/Initialize(mapload)
	. = ..()
	icon_state = "roofg"
/turf/open/floor/rogue/rooftop/green/north
	dir = 1
/turf/open/floor/rogue/rooftop/green/east
	dir = 4
/turf/open/floor/rogue/rooftop/green/west
	dir = 8
/turf/open/floor/rogue/rooftop/green/corner1
	icon_state = "roofgc1-arw"
/turf/open/floor/rogue/rooftop/green/corner1/Initialize(mapload)
	. = ..()
	icon_state = "roofgc1"
/turf/open/floor/rogue/rooftop/green/corner1/dirone
	dir = 1
/turf/open/floor/rogue/rooftop/green/corner1/dirfour
	dir = 4
/turf/open/floor/rogue/rooftop/green/corner1/direight
	dir = 8
/turf/open/floor/rogue/rooftop/green/corner1/dirfive
	dir = 5
/turf/open/floor/rogue/rooftop/green/corner1/dirnine
	dir = 9
/turf/open/floor/rogue/rooftop/green/corner1/dirsix
	dir = 6
/turf/open/floor/rogue/rooftop/green/corner1/dirten
	dir = 10
