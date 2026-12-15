/datum/map_adjustment/template/hordemode
	map_file_name = "hordemode.dmm"
	realm_name = "The Last Townhouse"
	forced_job = /datum/job/roguetown/adventurer
	slot_adjust = list(
		/datum/job/roguetown/adventurer = -1,
	)

/datum/map_adjustment/template/hordemode/on_mapping_init()
	SSgamemode.allow_vote = FALSE
	SSgamemode.halted_storyteller = TRUE
	SShorde.enabled = TRUE
