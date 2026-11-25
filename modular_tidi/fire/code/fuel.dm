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

/turf/proc/fire_catch_chance()
	if(burn_power <= 0 || liquid_douse_depth())
		return 0
	var/chance = clamp(spread_chance, 0, FIRE_MAX_SPREAD)
	if(SSfire.last_rain && outdoor_effect && !outdoor_effect.weatherproof)
		chance /= 2
	return chance
