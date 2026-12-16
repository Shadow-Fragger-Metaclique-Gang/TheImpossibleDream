/proc/get_stat_roll(stat_value, skill_value, return_mod = FALSE)
	if(return_mod)
		return STAT_MOD(stat_value) + skill_value
	return rand(1, 20) + STAT_MOD(stat_value) + skill_value

/proc/get_stat_target(stat_value, skill_value = 0)
	return STATIC_DEFENSE_ROLL + STAT_MOD(stat_value) + skill_value

GLOBAL_LIST_INIT(skill_combat_bonus, list(0, 1, 2, 3, 5, 7, 9))

/proc/skill_combat_bonus(level)
	level = clamp(level, 0, length(GLOB.skill_combat_bonus) - 1)
	var/low = floor(level)
	if(low == level)
		return GLOB.skill_combat_bonus[low + 1]
	return floor(GLOB.skill_combat_bonus[low + 1] + (GLOB.skill_combat_bonus[low + 2] - GLOB.skill_combat_bonus[low + 1]) * (level - low))

/proc/contest_won(natural, total, target, ties_win = FALSE)
	if(natural >= 20)
		return TRUE
	if(natural <= 1)
		return FALSE
	return ties_win ? total >= target : total > target

/proc/get_stamina_cost(obj/item/I, mob/living/user)
	if(!I || !user)
		return 0
	var/rmb_stam_penalty = 0
	if(istype(user.rmb_intent, /datum/rmb_intent/strong))
		rmb_stam_penalty = round(EXTRA_STAMDRAIN_SWIFSTRONG * (1 - (user.STASTR / 100)), 1)
	if(istype(user.rmb_intent, /datum/rmb_intent/swift))
		if(user.used_intent.clickcd > CLICK_CD_INTENTCAP)
			rmb_stam_penalty = round(EXTRA_STAMDRAIN_SWIFSTRONG * (1 - (user.STASPD / 100)), 1)
	var/stamina_drain = 0
	if(user.used_intent)
		stamina_drain = user.used_intent.releasedrain + rmb_stam_penalty
	else
		stamina_drain = 1 + rmb_stam_penalty
	stamina_drain += max(I.wbalance + I.wlength, 0)
	if(I.minstr)
		var/used_str = user.STASTR
		if(iscarbon(user))
			var/mob/living/carbon/C = user
			if(C.domhand)
				used_str = C.get_str_arms(C.used_hand)
		var/effective_minstr = I.minstr
		if(I.wielded)
			effective_minstr = max(I.minstr / 2, 1)
		if(used_str < effective_minstr)
			stamina_drain += (effective_minstr - used_str) * 2
	return stamina_drain
