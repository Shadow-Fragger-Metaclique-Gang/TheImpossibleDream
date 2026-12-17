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
