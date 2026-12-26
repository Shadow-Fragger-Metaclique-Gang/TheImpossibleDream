/datum/controller/subsystem/ticker/proc/station_clock_elapsed()
	return ((station_clock_held_at || world.time) - round_start_time) * station_time_rate_multiplier

/datum/controller/subsystem/ticker/proc/set_station_clock(target)
	rebase_station_clock(target)
	SSnightshift.check_nightshift()
	SSoutdoor_effects.get_time_of_day()
	for(var/atom/movable/screen/fullscreen/lighting_backdrop/sunlight/sky in SSoutdoor_effects.sunlighting_planes)
		SSoutdoor_effects.transition_sunlight_color(sky)

/datum/controller/subsystem/ticker/proc/rebase_station_clock(target)
	gametime_offset = ((target - station_clock_elapsed()) % (24 HOURS) + 24 HOURS) % (24 HOURS)

/datum/controller/subsystem/ticker/proc/hold_station_clock()
	if(!station_clock_held_at)
		station_clock_held_at = world.time

/datum/controller/subsystem/ticker/proc/release_station_clock()
	if(!station_clock_held_at)
		return
	var/now = station_time()
	station_clock_held_at = 0
	rebase_station_clock(now)

/datum/controller/subsystem/ticker/proc/set_station_clock_rate(new_rate)
	var/now = station_time()
	station_time_rate_multiplier = new_rate
	rebase_station_clock(now)
