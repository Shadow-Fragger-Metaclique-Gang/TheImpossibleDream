/turf/open/floor/rogue
	burn_power = 0
	spread_chance = 0

/turf/open/floor/rogue/wood
	burn_power = 15
	spread_chance = 3

/turf/open/floor/rogue/woodturned
	burn_power = 15
	spread_chance = 3

/turf/open/floor/rogue/ruinedwood
	burn_power = 15
	spread_chance = 3

/turf/open/floor/rogue/twig
	burn_power = 15
	spread_chance = 3

/turf/open/floor/rogue/carpet
	burn_power = 15
	spread_chance = 15

/turf/open/floor/rogue/hay
	burn_power = 6
	spread_chance = 15

/turf/open/floor/rogue/grass
	burn_power = 6
	spread_chance = 15

/turf/open/floor/rogue/grasscold
	burn_power = 6
	spread_chance = 15

/turf/open/floor/rogue/grassred
	burn_power = 6
	spread_chance = 15

/turf/open/floor/rogue/grassyel
	burn_power = 6
	spread_chance = 15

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
	turf_destruction("fire")

/turf/open/floor/rogue/burn_tile()
	scorch()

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
