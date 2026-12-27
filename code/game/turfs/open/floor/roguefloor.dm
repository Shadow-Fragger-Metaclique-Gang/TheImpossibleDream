/turf/open/floor/rogue
	desc = ""
	// verdantsmooth() only ever reads cardinal adjacency bits, so this skips calculate_adjacencies()
	// computing 4 unused diagonal ones - inherited by the whole grass/dirt/snow/cobble family.
	var/smooth_icon = null
	var/prettifyturf = FALSE
	icon = 'icons/turf/roguefloor.dmi'
	baseturfs = /turf/open/transparent/openspace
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
	var/variant_grid = 0
	var/demolition_only = FALSE
	var/worked = FALSE

/turf/open/floor/rogue/break_tile()
	return //unbreakable

/turf/open/floor/rogue/Initialize(mapload)
	if(prettifyturf)
		dir = pick(NORTH, SOUTH, EAST, WEST)
	if(smooth_icon)
		icon = smooth_icon
	roll_variant()
	. = ..()
	if(winter_type || summer_type)
		GLOB.seasonal_icon_turfs[src] = TRUE

/turf/open/floor/rogue/proc/roll_variant()
	if(variant_grid)
		icon_state = "[variant_state]-[x % variant_grid]-[y % variant_grid]"
	else if(variant_count && prob(variant_chance))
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
	unscorch()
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
	liquid_absorption = initial(look.liquid_absorption)
	snowy = initial(look.snowy)
	winter_type = initial(look.winter_type)
	summer_type = initial(look.summer_type)
	variant_state = initial(look.variant_state)
	variant_count = initial(look.variant_count)
	variant_chance = initial(look.variant_chance)
	variant_grid = initial(look.variant_grid)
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
		GLOB.seasonal_icon_turfs[src] = TRUE
	if(SURFACE_OF(src) == /turf/open/floor/rogue/grass)
		GLOB.seasonal_grass_turfs[src] = TRUE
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
		visible_message(span_danger("[src] gives way!"))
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
	playsound(src, is_timber() ? 'sound/combat/hits/onwood/destroywalldoor.ogg' : 'sound/combat/hits/onstone/stonedeath.ogg', 100, TRUE)
	var/underlay = length(baseturfs) ? baseturfs[length(baseturfs)] : baseturfs
	if(underlay != /turf/open/transparent/openspace && underlay != type)
		return ScrapeAway(flags = CHANGETURF_INHERIT_AIR | CHANGETURF_FORCEOP)
	if(!isopenturf(get_step_multiz(src, DOWN)))
		return ChangeTurf(/turf/open/floor/rogue/dirt/road, /turf/open/transparent/openspace, CHANGETURF_INHERIT_AIR)
	var/turf/opened = ChangeTurf(/turf/open/transparent/openspace, /turf/open/transparent/openspace, CHANGETURF_INHERIT_AIR)
	opened.drop_contents()
	return opened

/turf/proc/drop_contents()
	for(var/atom/movable/thing in src)
		if(zFall(thing) || !isobj(thing) || !thing.anchored || iseffect(thing))
			continue
		var/turf/spot = src
		while(isopenspace(spot) && spot.zFall(thing, force = TRUE))
			if(QDELETED(thing) || thing.loc == spot || !isturf(thing.loc))
				break
			spot = thing.loc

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




