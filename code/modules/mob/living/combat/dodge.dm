#define FIND_DODGE_TURF(dodge_turf, attacker) \
	var/turf/dodge_turf = fixedeye ? get_step(src, turn(dir, 180)) : null; \
	if(!check_dodge_turf(dodge_turf)) { \
		dodge_turf = dodge_turf_away_from(attacker); \
	}

/mob/living/simple_animal
	// Pseudo dodge expert system for simple animals that let you exhausts them with normal attacks
	var/dodge_fatigue = 0
	var/dodge_fatigue_updated = 0
	var/winded_until = 0

/mob/living/simple_animal/proc/is_winded()
	return world.time < winded_until

/mob/living/simple_animal/proc/current_dodge_fatigue()
	if(dodge_fatigue <= 0)
		return 0
	var/idle = world.time - dodge_fatigue_updated - SIMPLEMOB_DODGE_RECOVERY_DELAY
	if(idle <= 0)
		return dodge_fatigue
	dodge_fatigue = max(0, dodge_fatigue - round((idle / 10) * SIMPLEMOB_DODGE_FATIGUE_REGEN, 1))
	dodge_fatigue_updated = world.time
	return dodge_fatigue

/mob/living/simple_animal/proc/spend_dodge_reserve()
	dodge_fatigue = min(current_dodge_fatigue() + SIMPLEMOB_DODGE_FATIGUE_PER_DODGE, SIMPLEMOB_DODGE_FATIGUE_MAX)
	dodge_fatigue_updated = world.time
	if(dodge_fatigue < SIMPLEMOB_DODGE_FATIGUE_MAX)
		return
	winded_until = world.time + SIMPLEMOB_WINDED_DURATION
	dodge_fatigue = 0
	visible_message(span_boldwarning("[src] is winded!"))
	balloon_alert_to_viewers("<font color='#ff3b3b'>winded!</font>")

/mob/living/proc/attempt_dodge(datum/intent/attack_intent, mob/living/user)
	if(pulledby || pulling)
		return FALSE
	if(isanimal(src))
		var/mob/living/simple_animal/beast = src
		if(beast.is_winded())
			return FALSE
	if(has_status_effect(/datum/status_effect/debuff/riposted) || has_status_effect(/datum/status_effect/debuff/exposed) || has_status_effect(/datum/status_effect/debuff/vulnerable))
		return FALSE
	var/recovering = dodgetime > 0 ? clamp(1 - ((world.time - last_dodge) / dodgetime), 0, 1) : 0
	last_dodge = world.time
	if(loc == user.loc || !candodge || HAS_TRAIT(src, TRAIT_NODEF) || (attack_intent && !attack_intent.candodge))
		return FALSE
	FIND_DODGE_TURF(dodge_turf, user)
	if(!dodge_turf)
		to_chat(src, span_boldwarning("There's nowhere to dodge to!"))
		return FALSE
	if(!do_dodge(user, dodge_turf, recovering))
		return FALSE
	flash_fullscreen("blackflash2")
	earn_stat(STATKEY_SPD, GROWTH_DODGE)
	user.aftermiss()
	return TRUE

/mob/living/simple_animal/hostile/retaliate/rogue/mudcrab/cabbit/undead/attempt_dodge(datum/intent/attack_intent, mob/living/user)
	if(pulledby || pulling)
		return FALSE
	if(has_status_effect(/datum/status_effect/debuff/riposted))
		return FALSE
	if(has_status_effect(/datum/status_effect/debuff/exposed) || has_status_effect(/datum/status_effect/debuff/vulnerable))
		return FALSE
	if(src.loc == user.loc)
		return FALSE
	if(attack_intent && !attack_intent.candodge)
		return FALSE
	if(HAS_TRAIT(src, TRAIT_NODEF))
		return FALSE
	if(!candodge)
		return FALSE

	FIND_DODGE_TURF(turfy, user)
	if(!turfy)
		to_chat(src, span_boldwarning("There's nowhere to dodge to!"))
		return FALSE

	if(!prob(dodge_prob - ((dodgetime > 0 ? clamp(1 - ((world.time - last_dodge) / dodgetime), 0, 1) : 0) * SIMPLEMOB_DODGE_RECOVERY_PENALTY)))
		return FALSE

	last_dodge = world.time
	dodgecd = TRUE
	playsound(src, 'sound/combat/dodge.ogg', 100, FALSE)

	if(!HAS_TRAIT(src, TRAIT_DODGE_NO_MOVE))
		throw_at(turfy, 1, 2, src, FALSE)

	src.visible_message(span_warning("<b>[src]</b> nimbly dodges [user]'s attack!"))
	flash_fullscreen("blackflash2")
	user.aftermiss()

	dodgecd = FALSE
	return TRUE

/mob/living/proc/check_dodge_turf(turf/check_turf)
	if(!check_turf)
		return FALSE
	if(check_turf.density)
		return FALSE
	for(var/atom/movable/AM in check_turf.contents)
		if(AM.density)
			return FALSE
	return TRUE

/mob/living/proc/dodge_turf_away_from(atom/threat)
	var/dx = x - threat.x
	var/dy = y - threat.y
	var/away_dirs = ALL_CARDINALS & ~(abs(dx) < abs(dy) ? (dy > 0 ? SOUTH : NORTH) : (dx > 0 ? WEST : EAST))
	var/turf/chosen
	var/open_turfs = 0
	for(var/dodge_dir in GLOB.cardinals)
		if(!(away_dirs & dodge_dir))
			continue
		var/turf/candidate = get_step(src, dodge_dir)
		if(check_dodge_turf(candidate) && rand(1, ++open_turfs) == 1)
			chosen = candidate
	return chosen

/mob/living/proc/combat_sidestep(atom/target, list/offsets, prefer_flank = FALSE)
	if(QDELETED(target) || !isturf(loc) || !isturf(target.loc))
		return FALSE
	if(!(mobility_flags & MOBILITY_STAND))
		return FALSE
	var/target_dir = get_dir(src, target)
	if(!target_dir)
		return FALSE
	var/static/list/lateral_offsets = list(-90, -45, 45, 90)
	if(!length(offsets))
		offsets = lateral_offsets
	var/list/candidates = list()
	for(var/offset in offsets)
		var/turf/candidate = get_step(src, turn(target_dir, offset))
		if(check_dodge_turf(candidate))
			candidates += candidate
	if(!length(candidates))
		return FALSE
	if(prefer_flank && ismob(target))
		var/mob/victim = target
		var/list/frontal = list(victim.dir, turn(victim.dir, 45), turn(victim.dir, -45))
		var/list/flanking = list()
		for(var/turf/candidate as anything in candidates)
			if(!(get_dir(victim, candidate) in frontal))
				flanking += candidate
		if(length(flanking))
			candidates = flanking
	var/turf/step_to = pick(candidates)
	var/was_fixedeye = fixedeye
	tempfixeye = TRUE
	nodirchange = TRUE
	fixedeye = TRUE
	var/moved = Move(step_to, get_dir(src, step_to))
	nodirchange = FALSE
	tempfixeye = FALSE
	fixedeye = was_fixedeye
	face_atom(target)
	if(moved)
		ai_advance_movement_cooldown()
	return TRUE

/mob/living/proc/do_dodge(mob/living/attacker, turf/dodge_turf, recovering = 0)
	if(dodgecd || stamina >= max_stamina)
		return FALSE
	if(client)
		log_combat(src, attacker, "dodged against")
	var/mob/living/carbon/human/attacker_human = ishuman(attacker) ? attacker : null
	var/obj/item/attacker_weapon = attacker_human?.get_used_held_item()
	var/datum/intent/attack_intent = attacker.used_intent
	var/expert_dodge = FALSE
	var/expert_ignored = FALSE
	var/skill_gap = 0
	if(ishuman(src))
		var/mob/living/carbon/human/defender = src
		var/has_expert_trait = HAS_TRAIT(src, TRAIT_DODGEEXPERT)
		var/unseen = !can_see_cone(attacker)
		if(unseen && !has_expert_trait)
			return FALSE
		if(defender.legcuffed)
			Knockdown(1)
			drop_all_held_items()
			to_chat(src, span_warning("I can't dodge with my legs bound! I'm knocked down!"))
			return FALSE
		if(!defender.check_armor_skill())
			to_chat(src, span_warning("I can't dodge in such ill-fitting armor!"))
			return FALSE
		var/obj/item/mainhand = get_active_held_item()
		expert_dodge = has_expert_trait && defender.check_dodge_skill(FALSE)
		expert_ignored = unseen
		if(expert_dodge)
			skill_gap = get_wskill(mainhand, /datum/skill/combat/unarmed) - (attacker_human ? attacker_human.get_wskill(attacker_weapon, /datum/skill/combat/unarmed) : 0)
		var/speed = STASPD
		var/armored = istype(defender.wear_armor, /obj/item/clothing) || istype(defender.wear_pants, /obj/item/clothing)
		var/armor_class = armored ? defender.highest_ac_worn() : ARMOR_CLASS_NONE
		var/obj/item/attack_item = attacker_human ? attack_intent?.masteritem : null
		var/dodge_roll = get_stat_target(speed)
		var/attack_natural = rand(1, 20)
		var/attack_roll = attack_natural + STAT_MOD(attacker.STASPD)
		if(expert_dodge)
			dodge_roll += 2
		if(istype(rmb_intent, /datum/rmb_intent/riposte))
			dodge_roll += DEFEND_STANCE_ROLL_BONUS
		if(attack_item)
			dodge_roll += dodge_weapon_modifier(attacker, defender, attack_item, expert_dodge)
		else if(attacker_human && attack_intent?.unarmed)
			dodge_roll -= skill_combat_bonus(attacker_human.get_skill_level(/datum/skill/combat/unarmed))
			dodge_roll += skill_combat_bonus(get_skill_level(/datum/skill/combat/unarmed))
		if(!(mobility_flags & MOBILITY_STAND))
			dodge_roll -= 5
			expert_ignored = TRUE
		if(HAS_TRAIT(src, TRAIT_SENTINELOFWITS))
			dodge_roll += floor(defender.calculate_sentinel_bonus() / 5)
		if(HAS_TRAIT(src, TRAIT_CURSE_RAVOX))
			dodge_roll -= 6
		if(HAS_TRAIT(attacker, TRAIT_CURSE_RAVOX))
			dodge_roll -= 8
			expert_ignored = TRUE
		if(!mind && has_status_effect(/datum/status_effect/debuff/staggered))
			dodge_roll = floor(dodge_roll * 0.5)
			expert_ignored = TRUE
		if(has_status_effect(/datum/status_effect/debuff/hamstring))
			dodge_roll -= 4
			expert_ignored = TRUE
		if(attacker_human && HAS_TRAIT(attacker_human, TRAIT_ARMOUR_LIKED) && HAS_TRAIT(attacker_human, TRAIT_FENCERDEXTERITY))
			dodge_roll -= 2
			expert_ignored = TRUE
		if(has_status_effect(/datum/status_effect/swingdelay/penalty))
			dodge_roll -= 10
		if(speed <= 9)
			expert_ignored = TRUE
		switch(armor_class)
			if(ARMOR_CLASS_LIGHT, ARMOR_CLASS_NONE)
				dodge_roll += has_expert_trait ? max(1, 4 - floor(speed - 10)) : 1
			if(ARMOR_CLASS_HEAVY)
				dodge_roll -= HAS_TRAIT(src, TRAIT_HEAVYARMOR) ? 1 : 4
		if(expert_dodge && mind && !expert_ignored && dodgetime <= CLICK_CD_DODGE)
			var/obj/item/offhand = get_inactive_held_item()
			if((istype(mainhand, /obj/item/rogueweapon/shield) || istype(offhand, /obj/item/rogueweapon/shield)) && !istype(mainhand, /obj/item/rogueweapon/shield/buckler) && !istype(offhand, /obj/item/rogueweapon/shield/buckler))
				max_dodge = MAX_DODGE_FLOOR
				changeNext_def(CLICK_CD_DODGE)
		dodge_roll += floor(max_dodge / 5)
		dodge_roll -= CEILING(recovering * DODGE_RECOVERY_ROLL_PENALTY, 1)
		if(unseen)
			dodge_roll = floor(dodge_roll / 2)
		var/no_defense = HAS_TRAIT(src, TRAIT_NODEF)
		if(no_defense)
			dodge_roll = -99
		if(client?.prefs.showrolls)
			to_chat(src, span_info("Dodge Roll: [dodge_roll] vs [HAS_TRAIT(attacker, TRAIT_DECEIVING_MEEKNESS) ? "???" : attack_roll]"))
		if(no_defense || contest_won(attack_natural, attack_roll, dodge_roll))
			return FALSE
		var/stamina_cost = 5
		if(attacker_human?.mind)
			stamina_cost = 10
			if(!armored)
				stamina_cost *= 0.4
			else if(armor_class == ARMOR_CLASS_LIGHT)
				stamina_cost *= 0.65
			else if(armor_class == ARMOR_CLASS_HEAVY)
				stamina_cost *= 1.5
			if(attacker_weapon && mainhand && dodgetime <= CLICK_CD_FAST && attacker_weapon.wbalance != WBALANCE_HEAVY && istype(attacker.rmb_intent, /datum/rmb_intent/swift))
				stamina_cost += abs(round((CLICK_CD_HEAVY - dodgetime) / 2))
			stamina_cost = max(stamina_cost, 5)
		if(!stamina_add(stamina_cost, skill_used = /datum/skill/misc/athletics))
			to_chat(src, span_warning("I'm too tired to dodge!"))
			return FALSE
	else
		var/mob/living/simple_animal/beast = isanimal(src) ? src : null
		var/dodge_chance = SIMPLEMOB_DODGE_BASE + ((STASPD - attacker.STASPD) * SIMPLEMOB_DODGE_PER_SPD)
		if(attacker_weapon)
			dodge_chance -= attacker_human.get_wskill(attacker_weapon) * SIMPLEMOB_DODGE_PER_SKILL
		if(beast)
			dodge_chance -= beast.current_dodge_fatigue()
		dodge_chance -= recovering * SIMPLEMOB_DODGE_RECOVERY_PENALTY
		dodge_chance = clamp(dodge_chance, 5, SIMPLEMOB_DODGE_CAP)
		if(client?.prefs.showrolls)
			to_chat(src, span_info("Roll to dodge... [dodge_chance]%"))
		if(!prob(dodge_chance))
			return FALSE
		beast?.spend_dodge_reserve()
	dodgecd = TRUE
	playsound(src, 'sound/combat/dodge.ogg', 100, FALSE)
	if(!HAS_TRAIT(src, TRAIT_DODGE_NO_MOVE))
		throw_at(dodge_turf, 1, 2, src, FALSE)
	visible_message(span_warning("<b>[src]</b> dodges [attacker]'s attack!"))
	var/reach = attack_intent?.reach
	var/distance = get_dist(src, attacker)
	if(distance <= reach)
		var/obj/item/clip_weapon = get_active_held_item()
		var/obj/item/attacker_clip_weapon = attacker_human ? attacker_weapon : attacker.get_used_held_item()
		var/clip_chance = 50
		if(clip_weapon)
			clip_chance += (clip_weapon.wlength - WLENGTH_NORMAL) * 10
		var/overreach = (reach - distance) - 1
		if(overreach > 0)
			clip_chance += overreach * 10
		clip_chance += (STALUC - attacker.STALUC) * 10
		if(prob(clip_chance) && clip_weapon && attacker_clip_weapon)
			var/integrity_loss = clip_weapon.max_blade_int ? INTEG_PARRY_DECAY : INTEG_PARRY_DECAY_NOSHARP
			var/sharpness_loss = SHARPNESS_ONHIT_DECAY
			if(istype(attacker.rmb_intent, /datum/rmb_intent/strong))
				sharpness_loss += STRONG_SHP_BONUS
				integrity_loss += STRONG_INTG_BONUS
			clip_weapon.take_damage(integrity_loss, BRUTE, attacker_clip_weapon.d_type)
			clip_weapon.remove_bintegrity(sharpness_loss, src)
			attacker.visible_message(span_warning("<b>[attacker]</b> clips [src]'s weapon!"))
			playsound(attacker, 'sound/misc/weapon_clip.ogg', 100)
	dodgecd = FALSE
	var/lucky = fixedeye && goodluck(5)
	if(expert_dodge && !expert_ignored && !lucky)
		changeNext_def(clamp(dodgetime + 1, 0, CLICK_CD_DODGE))
		changeMaxDodge(-1 + min(skill_gap, 0))
	return TRUE

#undef FIND_DODGE_TURF
