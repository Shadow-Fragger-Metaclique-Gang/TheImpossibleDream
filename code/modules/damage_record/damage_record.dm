/mob/living
	var/datum/damage_record/damage_record

/datum/damage_record
	var/list/datum/harm_entry/entries = list()
	var/list/datum/harm_entry/final_entries
	var/list/pool_totals = list(0, 0, 0)
	var/datum/harm_source/last_source

	var/datum/harm_source/source
	var/cause
	var/live_at = -1
	var/measuring = FALSE
	var/measuring_surface = FALSE
	var/toxin_baseline = 0
	var/suffocation_baseline = 0
	var/surface_baseline = 0
	var/means
	var/delivered_by
	var/datum/wound/live_wound
	var/live_wound_label

	var/hit_open = FALSE
	var/hit_locked = FALSE
	var/provisional = FALSE
	var/hit_time = 0
	var/mob/living/striker
	var/datum/weapon
	var/weapon_label
	var/dealt = 0
	var/described = FALSE
	var/raw_damage = 0
	var/reduced_damage = 0
	var/armor_block = 0
	var/armor_penetration
	var/blunted = FALSE
	var/zone
	var/limb_text
	var/armor_text
	var/wounds_text
	var/health_before = 0
	var/damage_before = 0
	var/blood_before = 0
	var/stat_before = CONSCIOUS
	var/was_prone = FALSE
	var/was_grabbed = FALSE
	var/was_exposed = FALSE
	var/was_vulnerable = FALSE

	var/datum/harm_source/killer
	var/list/assists
	var/death_cause
	var/killed_with
	var/datum/wound/fatal_wound
	var/largest_means
	var/death_type
	var/self_kill = FALSE
	var/resolved = FALSE

/datum/damage_record/Destroy(force)
	entries = null
	final_entries = null
	live_wound = null
	fatal_wound = null
	last_source = null
	source = null
	striker = null
	weapon = null
	killer = null
	assists = null
	return ..()

/datum/damage_record/proc/credit_progress(mob/living/victim)
	if(!measuring || !source)
		return
	var/toxin = victim.toxloss - toxin_baseline
	var/suffocation = victim.oxyloss - suffocation_baseline
	var/surface = measuring_surface ? victim.surface_damage() - surface_baseline : 0
	toxin_baseline += toxin
	suffocation_baseline += suffocation
	surface_baseline += surface
	var/gained = max(toxin, 0) + max(suffocation, 0) + max(surface, 0)
	if(gained <= 0)
		return
	dealt += gained
	provisional = FALSE
	if(toxin > 0)
		credit(source, means, HARM_TOXIN, toxin)
	if(suffocation > 0)
		credit(source, means, HARM_SUFFOCATION, suffocation)
	if(surface > 0)
		credit(source, means, HARM_SURFACE, surface)
	victim.earn_stat(STATKEY_CON, gained * GROWTH_DAMAGE_TAKEN)
	if(source != victim.get_harm_source())
		last_source = source
		var/mob/living/dealer = source.get_mob()
		dealer?.earn_stat(horde_means_stat(means), gained * GROWTH_DAMAGE_DEALT)

/datum/damage_record/proc/go_live(mob/living/victim, datum/harm_source/culprit, new_cause, new_means, measured)
	source = culprit
	cause = new_cause
	means = new_means
	delivered_by = null
	live_wound = null
	live_wound_label = null
	provisional = FALSE
	live_at = world.time
	measuring = TRUE
	toxin_baseline = victim.toxloss
	suffocation_baseline = victim.oxyloss
	measuring_surface = measured || isanimal(victim)
	if(measuring_surface)
		surface_baseline = victim.surface_damage()

/datum/damage_record/proc/open_hit(mob/living/victim, mob/living/attacker, weapon_used, locked, unproven)
	if(hit_open)
		if(hit_locked && live_at == world.time)
			return FALSE
		close_hit(victim)
	var/mob/living/responsible = attacker == victim ? victim : attacker.get_harm_owner()
	if(responsible == victim)
		responsible = attacker
	responsible.spot_mob(victim)
	go_live(victim, responsible.get_harm_source(), null, find_harm_means(attacker, weapon_used), TRUE)
	forget_healed(victim)
	hit_open = TRUE
	hit_locked = locked
	provisional = unproven
	hit_time = world.time
	striker = attacker
	if(istext(weapon_used))
		weapon_label = weapon_used
	else
		weapon = weapon_used
	health_before = victim.health
	damage_before = toxin_baseline + suffocation_baseline + surface_baseline
	blood_before = victim.blood_volume
	stat_before = victim.stat
	was_prone = !(victim.mobility_flags & MOBILITY_STAND)
	was_grabbed = !!victim.pulledby
	was_exposed = !!victim.has_status_effect(/datum/status_effect/debuff/exposed)
	was_vulnerable = !!victim.has_status_effect(/datum/status_effect/debuff/vulnerable)
	SScombat_telemetry.open_victims[victim] = TRUE
	return TRUE

/datum/damage_record/proc/describe_hit(mob/living/victim, hit_zone, raw, block, penetration, reduced, was_blunted)
	raw_damage += raw
	reduced_damage += reduced
	if(described)
		return
	described = TRUE
	zone = hit_zone
	armor_block = block
	armor_penetration = penetration
	blunted = was_blunted
	limb_text = SScombat_telemetry.limb_json(victim, hit_zone)
	armor_text = SScombat_telemetry.armor_json(victim, hit_zone)

/datum/damage_record/proc/note_wound(label, datum/wound/wound)
	if(live_at != world.time)
		return
	live_wound = wound
	live_wound_label = label
	if(!hit_open)
		return
	provisional = FALSE
	var/encoded = JSON_LABEL(label)
	wounds_text = wounds_text ? "[wounds_text],[encoded]" : encoded

/datum/damage_record/proc/close_hit(mob/living/victim)
	if(!hit_open)
		return
	credit_progress(victim)
	if(striker != victim && (dealt > 0 || wounds_text || (described && raw_damage > 0 && reduced_damage <= 0)))
		SScombat_telemetry.log_hit(victim, src, FALSE)
	reset_hit()

/datum/damage_record/proc/reset_hit()
	hit_open = FALSE
	hit_locked = FALSE
	measuring = FALSE
	striker = null
	weapon = null
	weapon_label = null
	dealt = 0
	described = FALSE
	raw_damage = 0
	reduced_damage = 0
	armor_block = 0
	armor_penetration = null
	blunted = FALSE
	zone = null
	limb_text = null
	armor_text = null
	wounds_text = null

/mob/living/proc/surface_damage()
	return getBruteLoss() + getFireLoss() + cloneloss

/mob/living/proc/total_damage()
	return surface_damage() + toxloss + oxyloss

/mob/living/proc/live_harm_source()
	RETURN_TYPE(/datum/harm_source)
	if(damage_record?.live_at != world.time)
		return null
	return damage_record.source

/mob/living/proc/proven_harm_source()
	RETURN_TYPE(/datum/harm_source)
	return damage_record?.provisional ? null : live_harm_source()

/mob/living/proc/start_harm(datum/culprit, weapon_used, locked = FALSE, unproven = FALSE)
	if(stat == DEAD || QDELETED(src) || (status_flags & GODMODE))
		return FALSE
	var/mob/living/attacker = find_harm_attacker(culprit)
	if(!attacker)
		return FALSE
	if(attacker == src && live_harm_source())
		return FALSE
	if(!damage_record)
		damage_record = new
	return damage_record.open_hit(src, attacker, weapon_used, locked, unproven)

/mob/living/proc/strangled_by(mob/living/strangler, weapon_used)
	if(start_harm(strangler, weapon_used || "strangling"))
		damage_record.cause = "strangling"

/mob/living/proc/describe_harm(hit_zone, raw, block, penetration, reduced, was_blunted = FALSE)
	if(!damage_record?.hit_open || damage_record.live_at != world.time)
		return
	damage_record.describe_hit(src, hit_zone, raw, block, penetration, reduced, was_blunted)

/mob/living/proc/finish_harm(mob/living/attacker)
	if(!damage_record?.hit_open || damage_record.striker != attacker || damage_record.live_at != world.time)
		return
	damage_record.close_hit(src)

/mob/living/proc/end_harm(mob/living/attacker)
	finish_harm(attacker)
	pause_harm()

/mob/living/proc/pass_shock_blame(mob/living/conductor)
	if(!start_harm(conductor.damage_record?.striker, "shock", TRUE))
		face_hazard("shock")

/mob/living/proc/resume_harm(datum/harm_source/culprit, new_cause, new_means, measured = TRUE)
	if(!culprit || stat == DEAD || QDELETED(src))
		return FALSE
	if(!damage_record)
		damage_record = new
	damage_record.close_hit(src)
	damage_record.go_live(src, culprit, new_cause, new_means || new_cause, measured)
	return TRUE

/mob/living/proc/resume_wound_harm(datum/wound/wound, new_cause, measured = TRUE)
	if(!resume_harm(wound?.harm_source, new_cause, wound?.harm_means, measured))
		return FALSE
	damage_record.live_wound = wound
	return TRUE

/mob/living/proc/bloodiest_wound()
	RETURN_TYPE(/datum/wound)
	var/datum/wound/worst
	for(var/datum/wound/wound as anything in get_wounds())
		if(!wound?.harm_source || (!wound.blood_spilled && !wound.bleed_rate))
			continue
		if(!worst || wound.blood_spilled > worst.blood_spilled || (wound.blood_spilled == worst.blood_spilled && wound.bleed_rate > worst.bleed_rate))
			worst = wound
	return worst

/mob/living/proc/blame_blood_loss()
	return damage_record && resume_wound_harm(bloodiest_wound(), "blood loss")

/mob/living/proc/pause_harm()
	if(!damage_record || damage_record.hit_open)
		return
	damage_record.credit_progress(src)
	damage_record.measuring = FALSE
	damage_record.dealt = 0
	damage_record.live_at = -1
	damage_record.live_wound = null

/mob/living/proc/face_hazard(hazard)
	return resume_harm(get_harm_source(), hazard)

/mob/living/proc/caught_in_explosion(mob/living/bomber)
	if(!start_harm(bomber, "explosion", TRUE))
		face_hazard("explosion")

/mob/living/proc/limb_struck(obj/item/bodypart/limb, mob/living/user, damage, hit_zone, raw, block, was_blunted, obj/item/weapon_used)
	if(damage_record?.live_at == world.time && (!user || damage_record.hit_locked || damage_record.striker == user))
		damage_record.credit_progress(src)
		if(user && damage_record.hit_open && !damage_record.described)
			describe_blow(hit_zone, raw || damage, block, damage, was_blunted)
		return
	if(!user)
		return
	if(damage_record?.hit_open)
		damage_record.surface_baseline += damage
	if(!start_harm(user, weapon_used))
		return
	damage_record.surface_baseline -= damage
	damage_record.damage_before -= damage
	describe_blow(hit_zone, raw || damage, block, damage, was_blunted)

/mob/living/proc/describe_blow(hit_zone, raw, block, damage, was_blunted)
	describe_harm(hit_zone, raw, block, null, damage, was_blunted)
	if(!block)
		damage_record.armor_text = null

/mob/living/proc/adopt_damage_record(mob/living/former, dying = FALSE)
	if(!former.damage_record)
		return
	if(!dying)
		former.damage_record.close_hit(former)
	else if(former.stat != DEAD)
		former.resolve_killer()
	former.damage_record.resolved = dying
	damage_record = former.damage_record
	former.damage_record = null

/mob/living/proc/clear_damage_record()
	if(!damage_record)
		return
	damage_record.close_hit(src)
	damage_record.forget_all()
	damage_record.live_at = -1
	damage_record.resolved = FALSE
	damage_record.final_entries = null
	damage_record.killer = null
	damage_record.assists = null
	damage_record.last_source = null
	damage_record.self_kill = FALSE
	damage_record.death_cause = null
	damage_record.killed_with = null
	damage_record.death_type = null

/mob/living/proc/was_killed_by(mob/living/suspect)
	return suspect && damage_record?.killer && damage_record.killer == suspect.get_harm_source()
