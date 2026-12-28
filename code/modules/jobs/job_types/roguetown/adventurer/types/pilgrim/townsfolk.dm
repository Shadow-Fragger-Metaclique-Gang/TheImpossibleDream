/datum/advclass/proc/is_townsfolk_class()
	return class_select_category == CLASS_CAT_TRADESMAN || class_select_category == CLASS_CAT_PEASANT

/datum/mind/proc/is_townsfolk()
	return assigned_role == "Adventurer" && picked_advclass?.is_townsfolk_class()

/mob/living/carbon/human/proc/looks_like_wanderer()
	if(HAS_TRAIT(src, TRAIT_RESIDENT) || mind?.is_townsfolk())
		return FALSE
	var/datum/job/current_job = SSjob.GetJob(job)
	return current_job?.wanderer_examine

/mob/living/carbon/human/proc/settle_as_townsfolk()
	cmode_music = 'sound/music/cmode/towner/combat_towner.ogg'
	var/list/homes = GLOB.jobspawn_overrides["Townsfolk"]
	if(length(homes))
		var/atom/arrival
		if(!islatejoin)
			for(var/obj/effect/landmark/start/home as anything in shuffle(homes))
				arrival = home
				if(!(locate(/mob/living) in home.loc))
					break
		else if(length(SSjob.latejoin_trackers))
			arrival = pick(SSjob.latejoin_trackers)
		if(arrival)
			forceMove(get_turf(arrival))
	if(islatejoin)
		scom_announce("[real_name] the [advjob] arrives to Pharos.")
	SStreasury.create_bank_account(src)
	ADD_TRAIT(src, TRAIT_WELLKNOWN, ADVENTURER_TRAIT)
	var/static/list/hidden_roles = list(ROLE_VAMPIRE, ROLE_NBEAST, ROLE_BANDIT, ROLE_LICH, ROLE_WRETCH, ROLE_UNBOUND_DEATHKNIGHT)
	var/list/town_positions = get_town_positions()
	for(var/datum/mind/neighbour as anything in SSticker.minds)
		if(!neighbour.is_townsfolk() && !(neighbour.assigned_role in town_positions))
			continue
		if(isnull(mind.special_role) && (neighbour.special_role in hidden_roles))
			continue
		mind.person_knows_me(neighbour)
		mind.i_know_person(neighbour)
	for(var/mob/living/carbon/human/known in GLOB.player_list)
		if(HAS_TRAIT(known, TRAIT_WELLKNOWN))
			mind.person_knows_me(known)
			mind.i_know_person(known)
