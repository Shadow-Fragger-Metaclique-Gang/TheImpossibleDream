/mob/living/proc/fatal_pool()
	return health <= 0 ? HARM_SURFACE : null

/mob/living/carbon/fatal_pool()
	if(health > HEALTH_THRESHOLD_DEAD)
		return null
	return toxloss >= oxyloss ? HARM_TOXIN : HARM_SUFFOCATION

/mob/living/proc/resolve_killer()
	var/datum/damage_record/record = damage_record
	if(!record)
		return
	if(record.resolved)
		record.resolved = FALSE
		return
	record.killer = null
	record.assists = null
	record.fatal_wound = null
	record.killed_with = null
	record.death_cause = null
	if(record.live_at == world.time)
		record.credit_progress(src)
	if(record.live_at != world.time || record.provisional)
		record.close_hit(src)
		record.cause = null
		record.delivered_by = null
	record.forget_healed(src)
	var/pool = fatal_pool()
	var/datum/harm_source/self = get_harm_source()
	var/datum/harm_source/culprit = proven_harm_source()
	if(suiciding)
		culprit = self
		record.death_cause = "suicide"
		record.killed_with = "suicide"
	else if(culprit)
		record.death_cause = record.cause || record.live_wound_label || (istext(record.means) ? record.means : "hit")
		record.killed_with = record.means
		record.fatal_wound = record.live_wound
	else
		culprit = find_lingering_culprit(pool)
	record.self_kill = culprit == self
	record.killer = record.self_kill ? null : culprit
	record.largest_means = (pool && record.largest_entry(pool)?.means) || record.killed_with
	switch(pool)
		if(HARM_TOXIN)
			record.death_type = "toxins"
		if(HARM_SUFFOCATION)
			record.death_type = "suffocation"
		if(HARM_SURFACE)
			record.death_type = "damage"
		else
			record.death_type = iscarbon(src) && blood_volume <= 0 ? "blood loss" : "instant"
	for(var/datum/harm_entry/entry as anything in record.entries)
		if(entry.source == self || entry.source == record.killer)
			continue
		if(record.self_kill && world.time - entry.last_hit > ASSIST_WINDOW)
			continue
		LAZYOR(record.assists, entry.source)
	if(!record.self_kill)
		for(var/datum/wound/wound as anything in get_wounds())
			var/datum/harm_source/helper = wound?.harm_source
			if(!helper || helper == self || helper == record.killer || (!wound.critical && !wound.bleed_rate))
				continue
			LAZYOR(record.assists, helper)
	if(record.hit_open && record.striker != src)
		SScombat_telemetry.log_hit(src, record, TRUE)
	if(record.killer || record.self_kill || record.assists)
		SScombat_telemetry.log_death(src, record)
	record.reset_hit()
	record.final_entries = record.entries.Copy()
	record.forget_all()
	record.live_at = -1
	record.live_wound = null
	record.fatal_wound = null

/mob/living/proc/find_lingering_culprit(pool)
	RETURN_TYPE(/datum/harm_source)
	var/datum/damage_record/record = damage_record
	var/unexplained = 0
	var/datum/harm_entry/largest
	if(pool == HARM_TOXIN || pool == HARM_SUFFOCATION)
		unexplained = (pool == HARM_TOXIN ? toxloss : oxyloss) - record.pool_totals[pool]
		largest = record.largest_entry(pool)
	var/datum/wound/worst
	if(pool != HARM_TOXIN && blood_volume <= BLOOD_VOLUME_SURVIVE && !HAS_TRAIT(src, TRAIT_BLOODLOSS_IMMUNE))
		worst = bloodiest_wound()
		if(worst)
			record.death_cause = "blood loss"
	if(!worst && largest && largest.amounts[pool] >= unexplained)
		record.death_cause = pool == HARM_TOXIN ? "toxins" : "suffocation"
		record.killed_with = largest.means
		return largest.source
	if(!worst && (pool != HARM_TOXIN || lost_liver()))
		worst = worst_wound()
		if(worst)
			record.death_cause = pool == HARM_TOXIN ? "liver failure" : worst.name
	var/datum/harm_source/culprit
	if(worst)
		record.fatal_wound = worst
		record.killed_with = worst.harm_means
		culprit = worst.harm_source
	else if(pool == HARM_TOXIN)
		record.death_cause = "toxins"
		record.killed_with = "toxins"
		culprit = get_harm_source()
	else
		var/datum/harm_entry/newest = record.newest_entry()
		if(newest)
			record.death_cause = "injuries"
			record.killed_with = newest.means
			culprit = newest.source
	if(culprit && unexplained > 0)
		record.credit(culprit, record.killed_with, pool, unexplained)
	return culprit

/mob/living/proc/lost_liver()
	return FALSE

/mob/living/carbon/lost_liver()
	return vital_organ_lost(ORGAN_SLOT_LIVER)

/mob/living/proc/worst_wound()
	RETURN_TYPE(/datum/wound)
	var/datum/wound/worst
	for(var/datum/wound/wound as anything in get_wounds())
		if(!wound?.harm_source || (!wound.critical && !wound.bleed_rate))
			continue
		if(!worst || wound.severity > worst.severity || (wound.severity == worst.severity && wound.bleed_rate > worst.bleed_rate))
			worst = wound
	return worst
