/turf/open/floor/rogue
	desc = ""
	// verdantsmooth() only ever reads cardinal adjacency bits, so this skips calculate_adjacencies()
	// computing 4 unused diagonal ones - inherited by the whole grass/dirt/snow/cobble family.
	var/smooth_icon = null
	var/prettifyturf = FALSE
	icon = 'icons/turf/roguefloor.dmi'
	baseturfs = list(/turf/open/transparent/openspace)
	neighborlay = ""
	var/winter_type
	/// The reverse of winter_type - set on the Winter form, pointing back to what it thaws to.
	var/summer_type
	/// If TRUE, right-clicking this turf with an empty hand scoops up a snowball instead of
	/// whatever type-specific thing (a dirtclod, nothing) it'd otherwise do. Set on plain snow and
	/// every Winter-form sibling turf - anything that currently reads as snow underfoot.
	var/snowy = FALSE
	var/substrate
	var/variant_state
	var/variant_count = 0
	var/variant_chance = 100
	var/demolition_only = FALSE
	var/worked = FALSE

/turf/open/floor/rogue/break_tile()
	return //unbreakable

/turf/open/floor/rogue/burn_tile()
	return //unburnable

/turf/open/floor/rogue/Initialize(mapload)
	if(prettifyturf)
		dir = pick(NORTH, SOUTH, EAST, WEST)
	if(smooth_icon)
		icon = smooth_icon
	roll_variant()
	. = ..()
	if(winter_type || summer_type)
		GLOB.seasonal_icon_turfs |= src

/turf/open/floor/rogue/proc/roll_variant()
	if(variant_count && prob(variant_chance))
		icon_state = "[variant_state][rand(1, variant_count)]"

/turf/open/floor/rogue/ChangeTurf(path, list/new_baseturfs, flags)
	if((flags_1 & INITIALIZED_1) && !GLOB.use_preloader && !(flags & (CHANGETURF_SKIP | CHANGETURF_FORCEOP)) && can_resurface(path))
		set_surface(path)
		if(new_baseturfs)
			baseturfs = baseturfs_string_list(new_baseturfs, src)
		return src
	return ..()

/turf/open/floor/rogue/proc/can_resurface(path)
	if(!substrate || !ispath(path, /turf/open/floor/rogue))
		return FALSE
	var/turf/open/floor/rogue/look = path
	return initial(look.substrate) == substrate

/turf/open/floor/rogue/proc/set_surface(path, seasonal = FALSE)
	if(SURFACE_OF(src) == path)
		return src
	wear_surface(path)
	if(!seasonal)
		track_season()
	if(smoothing_flags & USES_SMOOTHING)
		QUEUE_SMOOTH(src)
	else
		remove_neighborlays()
	QUEUE_SMOOTH_NEIGHBORS(src)
	return src

/turf/open/floor/rogue/proc/wear_surface(path)
	var/turf/open/floor/rogue/look = path
	surface = (path == type) ? null : path
	name = initial(look.name)
	desc = initial(look.desc)
	icon = initial(look.icon)
	icon_state = initial(look.icon_state)
	layer = initial(look.layer)
	neighborlay = initial(look.neighborlay)
	footstep = initial(look.footstep)
	barefootstep = initial(look.barefootstep)
	clawfootstep = initial(look.clawfootstep)
	heavyfootstep = initial(look.heavyfootstep)
	landsound = initial(look.landsound)
	slowdown = initial(look.slowdown)
	track_prob = initial(look.track_prob)
	tiled_dirt = initial(look.tiled_dirt)
	spread_chance = initial(look.spread_chance)
	burn_power = initial(look.burn_power)
	snowy = initial(look.snowy)
	winter_type = initial(look.winter_type)
	summer_type = initial(look.summer_type)
	variant_state = initial(look.variant_state)
	variant_count = initial(look.variant_count)
	variant_chance = initial(look.variant_chance)
	prettifyturf = initial(look.prettifyturf)
	dir = prettifyturf ? pick(GLOB.cardinals) : initial(look.dir)
	roll_variant()
	var/queued = smoothing_flags & SMOOTH_QUEUED
	smoothing_flags = initial(look.smoothing_flags)
	if(smoothing_flags & USES_SMOOTHING)
		smoothing_flags |= queued
	smoothing_groups = initial(look.smoothing_groups)
	smoothing_list = initial(look.smoothing_list)
	SETUP_SMOOTHING()

/turf/open/floor/rogue/proc/track_season()
	GLOB.seasonal_grass_turfs -= src
	GLOB.seasonal_icon_turfs -= src
	if(winter_type || summer_type)
		GLOB.seasonal_icon_turfs |= src
	if(SURFACE_OF(src) == /turf/open/floor/rogue/grass)
		GLOB.seasonal_grass_turfs |= src
		if(SSseason.current_season)
			SSseason.apply_season_to_turf(src)

/turf/open/floor/rogue/attacked_by(obj/item/I, mob/living/user, multiplier)
	var/spared
	var/obstacle
	if(worked)
		if(!istype(I, /obj/item/rogueweapon/hammer) && !istype(I, /obj/item/rogueweapon/mace/maul))
			return ..()
		obstacle = get_break_obstacle()
		spared = !!obstacle
		if(!attacked_sound)
			attacked_sound = is_timber() ? list('sound/combat/hits/onwood/woodimpact (1).ogg', 'sound/combat/hits/onwood/woodimpact (2).ogg') : list('sound/combat/hits/onstone/wallhit.ogg', 'sound/combat/hits/onstone/wallhit2.ogg', 'sound/combat/hits/onstone/wallhit3.ogg')
		damage_deflection = is_timber() ? 8 : 10
	else
		spared = demolition_only && (istype(I, /obj/item/rogueweapon/shovel) || istype(I, /obj/item/rogueweapon/pick) || istype(I, /obj/item/rogueweapon/contraption/pick/drill))
		if(!spared)
			return ..()
	var/unharmed = turf_integrity
	if(spared)
		turf_integrity = INFINITY
	. = ..()
	damage_deflection = initial(damage_deflection)
	if(spared)
		turf_integrity = unharmed
		if(obstacle)
			to_chat(user, span_warning(obstacle))
	else if(. && turf_integrity <= 0)
		break_through()

/turf/open/floor/rogue/proc/get_break_obstacle()
	var/turf/below = get_step_multiz(src, DOWN)
	var/area/rogue/hollow = below?.loc
	if(istype(hollow) && hollow.ceiling_protected)
		return "This floor is far too thick to break through."
	if(isclosedturf(below) && !ismineralturf(below))
		return "There is a wall right beneath this floor. I should try somewhere else."
	if(locate(/obj/structure/stairs) in src)
		return "The staircase is in the way."

/turf/open/floor/rogue/proc/is_timber()
	return footstep == FOOTSTEP_WOOD || istype(src, /turf/open/floor/rogue/twig)

/turf/open/floor/rogue/proc/break_through()
	visible_message(span_danger("[src] gives way!"))
	playsound(src, is_timber() ? 'sound/combat/hits/onwood/destroywalldoor.ogg' : 'sound/combat/hits/onstone/stonedeath.ogg', 100, TRUE)
	var/underlay = length(baseturfs) ? baseturfs[length(baseturfs)] : baseturfs
	if(underlay != /turf/open/transparent/openspace)
		return ScrapeAway(flags = CHANGETURF_INHERIT_AIR | CHANGETURF_FORCEOP)
	var/turf/below = get_step_multiz(src, DOWN)
	return ChangeTurf(isopenturf(below) ? /turf/open/transparent/openspace : /turf/open/floor/rogue/dirt/road, flags = CHANGETURF_INHERIT_AIR)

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

/turf/open/floor/rogue/ruinedwood
	worked = TRUE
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


/turf/open/floor/rogue/ruinedwood/turned
	icon_state = "boards-sideways-ruined"
	name = "wooden floorboards"
	desc = "Interlocking wooden floorboards scratched with thousands of steps."

/turf/open/floor/rogue/ruinedwood/spiral
	icon_state = "boards-diagonal-ruined"
	name = "wooden floorboards"
	desc = "Interlocking wooden floorboards."
	neighborlay = "boards-diagonal-trim"

/turf/open/floor/rogue/ruinedwood/chevron //I don't have a sprite for this.
	icon_state = "boards-chevron"
	name = "floorboards"
	desc = "Interlocking wooden floorboards."

/turf/open/floor/rogue/ruinedwood/platform
	demolition_only = TRUE
	worked = FALSE
	name = "platform"
	desc = "A destructible platform."
	damage_deflection = 8
	break_sound = 'sound/combat/hits/onwood/destroywalldoor.ogg'
	attacked_sound = list('sound/combat/hits/onwood/woodimpact (1).ogg','sound/combat/hits/onwood/woodimpact (2).ogg')

/turf/open/floor/rogue/ruinedwood/platform/turf_destruction(damage_flag)
	. = ..()
	ScrapeAway(flags = CHANGETURF_INHERIT_AIR)

/turf/open/floor/rogue/hay
	icon_state = "hay"
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/grassland.wav'
	slowdown = 0

/turf/open/floor/rogue/twig
	worked = TRUE
	max_integrity = 100
	name = "twig flooring"
	desc = "Bundles of twigs have been laid flat against the ground. They creak and crackle with the slightest weight."
	icon_state = "twig"
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/grassland.wav'
	slowdown = 0
	prettifyturf = TRUE
/turf/open/floor/rogue/twig/platform
	demolition_only = TRUE
	worked = FALSE
	name = "twig platform"
	desc = "A destructible platform."
	damage_deflection = 4
	max_integrity = 100		//It's fucking twig.
	break_sound = 'sound/combat/hits/onwood/destroywalldoor.ogg'
	attacked_sound = list('sound/combat/hits/onwood/woodimpact (1).ogg','sound/combat/hits/onwood/woodimpact (2).ogg')

/turf/open/floor/rogue/twig/platform/turf_destruction(damage_flag)
	. = ..()
	ScrapeAway(flags = CHANGETURF_INHERIT_AIR)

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
	icon_state = "boards-worn"
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_WOOD
	smoothing_list = SMOOTH_GROUP_FLOOR_WOOD

/turf/open/floor/rogue/wood/nosmooth //these are here so we can put wood floors next to each other but not have them smooth
	name = "wooden floorboards"
	desc = "Polished wooden floorboards scuffed by scratches and a persistent layer of grime."
	icon_state = "boards-dark"


/turf/open/floor/rogue/woodturned
	worked = TRUE
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "boards-sideways"
	neighborlay = "boards-sideways-trim"
	prettifyturf = TRUE
	smoothing_flags = SMOOTH_EDGE | SMOOTH_EDGE_CORNER
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_WOOD
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS


/turf/open/floor/rogue/woodturned/nosmooth
	name = "wooden floorboards"
	desc = "Polished wooden floorboards scuffed by scratches and a persistent layer of grime."
	icon_state = "boards-aged"
	smoothing_flags = null

/turf/open/floor/rogue/rooftop
	name = "roof"
	desc = "Overlapping wooden shingles protect the building and its inhabitants from the rain."
	icon_state = "roof-arw"
	footstep = FOOTSTEP_WOOD
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_WOOD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE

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


/proc/is_surface(turf/T, path)
	return isturf(T) && ispath(SURFACE_OF(T), path)

/proc/is_dirt_floor(turf/T)
	return is_surface(T, /turf/open/floor/rogue/dirt)

/proc/is_grass_floor(turf/T)
	if(!isturf(T))
		return FALSE
	var/ground = SURFACE_OF(T)
	return ispath(ground, /turf/open/floor/rogue/grass) || ispath(ground, /turf/open/floor/rogue/grassred) || ispath(ground, /turf/open/floor/rogue/grassyel) || ispath(ground, /turf/open/floor/rogue/grasscold)

/proc/is_snow_floor(turf/T)
	if(!isturf(T))
		return FALSE
	var/ground = SURFACE_OF(T)
	return ispath(ground, /turf/open/floor/rogue/snow) || ispath(ground, /turf/open/floor/rogue/snowrough) || ispath(ground, /turf/open/floor/rogue/snowpatchy)

/proc/is_natural_floor(turf/T)
	return is_dirt_floor(T) || is_grass_floor(T) || is_surface(T, /turf/open/floor/rogue/snow) || istype(T, /turf/open/water/swamp)

/turf/open/floor/rogue/soil
	substrate = /turf/open/floor/rogue/soil
	var/muddy = FALSE
	var/bloodiness = 20
	var/obj/structure/closet/dirthole/holie
	var/dirt_amt = 3

/turf/open/floor/rogue/soil/Destroy()
	if(holie)
		QDEL_NULL(holie)
	return ..()

/turf/open/floor/rogue/soil/set_surface(path, seasonal = FALSE)
	if(SURFACE_OF(src) == path)
		return src
	var/was_dirt = is_dirt_floor(src)
	var/now_dirt = ispath(path, /turf/open/floor/rogue/dirt)
	var/keep_mud = seasonal && muddy && now_dirt
	if(holie && !now_dirt)
		QDEL_NULL(holie)
	if(!now_dirt)
		mineshaft_floor = FALSE
	muddy = FALSE
	if(!seasonal)
		water_level = 0
		dirt_amt = initial(dirt_amt)
		bloodiness = initial(bloodiness)
		color = null
	. = ..()
	if(keep_mud)
		wear_mud()
	else if(now_dirt && !seasonal)
		update_water()
	if(now_dirt && !was_dirt)
		bury_truffles()

/turf/open/floor/rogue/soil/get_slowdown(mob/user)
	. = ..()
	if(!is_dirt_floor(src))
		return
	if((user.movement_type & FLYING) || HAS_TRAIT(user, TRAIT_LONGSTRIDER))
		. -= 2
	return max(., 0)

/turf/open/floor/rogue/soil/attack_right(mob/user)
	if(snowy || !is_dirt_floor(src))
		return ..()
	if(is_surface(src, /turf/open/floor/rogue/dirt/road))
		return
	if(isliving(user))
		var/mob/living/L = user
		if(L.stat != CONSCIOUS)
			return
		var/obj/item/I = new /obj/item/natural/dirtclod(src)
		if(L.put_in_active_hand(I))
			L.visible_message(span_warning("[L] picks up some dirt."))
			dirt_amt--
			if(dirt_amt <= 0)
				set_surface(/turf/open/floor/rogue/dirt/road)
		else
			qdel(I)
	return ..()

/turf/open/floor/rogue/soil/attackby(obj/item/I, mob/user, params)
	if(istype(I, /obj/item/natural/snowball) && is_surface(src, /turf/open/floor/rogue/snow))
		for(var/obj/effect/decal/cleanable/blood/footprints/mud/print in contents)
			qdel(print)
			to_chat(user, span_notice("You pad out any footprints in [src].."))
			qdel(I)
	return ..()

/turf/open/floor/rogue/soil/Crossed(atom/movable/O)
	..()
	if(!ishuman(O))
		return
	var/ground = SURFACE_OF(src)
	var/mob/living/carbon/human/H = O
	if(ispath(ground, /turf/open/floor/rogue/snow))
		if(water_level && !HAS_TRAIT(H, TRAIT_LIGHT_STEP))
			START_PROCESSING(SSwaterlevel, src)
		return
	if(!ispath(ground, /turf/open/floor/rogue/dirt))
		return
	if(H.shoes && !HAS_TRAIT(H, TRAIT_LIGHT_STEP))
		var/obj/item/clothing/shoes/S = H.shoes
		if(!istype(S) || !S.can_be_bloody)
			return
		S.bloody_shoes[BLOOD_STATE_MUD] = min(MAX_SHOE_BLOODINESS, S.bloody_shoes[BLOOD_STATE_MUD] + min(bloodiness, BLOOD_GAIN_PER_STEP))
		S.blood_state = BLOOD_STATE_MUD
		H.update_inv_shoes()
	if(water_level)
		START_PROCESSING(SSwaterlevel, src)

/turf/open/floor/rogue/soil/update_water()
	if(!is_dirt_floor(src))
		return ..()
	water_level = max(water_level - 10, 0)
	if(!is_surface(src, /turf/open/floor/rogue/dirt/road))
		color = water_level > 10 ? "#95776a" : null
		return TRUE
	for(var/D in GLOB.cardinals)
		if(istype(get_step(src, D), /turf/open/water))
			become_muddy()
			return TRUE
	if(water_level > 10)
		become_muddy()
	if(muddy && water_level <= 0)
		muddy = FALSE
		wear_surface(SURFACE_OF(src))
	return TRUE

/turf/open/floor/rogue/soil/proc/become_muddy()
	if(muddy)
		return
	water_level = max(water_level - 100, 0)
	bloodiness = 20
	wear_mud()

/turf/open/floor/rogue/soil/proc/wear_mud()
	muddy = TRUE
	icon_state = "mud[rand(1, 3)]"
	name = "mud"
	slowdown = 1
	footstep = FOOTSTEP_MUD
	barefootstep = FOOTSTEP_MUD
	heavyfootstep = FOOTSTEP_MUD
	track_prob = 20

/turf/open/floor/rogue/dirt/Initialize(mapload)
	. = ..()
	update_water()
	bury_truffles()

/turf/open/floor/rogue/AzureSand
	parent_type = /turf/open/floor/rogue/soil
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

/turf/open/floor/rogue/snow
	parent_type = /turf/open/floor/rogue/soil
	name = "snow"
	desc = "A gentle blanket of snow."
	icon_state = "snow"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/grassland.wav'
	slowdown = 0
	smoothing_flags = SMOOTH_EDGE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_SNOW
	smoothing_list = SMOOTH_GROUP_COMPOSITE_FLOOR_SNOW
	spread_chance = 0
	snowy = TRUE
	prettifyturf = TRUE


/turf/open/floor/rogue/snowrough
	parent_type = /turf/open/floor/rogue/soil
	name = "rough snow"
	desc = "A rugged blanket of snow."
	icon_state = "snowrough"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/grassland.wav'
	slowdown = 0
	smoothing_flags = SMOOTH_EDGE
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_SNOW
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_SNOW
	neighborlay = "snowroughedge"
	spread_chance = 0

/turf/open/floor/rogue/snowpatchy
	parent_type = /turf/open/floor/rogue/soil
	name = "patchy snow"
	desc = "Half-melted snow revealing the hardy grass underneath."
	icon_state = "snowpatchy_grass"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/grassland.wav'
	slowdown = 0
	prettifyturf = TRUE
	smoothing_flags = SMOOTH_EDGE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_SNOW
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_SNOW+ SMOOTH_GROUP_CLOSED_WALL
	neighborlay = "snowpatchy_grassedge"

/turf/open/floor/rogue/grasscold
	parent_type = /turf/open/floor/rogue/soil
	name = "tundra grass"
	desc = "Grass, frigid and touched by winter."
	icon_state = "grass_cold"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/grassland.wav'
	slowdown = 0
	smoothing_flags = SMOOTH_EDGE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_GRASS_COLD + SMOOTH_GROUP_FLOOR_GRASS
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_GRASS_COLD + SMOOTH_GROUP_FLOOR_GRASS_RED +SMOOTH_GROUP_FLOOR_GRASS_YELLOW + SMOOTH_GROUP_CLOSED_WALL
	neighborlay = "grass_coldedge"
	winter_type = /turf/open/floor/rogue/grasscold/winter



/// Mapper-placed flavor grass (grassred/grassyel/grasscold) skips SSseason's normal color-cycling
/// (keeps its own identity year-round) but still gets this Winter-only pair, so it
/// doesn't sit pristine in the middle of a snowed-over map - reverts to its own color come thaw.
/turf/open/floor/rogue/grasscold/winter
	icon_state = "snow"
	neighborlay = "snowedge"
	winter_type = null
	summer_type = /turf/open/floor/rogue/grasscold
	snowy = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_SNOW
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_CLOSED_WALL
/turf/open/floor/rogue/grassred
	parent_type = /turf/open/floor/rogue/soil
	name = "red grass"
	desc = "Grass, ripe with Dendor's blood."
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "grass-red"
	neighborlay = "grass-red-trim"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/grassland.wav'
	slowdown = 0
	prettifyturf = TRUE
	smoothing_flags = SMOOTH_EDGE | SMOOTH_EDGE_CORNER
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_GRASS_RED
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_CLOSED_WALL + SMOOTH_GROUP_FLOOR_WOOD
	winter_type = /turf/open/floor/rogue/grassred/winter

/// See /turf/open/floor/rogue/grasscold/winter for why this exists.
/turf/open/floor/rogue/grassred/winter
	icon_state = "snow"
	neighborlay = "snowedge"
	winter_type = null
	summer_type = /turf/open/floor/rogue/grassred
	snowy = TRUE
	icon = 'icons/turf/roguefloor.dmi'
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_SNOW
	smoothing_list = SMOOTH_GROUP_COMPOSITE_FLOOR_SNOW + SMOOTH_GROUP_CLOSED_WALL

/turf/open/floor/rogue/grassyel
	parent_type = /turf/open/floor/rogue/soil
	name = "yellow grass"
	desc = "Grass, blessed by Astrata's light."
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "grass-yellow"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/grassland.wav'
	slowdown = 0
	neighborlay = "grass-yellow-trim"
	winter_type = /turf/open/floor/rogue/grassyel/winter
	prettifyturf = TRUE
	smoothing_flags = SMOOTH_EDGE | SMOOTH_EDGE_CORNER
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_GRASS_YELLOW
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_GRASS_RED + SMOOTH_GROUP_FLOOR_GRASS_YELLOW + SMOOTH_GROUP_CLOSED_WALL+ SMOOTH_GROUP_FLOOR_WOOD


/// See /turf/open/floor/rogue/grasscold/winter for why this exists.
/turf/open/floor/rogue/grassyel/winter
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "snow"
	neighborlay = "snowedge"
	winter_type = null
	summer_type = /turf/open/floor/rogue/grassyel
	snowy = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_SNOW
	smoothing_list = SMOOTH_GROUP_COMPOSITE_FLOOR_SNOW
/turf/open/floor/rogue/grass
	parent_type = /turf/open/floor/rogue/soil
	name = "grass"
	desc = "Grass, sodden with mud and bogwater."
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "grass-green"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_GRASS
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/grassland.wav'
	slowdown = 0
	neighborlay = "grass-green-trim"
	spread_chance = 15
	burn_power = 6
	prettifyturf = TRUE
	smoothing_flags = SMOOTH_EDGE | SMOOTH_EDGE_CORNER
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_GRASS
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_GRASS_RED + SMOOTH_GROUP_FLOOR_GRASS_YELLOW + SMOOTH_GROUP_FLOOR_GRASS_COLD + SMOOTH_GROUP_FLOOR_FROZEN + SMOOTH_GROUP_FLOOR_CARPET

/turf/open/floor/rogue/grass/Initialize(mapload)
	GLOB.seasonal_grass_turfs |= src
	. = ..()
	if(!mapload)
		// Map-loaded turfs get caught by SSseason's own startup sweep - only newly spawned
		// (runtime) grass needs to catch up immediately.
		addtimer(CALLBACK(SSseason, TYPE_PROC_REF(/datum/controller/subsystem/season, apply_season_to_turf), src), 0)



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
/turf/open/floor/rogue/sand
	parent_type = /turf/open/floor/rogue/soil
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
	variant_state = "sand"
	variant_count = 4
	variant_chance = 15

/turf/open/floor/rogue/hay
	name = "hay"
	desc = "Dried grass strewn across the floor. It's not the worst thing to sleep on."
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "hay"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_SAND
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/dirtland.wav'
	slowdown = 0
/turf/open/floor/rogue/underworld/space
	name = "void"
	desc = ""
	icon_state = "undervoid"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_SAND
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/dirtland.wav'
	//smooth = SMOOTH_TRUE
/* 	canSmoothWith = list(/turf/open/floor/rogue/dark_ice) */
	slowdown = 50

/turf/open/floor/rogue/underworld/space/dense
	density = TRUE

/turf/open/floor/rogue/underworld/space/sparkle_quiet
	name = "void"
	desc = ""
	icon_state = "undervoid2"

/turf/open/floor/rogue/underworld/space/sparkle_quiet/dense
	density = TRUE

/turf/open/floor/rogue/underworld/space/quiet
	name = "void"
	desc = ""
	icon_state = "undervoid3"

/turf/open/floor/rogue/underworld/space/quiet/dense
	density = TRUE

/turf/open/floor/rogue/underworld/road
	name = "ash"
	desc = "Smells like burnt wood."
	icon_state = "ash"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_SAND
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/dirtland.wav'
	//smooth = SMOOTH_TRUE
/* 	canSmoothWith = list(/turf/open/floor/rogue, /turf/closed/mineral, /turf/closed/wall/mineral) */
	slowdown = 0

/turf/open/floor/rogue/underworld/road/Initialize(mapload)
	. = ..()
	dir = rand(0,8)

/turf/open/floor/rogue/volcanic
	name = "solidified lava"
	desc = "Once, it burned anything it touched with the hatred of hell itself. Now a hardened black crust crunches beneath your feet."
	icon_state = "lavafloor"
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_SAND
	barefootstep = FOOTSTEP_SOFT_BAREFOOT
	clawfootstep = FOOTSTEP_SAND
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/dirtland.wav'
	//smooth = SMOOTH_TRUE
/* 	canSmoothWith = list(/turf/open/floor/rogue/dirt/road,/turf/open/floor/rogue/dirt) */
	neighborlay = "lavedge"


	prettifyturf = TRUE
	smoothing_flags = SMOOTH_EDGE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_DIRT
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_DIRT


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

/turf/open/floor/rogue/greenstone
	worked = TRUE
	max_integrity = 800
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
	worked = TRUE
	max_integrity = 800
	icon_state = "hexstone"
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS

//Church floors

/turf/open/floor/rogue/churchmarble
	worked = TRUE
	max_integrity = 800
	icon_state = "church_marble"
	name = "marble flooring"
	desc = "Polished marble tiling clacks softly with every footstep. A prized material for vaunted halls."
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'

	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS

/turf/open/floor/rogue/church
	worked = TRUE
	max_integrity = 800
	icon_state = "church"
	name = "polished tile floor"
	desc = "Glazed tiling that has withstood the decades with barely a scratch despite the steady accumulation of dirt and grime."
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'

	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS

/turf/open/floor/rogue/churchbrick
	worked = TRUE
	max_integrity = 800
	icon_state = "church_brick"
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'

	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS

/turf/open/floor/rogue/churchrough
	worked = TRUE
	max_integrity = 800
	icon_state = "church_rough"
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS

/turf/open/floor/rogue/herringbone
	worked = TRUE
	max_integrity = 800
	icon_state = "herringbone"
	name = "stone herringbone flooring"
	desc = "These stone bricks have been carefully arranged in a rather pleasing pattern."
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'
	neighborlay = "herringedge"

	smoothing_flags = null
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS

/obj/effect/decal/herringbone
	name = "herringbone flooring"
	desc = "These stone bricks have been carefully arranged in a rather pleasing pattern."
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "herringedge"
	mouse_opacity = 0

/obj/effect/decal/wood/herringbone
	name = "herringbone flooring"
	desc = "thin planks of wood carefully arranged in a rather pleasing pattern."
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "herringbonewoodedge"
	mouse_opacity = 0


/obj/effect/decal/wood/herringbone2
	name = "herringbone flooring"
	desc = "Thin planks of wood carefully arranged in a rather pleasing pattern."
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "herringbonewood2edge"
	mouse_opacity = 0

/turf/open/floor/rogue/ruinedwood/herringbone
	name = "wooden herringbone flooring"
	desc = "Thin planks of wood carefully arranged in a rather pleasing pattern."

	landsound = 'sound/foley/jumpland/woodland.wav'
	icon_state = "boards-herringbone-ruined"

/turf/open/floor/rogue/ruinedwood/neglected
	name = "boards-neglected"
	desc = "These planks are peeling apart!"

	landsound = 'sound/foley/jumpland/woodland.wav'
	icon_state = "boards-neglected"

/turf/open/floor/rogue/wood/herringbone
	footstep = FOOTSTEP_WOOD
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_WOOD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	tiled_dirt = FALSE
	landsound = 'sound/foley/jumpland/woodland.wav'
	icon_state = "boards-herringbone"

/turf/open/floor/rogue/cobble
	worked = TRUE
	max_integrity = 800
	substrate = /turf/open/floor/rogue/cobble
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "stone-small"
	name = "cobblestone"
	desc = "Stone bricks carefully inlaid upon the ground for a more refined and resilient path."
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'
	neighborlay = "stone-small-trim"
	smoothing_flags = SMOOTH_EDGE | SMOOTH_EDGE_CORNER
	winter_type = /turf/open/floor/rogue/cobble/winter

	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_SAND + SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS + SMOOTH_GROUP_FLOOR_CARPET
	prettifyturf = TRUE

/// Same subtype-not-icon-swap approach as dirt/winter, kept for one shared SSseason code path.
/turf/open/floor/rogue/cobble/winter
	icon = 'icons/turf/roguefloor.dmi'
	neighborlay = "snowcobbleedge"
	winter_type = null
	summer_type = /turf/open/floor/rogue/cobble
	snowy = TRUE
	prettifyturf = FALSE
	variant_state = "snowcobblestone"
	variant_count = 3

/turf/open/floor/rogue/cobble/mossy
	icon = 'icons/turf/roguefloor.dmi'
	name = "mossy cobblestone"
	desc = "Dirt and moss have crept between the gaps of this stone-brick flooring."
	icon_state = "mossystone1"
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'
	neighborlay = "mossystone_edges"
	// Overrides the winter_type inherited from /cobble, else this would silently ChangeTurf()
	// into plain /cobble/winter every Winter, losing its mossy name/desc for the season.
	winter_type = /turf/open/floor/rogue/cobble/mossy/winter
	variant_state = "mossystone"
	variant_count = 3

/// No dedicated "snow-mossy" sprite exists yet, so this reuses plain cobble's snowcobblestone
/// family rather than leaving mossy cobblestone with no Winter look at all.
/turf/open/floor/rogue/cobble/mossy/winter
	neighborlay = "snowcobbleedge"
	winter_type = null
	summer_type = /turf/open/floor/rogue/cobble/mossy
	snowy = TRUE
	variant_state = "snowcobblestone"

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

/turf/open/floor/rogue/cobblerock
	worked = TRUE
	max_integrity = 800
	substrate = /turf/open/floor/rogue/cobblerock
	icon_state = "cobblerock"
	name = "cobbled rock path"
	desc = "A crude path of lumpy rocks that allows feet and cart wheels alike to escape the treacherous mud."
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/stoneland.wav'
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "cobblerock"
	neighborlay = "cobblerock-trim"
	winter_type = /turf/open/floor/rogue/cobblerock/winter
	smoothing_flags = SMOOTH_EDGE
	prettifyturf = TRUE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_GRASS + SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_SAND +SMOOTH_GROUP_FLOOR_WOOD+ SMOOTH_GROUP_FLOOR_LIQUID + SMOOTH_GROUP_WALLS + SMOOTH_GROUP_FLOOR_CARPET



/// See /turf/open/floor/rogue/dirt/winter for why this is a subtype rather than an icon swap.
/turf/open/floor/rogue/cobblerock/winter
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "snowcobblerock"
	neighborlay = "snowcobblerockedge"
	winter_type = null
	summer_type = /turf/open/floor/rogue/cobblerock
	snowy = TRUE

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

/turf/open/floor/rogue/tile
	worked = TRUE
	max_integrity = 800
	icon_state = "chess"
	desc = "Feet march across a grid of plots and schemes."
	landsound = 'sound/foley/jumpland/tileland.wav'
	footstep = FOOTSTEP_FLOOR
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	footstepstealth = TRUE

	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR + SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS

/turf/open/floor/rogue/tile/masonic
	icon_state = "masonic"
/turf/open/floor/rogue/tile/masonic/single
	icon_state = "masonicsingle"
/turf/open/floor/rogue/tile/masonic/inverted
	icon_state = "masonicsingleinvert"
/turf/open/floor/rogue/tile/masonic/spiral
	icon_state = "masonicspiral"

/turf/open/floor/rogue/tile/bath
	name = "bath tiles"
	desc = "A special waterproof flooring suited for baths and pools. Slippery when wet."
	icon_state = "bathtile"


/turf/open/floor/rogue/tile/brick
	icon_state = "bricktile"

/turf/open/floor/rogue/tile/bfloorz
	icon_state = "bfloorz"

/turf/open/floor/rogue/tile/tilerg
	icon_state = "tilerg"

/turf/open/floor/rogue/tile/checker
	icon_state = "linoleum"

/turf/open/floor/rogue/tile/checkeralt
	icon_state = "tile"

/turf/open/floor/rogue/tile/brownbrick
	icon_state = "brown"

/turf/open/floor/rogue/tile/brownbrick/browner
	icon_state = "browner"
	prettifyturf = TRUE

/turf/open/floor/rogue/tile/bluebrick
	icon_state = "bluebrick"
	prettifyturf = TRUE
/turf/open/floor/rogue/tile/harem
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "harem"

/turf/open/floor/rogue/tile/harem1
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "harem1"

/turf/open/floor/rogue/tile/harem2
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "harem2"

/turf/open/floor/rogue/concrete
	worked = TRUE
	max_integrity = 800
	icon_state = "concretefloor1"
	name = "slab flooring"
	desc = "Solid stone slabs have been carefully carved and laid to rest with nary a hair's breadth between them."
	landsound = 'sound/foley/jumpland/stoneland.wav'
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	prettifyturf = TRUE
/turf/open/floor/rogue/concrete/Initialize(mapload)
	. = ..()
	icon_state = "concretefloor[rand(1,2)]"


/turf/open/floor/rogue/concrete/bronze
	color = "#ff9100"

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

/turf/open/floor/rogue/shroud
	name = "treetop"
	icon_state = "treetop1"
	landsound = 'sound/foley/jumpland/dirtland.wav'
	footstep = null
	barefootstep = null
	clawfootstep = null
	heavyfootstep = null
	slowdown = 4
	prettifyturf = TRUE
/turf/open/floor/rogue/shroud/Entered(atom/movable/AM, atom/oldLoc)
	..()
	if((isliving(AM))&&(!AM.movement_type == FLYING)) //if we're flying over something we shouldn't be making noise.
		if(istype(oldLoc, type))
			playsound(AM, "plantcross", 100, TRUE)
/turf/open/floor/rogue/shroud/get_slowdown(mob/user)
	. = ..()
	if((user.movement_type == FLYING) || HAS_TRAIT(user, TRAIT_LONGSTRIDER))
		. -= 4
	return max(., 0)

/turf/open/floor/rogue/shroud/Initialize(mapload)
	. = ..()
	icon_state = "treetop[rand(1,2)]"

/turf/open/floor/rogue/naturalstone
	name = "rough stone ground"
	desc = "Rough stone that's been exposed to the air either through erosion or the swing of a pickaxe. A few patchy lichens eke out a living between the cracks."
	icon_state = "digstone"
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/grassland.wav'
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR +  SMOOTH_GROUP_FLOOR_STONE
	smoothing_list = SMOOTH_GROUP_FLOOR_SNOW + SMOOTH_GROUP_FLOOR_WOOD + SMOOTH_GROUP_FLOOR_STONE + SMOOTH_GROUP_FLOOR_GRASS

/turf/open/floor/rogue/dark_ice
	name = "black ice"
	desc = "A deep black rock glazed over with unnaturally cold ice."
	icon_state = "blackice"
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/grassland.wav'
	//smooth = SMOOTH_MORE
	//canSmoothWith = list(/turf/open/floor/rogue, /turf/open/floor/rogue/underworld)
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR +  SMOOTH_GROUP_FLOOR_FROZEN
	smoothing_list = SMOOTH_GROUP_OPEN_FLOOR


/turf/open/floor/rogue/dark_ice/regular
	name = "ice"
	desc = "Cold, cold ice. Don't you want to look further within?"

/turf/open/floor/rogue/dark_ice/regular/turf_destruction(damage_flag)
	. = ..()
	visible_message(span_danger("[src] splinters and breaks away!"))
	playsound(src, 'sound/foley/waterenter.ogg', 100, FALSE)
	ChangeTurf(/turf/open/water/pond, flags = CHANGETURF_INHERIT_AIR)

/turf/open/floor/rogue/dark_ice/regular/Entered(atom/movable/AM)
	..()
	if(!ishuman(AM))
		return
	var/mob/living/carbon/human/H = AM
	if(HAS_TRAIT(H, TRAIT_LIGHT_STEP) || H.m_intent == MOVE_INTENT_SNEAK)
		return
	if(prob(25))
		to_chat(H, span_warning("[src] under you begins to crack!"))
		addtimer(CALLBACK(src, PROC_REF(ice_crack)), 2 SECONDS, TIMER_UNIQUE)
		return
	if(prob(40))
		var/list/possible_turfs = list()
		for(var/turf/T in range(1, H))
			if(isclosedturf(T) || T.density)
				continue
			possible_turfs += T
		step_towards(H, pick(possible_turfs))
		to_chat(H, span_warning("You slip on [src]!"))

/turf/open/floor/rogue/dark_ice/regular/proc/ice_crack()
	for(var/mob/living/target in contents)
		target.Knockdown(SHOVE_KNOCKDOWN_HUMAN)
	turf_destruction("blunt")
	return

// --- Seasonal ice ------------------------------------------------------------------------
// SSseason lays these over freezable /turf/open/water in Mid/Late Winter via freeze_over(),
// which pushes the original water type onto baseturfs - so thaw() is just a ScrapeAway() back
// to whatever subtype was actually there. Only ice with seasonal_freeze set thaws; anything a
// mapper places by hand is permanent, mirroring how SSseason ignores mapped grass variants.
//
// The depth rule, which is what the sprites encode: water_level 2 freezes solid (ice / light
// bogice), water_level 3 freezes thin (darkice / dark brownice). Darker and more saturated
// means more water underneath, means it can give way.
/turf/open/floor/rogue/frozen_water
	name = "ice"
	desc = "The shallows have frozen over, milky and clouded with trapped air."
	icon = 'icons/turf/roguefloor_new.dmi'
	icon_state = "ice"
	neighborlay = null
	layer = MID_TURF_LAYER
	footstep = FOOTSTEP_STONE
	barefootstep = FOOTSTEP_HARD_BAREFOOT
	clawfootstep = FOOTSTEP_HARD_CLAW
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY
	landsound = 'sound/foley/jumpland/grassland.wav'
	slowdown = 0
	//smooth = SMOOTH_TRUE
	// Deliberately one-directional: snow/snowrough/snowpatchy list frozen_water so snow draws an
	// ice edge onto itself at the border, but ice doesn't list them back, so it never draws a
	// snow edge onto itself in turn - two overlapping edge overlays there produced visible
	// artifacts. grass/grasscold stay listed since that pairing isn't the one that looked wrong.
	/*canSmoothWith = list(/turf/open/floor/rogue/frozen_water,
						/turf/open/floor/rogue/grass,
						/turf/open/floor/rogue/grasscold,)*/
//	smoothing_flags = SMOOTH_EDGE
	smoothing_groups = SMOOTH_GROUP_OPEN_FLOOR +  SMOOTH_GROUP_FLOOR_FROZEN
	smoothing_list = SMOOTH_GROUP_FLOOR_OPEN_SPACE + SMOOTH_GROUP_FLOOR_FROZEN + SMOOTH_GROUP_OPEN_FLOOR

	neighborlay = "ice"
	/// Set by freeze_over(). Only seasonally-frozen ice thaws again - mapped ice is permanent.
	var/seasonal_freeze = FALSE
	/// Ice over water_level 3. Cracks and drops you through.
	var/thin_ice = FALSE
	/// Clean ice is slick. Bog crust is not - it's hummocked and rimed, you crunch through it.
	var/slippery_ice = TRUE


/turf/open/floor/rogue/frozen_water/examine(mob/user)
	. = ..()
	if(thin_ice)
		. += span_warning("It creaks. There is a lot of water under this.")

/turf/open/floor/rogue/frozen_water/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("You can break this ice by using your bare hands, or a tool with Chop intent, on combat mode.")

/// Melts back to whatever water this was laid over. Returns the new turf, or null if this ice
/// wasn't seasonal (mapper-placed) and shouldn't thaw at all.
/turf/open/floor/rogue/frozen_water/proc/thaw()
	if(!seasonal_freeze)
		return null
	return ScrapeAway(flags = CHANGETURF_INHERIT_AIR)

/turf/open/floor/rogue/frozen_water/turf_destruction(damage_flag)
	. = ..()
	// Drop through to the water on our baseturf stack. Ice mapped straight onto the ground
	// has nothing underneath to fall into, so leave it be rather than scraping to bedrock.
	if(length(baseturfs) <= 1)
		return
	visible_message(span_danger("[src] splinters and gives way!"))
	playsound(src, 'sound/foley/waterenter.ogg', 100, FALSE)
	ScrapeAway(flags = CHANGETURF_INHERIT_AIR)

// Chopping or picking a hole in the ice puts the water back for the rest of the round -
// SSseason only re-freezes on a season change, so a hole you cut stays a hole. This is what
// keeps the fisher employed in winter: a fishing spot needs a real /turf/open/water
// underfoot, and the thaw-through leaves exactly the subtype that was there.
//
// (axe/chop, sword/chop, dagger/chop/cleaver, etc), not just axes.
/turf/open/floor/rogue/frozen_water/attackby(obj/item/C, mob/user, params)
	if(length(baseturfs) > 1 && (user.used_intent?.blade_class == BCLASS_CHOP || istype(user.used_intent, /datum/intent/pick)))
		playsound(src, 'sound/foley/hit_rock.ogg', 100, TRUE)
		user.visible_message(span_notice("[user] starts cutting a hole in [src]."), span_notice("I start cutting a hole in [src]."))
		if(do_after(user, 5 SECONDS, target = src))
			user.changeNext_move(CLICK_CD_MELEE)
			turf_destruction("blunt")
		return
	. = ..()

/turf/open/floor/rogue/frozen_water/attack_hand(mob/user)
	. = ..()
	if(.)
		return
	if(length(baseturfs) <= 1)
		return
	user.changeNext_move(CLICK_CD_MELEE)
	user.visible_message(span_notice("[user] starts punching through [src]."), span_notice("I start punching through [src]."))
	if(do_after(user, 10 SECONDS, target = src))
		playsound(src, 'sound/foley/hit_rock.ogg', 100, TRUE)
		turf_destruction("blunt")

/turf/open/floor/rogue/frozen_water/proc/ice_crack()
	for(var/mob/living/target in contents)
		target.Knockdown(SHOVE_KNOCKDOWN_HUMAN)
	turf_destruction("blunt")

/turf/open/floor/rogue/frozen_water/Entered(atom/movable/AM)
	. = ..()
	if(!ishuman(AM))
		return
	var/mob/living/carbon/human/H = AM
	if(H.is_floor_hazard_immune())
		return
	if(HAS_TRAIT(H, TRAIT_LIGHT_STEP) || H.m_intent == MOVE_INTENT_SNEAK)
		return
	if(thin_ice && prob(25))
		to_chat(H, span_warning("The [src] under me begins to crack!"))
		addtimer(CALLBACK(src, PROC_REF(ice_crack)), 2 SECONDS, TIMER_UNIQUE)
		return
	if(slippery_ice && prob(20))
		var/list/possible_turfs = list()
		for(var/turf/T in range(1, H))
			if(T == src || T.density)
				continue
			possible_turfs += T
		if(!length(possible_turfs))
			return
		step_towards(H, pick(possible_turfs))
		to_chat(H, span_warning("I slip on [src]!"))

/turf/open/floor/rogue/frozen_water/deep
	name = "thin ice"
	desc = "Dark blue ice over deep water. You can see straight down through it."
	icon_state = "darkice"
	neighborlay = "darkice"
	thin_ice = TRUE
	icon = 'icons/turf/roguefloor.dmi'
/turf/open/floor/rogue/frozen_water/mire
	name = "frozen mire"
	desc = "The bog has set into a rimed, hummocked crust, dead reeds still standing through it."
	icon_state = "bogice"
	neighborlay = "bogice"
	slowdown = 1
	slippery_ice = FALSE
	icon = 'icons/turf/roguefloor.dmi'
/turf/open/floor/rogue/frozen_water/mire/deep
	name = "thin mire crust"
	desc = "A dark, sodden crust over deep bog. It sags underfoot."
	icon_state = "brownice"
	neighborlay = "brownice"
	thin_ice = TRUE
	icon = 'icons/turf/roguefloor.dmi'
