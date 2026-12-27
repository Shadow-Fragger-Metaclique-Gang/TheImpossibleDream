GLOBAL_LIST_INIT(month_temperatures, list(8, 12, 16, 21, 25, 23, 17, 11, 6, 1, -5, -2))
GLOBAL_LIST_INIT(tod_temperatures, list("day" = 0, "dawn" = -6, "dusk" = -4, "night" = -8))

SUBSYSTEM_DEF(climate)
	name = "Climate"
	flags = SS_BACKGROUND
	wait = 10 SECONDS
	runlevels = RUNLEVEL_LOBBY | RUNLEVEL_SETUP | RUNLEVEL_GAME
	var/outdoors = HOUSE_TEMPERATURE
	var/indoors = HOUSE_TEMPERATURE
	var/water = CAVE_TEMPERATURE

/datum/controller/subsystem/climate/Initialize(start_timeofday)
	update_climate()
	return ..()

/datum/controller/subsystem/climate/fire(resumed = FALSE)
	update_climate()

/datum/controller/subsystem/climate/stat_entry(msg)
	return ..("outdoors:[round(outdoors, 0.1)]C|indoors:[round(indoors, 0.1)]C|water:[round(water, 0.1)]C")

/datum/controller/subsystem/climate/proc/update_climate()
	var/season_heat = GLOB.month_temperatures[get_current_month()]
	var/still_air = season_heat + (GLOB.tod ? GLOB.tod_temperatures[GLOB.tod] : 0)
	indoors = HOUSE_TEMPERATURE + (still_air - HOUSE_TEMPERATURE) * HOUSE_DRAFT
	water = clamp(season_heat - 3, 1, 20)
	var/datum/particle_weather/weather = SSParticleWeather.runningWeather
	outdoors = still_air + (weather?.running ? weather.temperature_shift : 0)

/area
	var/air_temperature
	var/temperature_shift = 0

/area/rogue/under
	air_temperature = CAVE_TEMPERATURE

/area/rogue/under/cavelava
	air_temperature = 28

/area/rogue/underworld
	air_temperature = 22

/area/rogue/outdoors/mountains
	temperature_shift = -4

/area/rogue/indoors/shelter/mountains
	temperature_shift = -2

/area/proc/get_air_temperature()
	if(!isnull(air_temperature))
		return air_temperature
	return (outdoors ? SSclimate.outdoors : SSclimate.indoors) + temperature_shift

/datum/particle_weather
	var/temperature_shift = 0
	var/soaking = 0

/datum/particle_weather/rain_gentle
	temperature_shift = -3
	soaking = 4

/datum/particle_weather/rain_storm
	temperature_shift = -5
	soaking = 12

/datum/particle_weather/blood_rain_gentle
	temperature_shift = -3
	soaking = 4

/datum/particle_weather/blood_rain_storm
	temperature_shift = -5
	soaking = 12

/datum/particle_weather/hail
	temperature_shift = -6
	soaking = 2

/datum/particle_weather/snow_gentle
	temperature_shift = -3
	soaking = 1

/datum/particle_weather/snow_storm
	temperature_shift = -8
	soaking = 3

/datum/particle_weather/fog
	temperature_shift = -2
