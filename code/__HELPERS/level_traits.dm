// Helpers for checking whether a z-level conforms to a specific requirement

// Basic levels
#define is_centcom_level(z) SSmapping.level_trait(z, ZTRAIT_CENTCOM)

#define is_station_level(z) SSmapping.level_trait(z, ZTRAIT_STATION)

#define is_mining_level(z) SSmapping.level_trait(z, ZTRAIT_MINING)

#define is_reserved_level(z) SSmapping.level_trait(z, ZTRAIT_RESERVED)

#define is_away_level(z) SSmapping.level_trait(z, ZTRAIT_AWAY)

/proc/stacked_levels(turf/start)
	var/list/levels = list()
	for(var/turf/lower = start; lower; lower = get_step_multiz(lower, DOWN))
		levels.Insert(1, lower.z)
	for(var/turf/upper = get_step_multiz(start, UP); upper; upper = get_step_multiz(upper, UP))
		levels += upper.z
	return levels
