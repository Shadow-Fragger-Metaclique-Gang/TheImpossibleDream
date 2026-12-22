/datum/stat_growth
	var/list/points = list()
	var/list/missed = list()
	var/list/offers
	var/list/spotted
	var/rolled_day = -1

/datum/mind
	var/datum/stat_growth/stat_growth

/proc/horde_growth_stats()
	var/static/list/stats = list(STATKEY_STR, STATKEY_PER, STATKEY_INT, STATKEY_CON, STATKEY_WIL, STATKEY_SPD)
	return stats

/proc/horde_means_stat(means)
	var/skill = horde_means_skill(means)
	if(!skill)
		return null
	if(ispath(skill, /datum/skill/magic))
		return STATKEY_INT
	if(skill == /datum/skill/combat/bows || skill == /datum/skill/combat/crossbows || skill == /datum/skill/combat/slings)
		return STATKEY_PER
	return STATKEY_STR

/mob/proc/earn_stat(stat, amount)
	return

/mob/living/earn_stat(stat, amount)
	if(!stat || amount <= 0 || !ckey || !mind || !SShorde.enabled)
		return
	if(!mind.stat_growth)
		mind.stat_growth = new
	mind.stat_growth.points[stat] += amount * (1 + mind.stat_growth.missed[stat] / 10)

/datum/controller/subsystem/horde/proc/growth_chance(points)
	return points > 0 ? 100 * (1 - NUM_E ** (-points * growth_rate)) : 0

/datum/stat_growth/proc/roll_night()
	if(rolled_day == GLOB.dayspassed)
		return
	rolled_day = GLOB.dayspassed
	offers = null
	for(var/stat in horde_growth_stats())
		if(prob(SShorde.growth_chance(points[stat])))
			LAZYADD(offers, stat)

/datum/stat_growth/proc/take(mob/living/dreamer, stat)
	if(!(stat in offers))
		return FALSE
	dreamer.change_stat(stat, 1)
	for(var/other in offers)
		if(other != stat)
			missed[other] += 1
	points = list()
	offers = null
	spotted = null
	return TRUE

/mob/proc/spot_mob(mob/living/seen)
	return

/mob/living/spot_mob(mob/living/seen)
	if(!ckey || !mind || !SShorde.enabled || !isliving(seen) || seen == src || seen.stat == DEAD || !seen.has_ai_brain())
		return
	if(seen.ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET) == src || mind.stat_growth?.spotted?[REF(seen)] || faction_check_mob(seen))
		return
	earn_stat(STATKEY_PER, GROWTH_SPOT)
	LAZYSET(mind.stat_growth.spotted, REF(seen), TRUE)
