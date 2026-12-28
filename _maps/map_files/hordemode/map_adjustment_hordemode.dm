/datum/map_adjustment/template/hordemode
	map_file_name = "hordemode.dmm"
	realm_name = "The Last Lodge"
	forced_job = /datum/job/roguetown/adventurer
	slot_adjust = list(
		/datum/job/roguetown/adventurer = -1,
	)

/datum/map_adjustment/template/hordemode/on_mapping_init()
	SSgamemode.allow_vote = FALSE
	SSgamemode.halted_storyteller = TRUE
	SShorde.enabled = TRUE
	SStreasury.set_tax_rate(TAX_CATEGORY_IMPORT_TARIFF, 0)
	SSnightshift.nightshift_dawn_start = 8 HOURS
	SSnightshift.nightshift_day_start = 11 HOURS
	SSnightshift.nightshift_dusk_start = 17 HOURS
	SSnightshift.nightshift_start_time = 20 HOURS
	var/list/sky = list(
		/datum/time_of_day/dawn = 8 HOURS,
		/datum/time_of_day/sunrise = 10.25 HOURS,
		/datum/time_of_day/daytime = 11 HOURS,
		/datum/time_of_day/sunset = 18.5 HOURS,
		/datum/time_of_day/dusk = 19.25 HOURS,
		/datum/time_of_day/midnight = 20 HOURS,
	)
	for(var/datum/time_of_day/phase as anything in SSoutdoor_effects.time_cycle_steps)
		phase.start = sky[phase.type]
