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
	var/turf/above = GET_TURF_ABOVE(src)
	turf_destruction("fire")
	collapse_loose_timber()
	above?.collapse_loose_timber()

/turf/open/floor/rogue/burn_tile()
	scorch()
	burn_away()

/turf/open/floor/rogue/proc/burn_away()
	if(!is_timber() || get_break_obstacle())
		return
	fall_apart()
	collapse_loose_timber()

/turf/proc/fall_apart()
	return

/turf/open/floor/rogue/fall_apart()
	var/turf/remains = break_through()
	if(!isopenspace(remains))
		return
	fire_queue(FIRE_OP_EXTINGUISH, remains)
	SSfire.set_level(remains, 0)

/turf/closed/wall/fall_apart()
	var/turf/above = GET_TURF_ABOVE(src)
	dismantle_wall()
	var/turf/remains = locate(x, y, z)
	if(remains.is_loose_timber())
		remains.fall_apart()
	above?.collapse_loose_timber()

/turf/proc/is_loose_timber()
	return FALSE

/turf/open/floor/rogue/is_loose_timber()
	return is_timber() && isopenturf(GET_TURF_BELOW(src)) && !get_break_obstacle()

/turf/closed/wall/is_loose_timber()
	return burn_power > 0 && isopenturf(GET_TURF_BELOW(src))

/turf/proc/get_loose_span()
	if(!is_loose_timber())
		return
	var/list/span = list()
	span[src] = TRUE
	for(var/i = 1, i <= length(span), i++)
		var/turf/piece = span[i]
		for(var/dir in GLOB.cardinals)
			var/turf/beside = get_step(piece, dir)
			if(!beside || span[beside] || isopenspace(beside))
				continue
			if(!beside.is_loose_timber())
				return
			span[beside] = TRUE
	return span

/turf/proc/collapse_loose_timber()
	for(var/dir in list(0) + GLOB.cardinals)
		var/turf/start = dir ? get_step(src, dir) : src
		var/list/span = start?.get_loose_span()
		for(var/turf/piece as anything in span)
			if(piece.is_loose_timber())
				piece.fall_apart()

/turf/open/floor/carpet/burn_tile()
	scorch()

/turf/open/floor/proc/scorch()
	if(burnt)
		return
	burnt = TRUE
	burn_power = 0
	add_atom_colour(FIRE_SCORCH_COLOR, FIXED_COLOUR_PRIORITY)

/turf/open/floor/proc/unscorch()
	if(!burnt)
		return
	burnt = FALSE
	remove_atom_colour(FIXED_COLOUR_PRIORITY, FIRE_SCORCH_COLOR)

/turf/proc/die_to_embers()
	return

/turf/closed/wall/die_to_embers()
	if(burn_power <= 0)
		return
	var/list/state = call_ext(IMPOSSIBLE_RUST, "byond:fire_at")(x, y, z)
	if(islist(state) && state[2] <= burn_power * FIRE_CHARRED)
		burn_tile()
