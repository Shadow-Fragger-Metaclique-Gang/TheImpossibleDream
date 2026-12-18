/mob/living/proc/dying_oxy_mult()
	return 1

/mob/living/carbon/dying_oxy_mult()
	if(vital_organ_lost(ORGAN_SLOT_HEART) || vital_organ_lost(ORGAN_SLOT_BRAIN) || vital_organ_lost(ORGAN_SLOT_LUNGS))
		return 1
	if(is_dying_crit())
		var/depth = clamp((crit_threshold - health) / (crit_threshold - HEALTH_THRESHOLD_DEAD), 0, 1)
		return OXY_TAPER_CRIT_MULT + (OXY_TAPER_DEATH_MULT - OXY_TAPER_CRIT_MULT) * depth
	return OXY_TAPER_PRECRIT_MIN + (1 - OXY_TAPER_PRECRIT_MIN) * clamp(health / maxHealth, 0, 1)

/mob/living/carbon/proc/vital_organ_lost(slot)
	if(!species_has_organ(slot))
		return FALSE
	var/obj/item/organ/vital = getorganslot(slot)
	return !vital || (vital.organ_flags & ORGAN_FAILING)

/mob/living/carbon/proc/is_dying_crit()
	if(health <= crit_threshold || getOxyLoss() > 75 || HAS_TRAIT(src, TRAIT_BP_CRASH))
		return TRUE
	return blood_volume <= BLOOD_VOLUME_SURVIVE && !HAS_TRAIT(src, TRAIT_BLOODLOSS_IMMUNE)

/mob/living/proc/adjust_dying_oxyloss(amount, updating_health = TRUE, forced = FALSE)
	if(amount > 0)
		amount *= dying_oxy_mult()
	return adjustOxyLoss(amount, updating_health, forced)
