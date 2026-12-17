/turf/open/floor/rogue
	desc = ""
	// verdantsmooth() only ever reads cardinal adjacency bits, so this skips calculate_adjacencies()
	// computing 4 unused diagonal ones - inherited by the whole grass/dirt/snow/cobble family.
	var/smooth_icon = null
	var/prettifyturf = FALSE
	icon = 'icons/turf/roguefloor.dmi'
	baseturfs = list(/turf/open/transparent/openspace)
	neighborlay = ""
	/// If set, SSseason ChangeTurf()s this into winter_type during Winter (sibling of water's
	/// freeze_type). A real type rather than an icon swap, since dirt carries per-instance state
	/// (mud, blood, a dig hole) a bare icon_state swap can't safely coexist with.
	var/winter_type
	/// The reverse of winter_type - set on the Winter form, pointing back to what it thaws to.
	var/summer_type
	/// If TRUE, right-clicking this turf with an empty hand scoops up a snowball instead of
	/// whatever type-specific thing (a dirtclod, nothing) it'd otherwise do. Set on plain snow and
	/// every Winter-form sibling turf - anything that currently reads as snow underfoot.
	var/snowy = FALSE

/turf/open/floor/rogue/break_tile()
	return //unbreakable

/turf/open/floor/rogue/burn_tile()
	return //unburnable

/turf/open/floor/rogue/Initialize(mapload)
	if(prettifyturf)
		dir = pick(NORTH, SOUTH, EAST, WEST)
	if(smooth_icon)
		icon = smooth_icon
	. = ..()
	if(winter_type || summer_type)
		GLOB.seasonal_icon_turfs |= src


/turf/open/floor/rogue/attack_right(mob/user)
	if(snowy)
		pick_up_snowball(user)
	return ..()

/// Shared by every snowy turf (see the `snowy` var) - gives the user a snowball, same as scooping
/// up a handful of snow anywhere else. Type-specific attack_right() overrides that also need their
/// own (non-snowy) behavior call this directly rather than relying on the default above.
/turf/open/floor/rogue/proc/pick_up_snowball(mob/user)
	if(!isliving(user))
		return
	var/mob/living/L = user
	if(L.stat != CONSCIOUS)
		return
	var/obj/item/I = new /obj/item/natural/snowball(src)
	if(L.put_in_active_hand(I))
		L.visible_message(span_warning("[L] picks up some snow."))
	else
		qdel(I)

// Harmless no-op if never tracked - keeps SSseason's lists from going stale regardless of type.
/turf/open/floor/rogue/Destroy()
	GLOB.seasonal_grass_turfs -= src
	GLOB.seasonal_water_turfs -= src
	GLOB.seasonal_icon_turfs -= src
	return ..()


/turf/open/floor/rogue/AzureSand
	name = "sand"
	desc = "Warm sand that, sadly, has been mixed with dirt."
	icon_state = "grimshart"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_SAND
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/grassland.wav'
	slowdown = 0
	//smooth = SMOOTH_TRUE
	//canSmoothWith = list(/turf/open/floor/rogue/AzureSand,)
	neighborlay = "grimshartedge"
	smoothing_flags = SMOOTH_EDGE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_SAND
	smoothing_list = SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_SAND +SMOOTH_GROUP_FLOOR_SNOW


/turf/open/floor/rogue/sand
	name = "sand"
	desc = "Fine grains shift and hiss softly beneath your step."
	icon = 'icons/turf/sand.dmi'
	icon_state = "sand"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_SAND
	barefootstep = FOOTSTEP_SAND
	clawfootstep = FOOTSTEP_SAND
	heavyfootstep = FOOTSTEP_SAND
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/dirtland.wav'
	baseturfs = /turf/open/floor/rogue/sand
	slowdown = 0
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_SAND



/turf/open/floor/rogue/sand/Initialize(mapload)
	. = ..()
	if(prob(15))
		icon_state = "sand[rand(1,4)]"


/turf/open/floor/rogue/greenstone
	icon_state = "greenstone"
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'
	icon = 'icons/turf/greenstone.dmi'

/turf/open/floor/rogue/greenstone/runed
	icon_state = "greenstoneruned"

/turf/open/floor/rogue/greenstone/glyph1
	icon_state = "glyph1"

/turf/open/floor/rogue/greenstone/glyph2
	icon_state = "glyph2"

/turf/open/floor/rogue/greenstone/glyph3
	icon_state = "glyph3"

/turf/open/floor/rogue/greenstone/glyph4
	icon_state = "glyph4"

/turf/open/floor/rogue/greenstone/glyph5
	icon_state = "glyph5"

/turf/open/floor/rogue/greenstone/glyph6
	icon_state = "glyph6"

/turf/open/floor/rogue/hexstone
	icon_state = "hexstone"
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS


/obj/effect/decal/mossy
	name = "mossy brick floor"
	desc = "dirt and moss have crept between the gaps of this stone-brick flooring."
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "mossyedge"
	mouse_opacity = 0
	// Reuses cobble's plain snowcobbleedge (no dedicated snow-mossy sprite) - "snowcobbleedge"
	// not "snowcobblestone_edges" since this decal is a single directional sprite, unlike
	// /obj/effect/decal/cobble/mossy below.
	winter_icon_state = "snowcobbleedge"

/obj/effect/decal/cobble/mossy
	name = "mossy brick floor"
	desc = "Dirt and moss have crept between the gaps of this stone-brick flooring. Rather fitting for an outdoor garden; not so much for a home."
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "mossystone_edges"
	mouse_opacity = 0
	winter_icon_state = "snowcobblestone_edges"

/obj/effect/decal/edge
	name = "stone edge"
	desc = "A piece of stone used to border city roads."
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "border"
	mouse_opacity = 0
	blocks_neighborlays = TRUE

/obj/effect/decal/edge_corner
	name = "stone edge corner"
	desc = "A piece of stone used to border city roads."
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "border_corner"
	mouse_opacity = 0
	blocks_neighborlays = TRUE

/obj/effect/decal/edge_corner/Initialize(mapload) //split this into its component parts.
	. = ..()
	var/obj/effect/decal/edge/e1 = new(loc)
	e1.dir = dir
	e1.color = color
	var/obj/effect/decal/edge/e3 = new(loc)
	e3.dir = turn(dir, -90)
	e3.color = color
	var/obj/effect/decal/edge/e2 = new(loc)
	e2.dir = turn(dir, -45)
	e2.color = color //need this order or else it goes on the bodttombottom.
	return INITIALIZE_HINT_QDEL



/obj/effect/decal/cobbleedge
	name = "old cobble path"
	desc = "Erosion and time have worn this path to half-scattered rocks slowly sinking back into the earth."
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "cobblestone_edges"
	mouse_opacity = 0
	winter_icon_state = "snowcobblestone_edges"

/obj/effect/decal/carpet
	name = "exotic rug"
	desc = "Dazzling symmetrical patterns flow with an old culture's style."
	pixel_w = -16
	pixel_z = -17
	icon = 'icons/roguetown/misc/64x64.dmi'
	icon_state = "kover"

/obj/effect/decal/carpet/kover_darkred
	name = "rustic red rug"
	desc = "Dazzling symmetrical patterns flow with an old culture's style."
	icon = 'icons/roguetown/misc/64x64.dmi'
	icon_state = "kover_darkred"

/obj/effect/decal/carpet/kover_purple
	name = "rustic purple rug"
	desc = "Dazzling symmetrical patterns flow with an old culture's style."
	icon = 'icons/roguetown/misc/64x64.dmi'
	icon_state = "kover_purple"

/obj/effect/decal/carpet/kover_black
	name = "rustic black carpet"
	desc = "Dazzling symmetrical patterns flow with an old culture's style."
	icon = 'icons/roguetown/misc/64x64.dmi'
	icon_state = "kover_black"

/obj/effect/decal/carpet/square
	name = "green carpet"
	desc = "Soft green carpeting that reminds you of grassy meadows."
	pixel_w = -16
	pixel_z = -16
	icon = 'icons/roguetown/misc/64x64.dmi'
	icon_state = "greencarpet"

/obj/effect/decal/carpet/square/black
	name = "black carpet"
	desc = "As black as the night sky during a storm."
	icon = 'icons/roguetown/misc/64x64.dmi'
	icon_state = "blackcarpet"

/obj/structure/giantfur
	name = "giant fur"
	desc = "Pelt of some gigantic animal, made into a mat."
	icon = 'icons/roguetown/misc/96x96.dmi'
	icon_state = "fur"
	density = FALSE
	anchored = TRUE

/obj/structure/giantfur/small // the irony
	name = "fur pelt"
	desc = "Pelt of a young animal, made into a mat."
	icon_state = "fur_alt"

/turf/open/floor/rogue/metal
	icon_state = "plating1"
	desc = "Covered in the tell-tale nicks of thousands of hammer-blows, this metal flooring clangs beneath your feet with every step."
	landsound = 'sound/foley/jumpland/metalland.wav'
	footstep = FOOTSTEP_PLATING
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	footstepstealth = TRUE
	prettifyturf = TRUE
/turf/open/floor/rogue/metal/barograte
	icon_state = "barograte"
/turf/open/floor/rogue/metal/barograte/open
	icon_state = "barograteopen"





//Track probs, sort these later.
//
//Base probabilities to leave a track.

/turf/open/floor/rogue/grass
	track_prob = 10

/turf/open/floor/rogue/snow
	track_prob = 20

/turf/open/floor/rogue/snow/patchy
	track_prob = 10

/turf/open/floor/rogue/AzureSand
	track_prob = 20


/turf/open/floor/carpet
	track_prob = 10

/turf/open/floor/rogue/twig
	track_prob = 5

/turf/open/floor/rogue/wood
	track_prob = 5

/turf/open/floor/rogue/wood/turned
	track_prob = 5

/turf/open/floor/rogue/wood/ruined
	track_prob = 5



/turf/open/floor/rogue/stone/concrete
	track_prob = 1

/turf/open/floor/rogue/rooftop
	track_prob = 10

/turf/open/floor/rogue/stone/cobble
	track_prob = 3

/turf/open/floor/rogue/stone/cobble/mossy
	track_prob = 10

/turf/open/floor/rogue/stone/blocks
	track_prob = 3

/turf/open/floor/rogue/tile/bath
	track_prob = 0

/turf/open/floor/rogue/tile
	track_prob = 0

/turf/open/floor/rogue/hexstone
	track_prob = 10

/turf/open/floor/rogue/stone/herringbone
	track_prob = 10

/turf/open/floor/rogue/stone/churchmarble
	track_prob = 5

/turf/open/floor/rogue/church
	track_prob = 5

/turf/open/floor/rogue/churchrough
	track_prob = 10

/turf/open/floor/rogue/churchbrick
	track_prob = 5

/turf/open/floor/rogue/cobblerock
	track_prob = 10

/turf/open/floor/rogue/naturalstone
	track_prob = 10
