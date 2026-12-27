/turf/open/floor/rogue
	burn_power = 0
	spread_chance = 0

/turf/open/floor/rogue/wood
	burn_power = 60
	spread_chance = 3

/turf/open/floor/rogue/twig
	burn_power = 25
	spread_chance = 9

/turf/open/floor/rogue/carpet
	burn_power = 15
	spread_chance = 15

/turf/open/floor/rogue/hay
	burn_power = 20
	spread_chance = 15

/turf/open/floor/rogue/grass
	burn_power = 6
	spread_chance = 15

/turf/open/floor/rogue/rooftop
	burn_power = 40
	spread_chance = 4

/turf/open/floor/rogue/grass/cold/winter
	burn_power = 0
	spread_chance = 0

/turf/open/floor/rogue/grass/red/winter
	burn_power = 0
	spread_chance = 0

/turf/open/floor/rogue/grass/yel/winter
	burn_power = 0
	spread_chance = 0

/turf/closed/wall/mineral/rogue/wood
	burn_power = 90
	spread_chance = 4

/turf/closed/wall/mineral/rogue/wooddark
	burn_power = 90
	spread_chance = 4

/turf/closed/wall/mineral/rogue/woodbark
	burn_power = 90
	spread_chance = 4

/turf/closed/wall/mineral/rogue/roofwall
	burn_power = 90
	spread_chance = 4

/turf/closed/wall/mineral/rogue/decowood
	burn_power = 90
	spread_chance = 4

/turf/closed/wall/mineral/rogue/tent
	burn_power = 40
	spread_chance = 9

/turf/closed/wall/burn_tile()
	if(burn_power <= 0)
		return
	if(break_sound)
		playsound(src, break_sound, 100, TRUE)
	var/datum/harm_source/arsonist = SSfire.arsonists[src]
	var/turf/above = GET_TURF_ABOVE(src)
	turf_destruction("fire")
	collapse_loose(arsonist)
	above?.collapse_loose(arsonist)

/turf/open/floor/rogue/burn_tile()
	scorch()
	burn_away()

/turf/open/floor/rogue/proc/burn_away()
	if(!is_timber() || get_break_obstacle())
		return
	var/datum/harm_source/arsonist = SSfire.arsonists[src]
	var/turf/landing = get_landing()
	var/list/victims = landing?.get_occupants()
	var/turf/remains = break_through()
	if(isopenspace(remains))
		remains.clear_fire()
		landing?.crush_occupants(victims, arsonist, COLLAPSE_TIMBER_DAMAGE)
	collapse_loose(arsonist)

/turf/proc/clear_fire()
	fire_queue(FIRE_OP_EXTINGUISH, src)
	SSfire.set_level(src, 0)

/turf/proc/get_landing()
	var/turf/landing = GET_TURF_BELOW(src)
	while(isopenspace(landing))
		var/turf/deeper = GET_TURF_BELOW(landing)
		if(!deeper)
			break
		landing = deeper
	return landing

/turf/proc/get_occupants()
	. = list()
	for(var/mob/living/L in src)
		. += L

/turf/proc/crush_occupants(list/victims, datum/harm_source/culprit, damage)
	new /obj/effect/temp_visual/small_smoke/halfsecond(src)
	for(var/mob/living/L as anything in victims)
		if(!QDELETED(L) && L.loc == src)
			L.crushed_by_building(culprit, damage)

/mob/living/proc/crushed_by_building(datum/harm_source/culprit, damage)
	if(status_flags & GODMODE)
		return
	var/hit_zone = (mobility_flags & MOBILITY_STAND) ? BODY_ZONE_HEAD : pick(BODY_ZONE_HEAD, BODY_ZONE_CHEST)
	damage = rand(damage * 0.5, damage)
	var/blamed = resume_harm(culprit, "collapsing building") || face_hazard("collapsing building")
	apply_damage(armor_reduced_damage(damage, run_armor_check(hit_zone, "blunt", damage = damage), "blunt"), BRUTE, hit_zone, 0)
	Knockdown(COLLAPSE_KNOCKDOWN)
	if(blamed)
		pause_harm()

/turf/proc/fall_apart(datum/harm_source/culprit)
	return

/turf/open/floor/fall_apart(datum/harm_source/culprit)
	give_way(culprit, is_timber())

/turf/closed/wall/fall_apart(datum/harm_source/culprit)
	var/timber = burn_power > 0
	var/turf/above = GET_TURF_ABOVE(src)
	dismantle_wall()
	give_way(culprit, timber)
	above?.collapse_loose(culprit)

/turf/proc/give_way(datum/harm_source/culprit, timber)
	var/turf/landing = get_landing()
	var/list/victims = landing?.get_occupants()
	playsound(src, timber ? 'sound/combat/hits/onwood/destroywalldoor.ogg' : 'sound/combat/hits/onstone/stonedeath.ogg', 100, TRUE)
	var/turf/hole = ChangeTurf(/turf/open/transparent/openspace, /turf/open/transparent/openspace, CHANGETURF_INHERIT_AIR)
	hole.drop_contents()
	hole.clear_fire()
	landing?.crush_occupants(victims, culprit, timber ? COLLAPSE_TIMBER_DAMAGE : COLLAPSE_STONE_DAMAGE)

/turf/open/floor/proc/is_built()
	return FALSE

/turf/open/floor/carpet/is_built()
	return TRUE

/turf/open/floor/rogue/is_built()
	return worked || demolition_only || is_timber()

/turf/open/floor/rogue/carpet/is_built()
	return TRUE

/turf/open/floor/rogue/hay/is_built()
	return TRUE

/turf/open/floor/rogue/metal/is_built()
	return TRUE

/turf/proc/is_loose()
	return FALSE

/turf/open/floor/is_loose()
	return is_built() && isopenturf(GET_TURF_BELOW(src)) && !get_break_obstacle()

/turf/closed/wall/is_loose()
	return burn_power > 0 && isopenturf(GET_TURF_BELOW(src))

/turf/closed/wall/mineral/rogue/is_loose()
	var/turf/below = GET_TURF_BELOW(src)
	if(!isopenturf(below) || max_integrity >= UNBREAKABLE_WALL_INTEGRITY)
		return FALSE
	var/area/rogue/hollow = below.loc
	return !istype(hollow) || !hollow.ceiling_protected

/turf/proc/get_loose_span()
	if(!is_loose())
		return
	var/list/span = list()
	span[src] = TRUE
	for(var/i = 1, i <= length(span), i++)
		var/turf/piece = span[i]
		for(var/dir in GLOB.cardinals)
			var/turf/beside = get_step(piece, dir)
			if(!beside || span[beside] || isopenspace(beside))
				continue
			if(!beside.is_loose())
				return
			span[beside] = TRUE
	return span

/turf/proc/collapse_loose(datum/harm_source/culprit)
	for(var/dir in list(0) + GLOB.cardinals)
		var/turf/start = dir ? get_step(src, dir) : src
		for(var/turf/piece as anything in start?.get_loose_span())
			if(piece.is_loose())
				piece.fall_apart(culprit)

/obj/structure/stairs/burn()
	var/turf/foot = get_turf(src)
	var/datum/harm_source/arsonist = SSfire.arsonists[foot]
	var/list/landings = list(foot)
	for(var/way in list(dir, REVERSE_DIR(dir)))
		var/turf/far_end = get_target_loc(way)
		if(far_end)
			landings += far_end
	. = ..()
	for(var/turf/landing as anything in landings)
		landing.collapse_loose(arsonist)

/turf/open/floor/carpet/burn_tile()
	scorch()

/turf
	var/scorch_color

/turf/open/floor
	var/scorch_level = 0

/turf/open/floor/proc/scorch()
	burnt = TRUE
	burn_power = 0
	set_scorch(FIRE_SCORCH_STEPS)
	if(scorch_fades())
		SSfire.scorched_turfs[src] = TRUE

/turf/open/floor/proc/unscorch()
	if(!burnt)
		return
	burnt = FALSE
	set_scorch(0)

/turf/open/floor/proc/set_scorch(level)
	if(scorch_level == level)
		return
	var/static/list/marks
	if(!marks)
		marks = list()
		for(var/i in 1 to FIRE_SCORCH_STEPS)
			var/mutable_appearance/mark = mutable_appearance('icons/effects/alphacolors.dmi', "white", TURF_PLATING_DECAL_LAYER)
			mark.color = BlendRGB("#ffffff", FIRE_SCORCH_COLOR, i / FIRE_SCORCH_STEPS)
			mark.blend_mode = BLEND_MULTIPLY
			mark.appearance_flags = RESET_COLOR
			marks += mark
	if(scorch_level)
		cut_overlay(marks[scorch_level])
	scorch_level = level
	scorch_color = null
	if(level)
		var/mutable_appearance/mark = marks[level]
		scorch_color = mark.color
		add_overlay(mark)
	if(!length(neighborlay_list))
		return
	cut_overlay(neighborlay_list)
	for(var/image/edge as anything in neighborlay_list)
		edge.color = scorch_color
	add_overlay(neighborlay_list)

/turf/open/floor/proc/scorch_fades()
	return FALSE

/turf/open/floor/rogue/soil/scorch_fades()
	return TRUE

/turf/open/floor/rogue/stone/naturalstone/scorch_fades()
	return TRUE

/turf/open/floor/rogue/volcanic/scorch_fades()
	return TRUE

/turf/open/floor/proc/fade_scorch()
	if(scorch_level > 1)
		set_scorch(scorch_level - 1)
		return
	unscorch()
	var/turf/open/floor/look = SURFACE_OF(src)
	burn_power = initial(look.burn_power)
	queue_fuel()

/turf/proc/die_to_embers()
	return

/turf/closed/wall/die_to_embers()
	if(burn_power <= 0)
		return
	var/list/state = call_ext(IMPOSSIBLE_RUST, "byond:fire_at")(x, y, z)
	if(islist(state) && state[2] <= burn_power * FIRE_CHARRED)
		burn_tile()
