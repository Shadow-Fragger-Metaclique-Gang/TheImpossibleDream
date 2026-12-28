/datum/harm_entry
	var/datum/harm_source/source
	var/means
	var/list/amounts = list(0, 0, 0)
	var/last_hit = 0

/datum/harm_entry/New(datum/harm_source/new_source, new_means)
	source = new_source
	means = new_means

/datum/harm_entry/proc/total()
	return amounts[HARM_TOXIN] + amounts[HARM_SUFFOCATION] + amounts[HARM_SURFACE]

/datum/damage_record/proc/credit(datum/harm_source/culprit, harm_means, pool, amount)
	var/datum/harm_entry/entry
	for(var/datum/harm_entry/known as anything in entries)
		if(known.source == culprit && known.means == harm_means)
			entry = known
			break
	if(!entry)
		entry = new(culprit, harm_means)
		entries += entry
	entry.amounts[pool] += amount
	entry.last_hit = world.time
	pool_totals[pool] += amount

/datum/damage_record/proc/forget_healed(mob/living/victim)
	if(!length(entries))
		return
	forget_pool(HARM_TOXIN, victim.toxloss)
	forget_pool(HARM_SUFFOCATION, victim.oxyloss)
	forget_pool(HARM_SURFACE, victim.surface_damage())

/datum/damage_record/proc/forget_pool(pool, remaining)
	var/healed = pool_totals[pool] - remaining
	while(healed > DAMAGE_PRECISION)
		var/datum/harm_entry/oldest
		for(var/datum/harm_entry/entry as anything in entries)
			if(entry.amounts[pool] > 0 && (!oldest || entry.last_hit < oldest.last_hit))
				oldest = entry
		if(!oldest)
			pool_totals[pool] = 0
			return
		var/paid = min(oldest.amounts[pool], healed)
		healed -= paid
		pool_totals[pool] -= paid
		oldest.amounts[pool] -= paid
		if(oldest.total() < DAMAGE_PRECISION)
			entries -= oldest

/datum/damage_record/proc/forget_all()
	entries.Cut()
	pool_totals[HARM_TOXIN] = 0
	pool_totals[HARM_SUFFOCATION] = 0
	pool_totals[HARM_SURFACE] = 0

/datum/damage_record/proc/harm_from(datum/harm_source/culprit)
	. = 0
	for(var/datum/harm_entry/entry as anything in entries)
		if(entry.source == culprit)
			. += entry.total()

/datum/damage_record/proc/last_harm_from(datum/harm_source/culprit)
	for(var/datum/harm_entry/entry as anything in entries)
		if(entry.source == culprit && entry.last_hit > .)
			. = entry.last_hit

/datum/damage_record/proc/largest_entry(pool)
	RETURN_TYPE(/datum/harm_entry)
	var/datum/harm_entry/largest
	for(var/datum/harm_entry/entry as anything in entries)
		if(entry.amounts[pool] > (largest ? largest.amounts[pool] : 0))
			largest = entry
	return largest

/datum/damage_record/proc/newest_entry()
	RETURN_TYPE(/datum/harm_entry)
	var/datum/harm_entry/newest
	for(var/datum/harm_entry/entry as anything in entries)
		if(!newest || entry.last_hit > newest.last_hit)
			newest = entry
	return newest
