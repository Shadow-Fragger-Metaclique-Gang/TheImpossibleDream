#define HUMAN_NPC_WEAKPOINT_SCAN_CHANCE			15
#define HUMAN_NPC_WEAKPOINT_CACHE_DURATION		(6 SECONDS)
#define HUMAN_NPC_ZONE_SWITCH_THRESHOLD_BASE			9
#define HUMAN_NPC_ZONE_SWITCH_THRESHOLD_JOURNEYMAN	12
#define HUMAN_NPC_ZONE_SWITCH_THRESHOLD_EXPERT		15
#define HUMAN_NPC_ZONE_SWITCH_THRESHOLD_MASTER		18

#define HUMAN_NPC_WEAPON_SPECIAL_CHANCE			15
#define HUMAN_NPC_SPECIAL_EVAL_INTERVAL			(5 SECONDS)
#define HUMAN_NPC_SPECIAL_CD_PENALTY			1.5

#define HUMAN_NPC_INTENT_SWITCH_CHANCE			25

#define HUMAN_NPC_RMB_ATTEMPT_CHANCE			25
#define HUMAN_NPC_MIN_INT_FOR_TACTICS		8

#define HUMAN_NPC_FEINT_COOLDOWN				(30 SECONDS)
#define HUMAN_NPC_FEINT_RECOVERY_MULT		1.6

#define HUMAN_NPC_CLICK_RECOVERY_JITTER_MIN	0.15
#define HUMAN_NPC_CLICK_RECOVERY_JITTER_MAX	0.3

GLOBAL_LIST_INIT(npc_weakpoint_subzones, list(
	BODY_ZONE_HEAD = list(BODY_ZONE_HEAD, BODY_ZONE_PRECISE_NECK),
	BODY_ZONE_CHEST = list(BODY_ZONE_CHEST, BODY_ZONE_PRECISE_STOMACH, BODY_ZONE_PRECISE_GROIN),
	BODY_ZONE_L_ARM = list(BODY_ZONE_L_ARM, BODY_ZONE_PRECISE_L_HAND),
	BODY_ZONE_R_ARM = list(BODY_ZONE_R_ARM, BODY_ZONE_PRECISE_R_HAND),
	BODY_ZONE_L_LEG = list(BODY_ZONE_L_LEG, BODY_ZONE_PRECISE_L_FOOT),
	BODY_ZONE_R_LEG = list(BODY_ZONE_R_LEG, BODY_ZONE_PRECISE_R_FOOT),
))

GLOBAL_LIST_INIT(npc_weakpoint_zone_weights, list(
	BODY_ZONE_PRECISE_NECK = 10, // We really don't want the mass decap incident of 2026
	BODY_ZONE_HEAD = 25,
	BODY_ZONE_CHEST = 25,
	BODY_ZONE_PRECISE_STOMACH = 20,
	BODY_ZONE_PRECISE_GROIN = 15,
	BODY_ZONE_L_ARM = 15,
	BODY_ZONE_R_ARM = 15,
	BODY_ZONE_L_LEG = 15,
	BODY_ZONE_R_LEG = 15,
	BODY_ZONE_PRECISE_L_HAND = 15,
	BODY_ZONE_PRECISE_R_HAND = 15,
	BODY_ZONE_PRECISE_L_FOOT = 15,
	BODY_ZONE_PRECISE_R_FOOT = 15,
))

/// Readies a human NPC to fight `target`: hand management, a random attack intent and an opening weakpoint scan.
/mob/living/carbon/human/proc/npc_melee_prepare(atom/target)
	if(incapacitated())
		return FALSE

	var/obj/item/held_item = get_active_held_item()
	if(istype(held_item, /obj/item/rogueweapon/shield))
		var/obj/item/offhand = get_inactive_held_item()
		if(isweapon(offhand) && !istype(offhand, /obj/item/rogueweapon/shield))
			swap_hand()
	else if(istype(held_item, /obj/item/gun))
		if(ai_bb_get(AIBLK_ARCHER_NPC_STASHED_WEAPON))
			_restore_stashed_weapon(src)
	else if(!isweapon(held_item))
		swap_hand()
		if(belt)
			for(var/slot in list(SLOT_BELT_R, SLOT_BELT_L))
				if(!get_item_by_slot(slot) && equip_to_slot_if_possible(held_item, slot, disable_warning = TRUE, bypass_equip_delay_self = TRUE))
					break

	var/list/possible_intents = list()
	for(var/datum/intent/intent as anything in possible_a_intents)
		if(istype(intent, /datum/intent/unarmed/help) || istype(intent, /datum/intent/unarmed/shove) || istype(intent, /datum/intent/unarmed/grab))
			continue
		possible_intents |= intent
	if(length(possible_intents))
		a_intent = pick(possible_intents)
		used_intent = a_intent

	if(prob(HUMAN_NPC_WEAKPOINT_SCAN_CHANCE) && isliving(target))
		npc_scan_for_weakpoint(target)
	return TRUE

/// Everything a human NPC swing does before its reaction delay; returns null to fail, TRUE when a weapon special fired instead, or the click modifiers to swing with.
/mob/living/carbon/human/proc/npc_melee_pre_swing(atom/target, datum/targetting_datum/td, hiding_location_key)
	if(incapacitated())
		return null

	var/obj/item/held_weapon = get_active_held_item()
	if(!istype(held_weapon, /obj/item/rogueweapon) && !istype(held_weapon, /obj/item/gun))
		for(var/obj/item/rogueweapon/candidate in range(1, src))
			if(!isturf(candidate.loc))
				continue
			if(_draw_into_hand(src, candidate, active = TRUE))
				held_weapon = candidate
				break

	if(!td.can_attack(src, target))
		AI_THINK(src, "ATTACK: can't attack [target] - td rejected")
		return null
	if(ismob(target) && target:stat == DEAD)
		AI_THINK(src, "ATTACK: target [target] is dead")
		return null

	SEND_SIGNAL(src, COMSIG_MOB_TRY_BARK)
	ai_bb_set(hiding_location_key, td.find_hidden_mobs(src, target))

	face_atom(target)
	npc_choose_attack_zone(target)

	if(!CanReach(target, get_active_held_item()))
		AI_THINK(src, "ATTACK: can't reach [target]")
		return null

	if(STAINT >= HUMAN_NPC_MIN_INT_FOR_TACTICS)
		// Don't open with a special — need a few normal swings first
		var/attacks_done = ai_bb_get(AIBLK_HUMAN_NPC_SWINGS_TAKEN)
		if(attacks_done >= 2 && npc_try_weapon_special())
			return TRUE

	npc_update_combat_intent(target)
	var/list/modifiers = list()
	if(STAINT >= HUMAN_NPC_MIN_INT_FOR_TACTICS && AI_INT_SCALE_PROB(src, HUMAN_NPC_RMB_ATTEMPT_CHANCE))
		var/feint_ready = world.time >= (ai_bb_get(AIBLK_HUMAN_NPC_FEINT_COOLDOWN) || 0)
		var/technique_ready = world.time >= (ai_bb_get(AIBLK_HUMAN_NPC_TECHNIQUE_CD) || 0)
		if(feint_ready && technique_ready && !is_carried() && stamina < max_stamina * 0.7 && istype(rmb_intent, /datum/rmb_intent/feint))
			AI_THINK(src, "FEINT: attempting feint on [target]!")
			modifiers = list(RIGHT_CLICK = TRUE)
			var/feint_cd = npc_technique_cd(src, HUMAN_NPC_FEINT_COOLDOWN)
			ai_bb_set(AIBLK_HUMAN_NPC_FEINT_COOLDOWN, world.time + feint_cd)
			ai_bb_set(AIBLK_HUMAN_NPC_TECHNIQUE_CD, world.time + 3 SECONDS)
			propagate_technique_cd(src, target, AIBLK_HUMAN_NPC_FEINT_COOLDOWN, world.time + feint_cd)
	return modifiers

/// Everything a human NPC swing does after its click: recovery time, a chance to rescan for weakpoints and a chance to sidestep.
/mob/living/carbon/human/proc/npc_melee_post_swing(atom/target, list/modifiers, sidesteps_after, sidestep_chance, list/sidestep_offsets, sidestep_seeks_flank)
	if(next_click < world.time)
		var/recovery_mult = modifiers[RIGHT_CLICK] ? HUMAN_NPC_FEINT_RECOVERY_MULT : 1.0
		var/jitter = 1 + rand(HUMAN_NPC_CLICK_RECOVERY_JITTER_MIN, HUMAN_NPC_CLICK_RECOVERY_JITTER_MAX)
		next_click = world.time + (used_intent?.clickcd * recovery_mult * jitter)
		SEND_SIGNAL(src, COMSIG_MOB_BREAK_SNEAK)

	var/scan_chance = HUMAN_NPC_WEAKPOINT_SCAN_CHANCE + (get_wskill(get_active_held_item()) * 5)
	if(prob(scan_chance) && isliving(target))
		npc_scan_for_weakpoint(target)

	if(sidesteps_after && !mind?.has_antag_datum(/datum/antagonist/zombie) && prob(sidestep_chance))
		combat_sidestep(target, sidestep_offsets, sidestep_seeks_flank)

/mob/living/carbon/human/proc/npc_update_combat_intent(mob/living/target)
	var/attacks_left = ai_bb_get(AIBLK_HUMAN_NPC_CURRENT_INTENT_ATTACKS_LEFT)

	if(attacks_left > 0)
		ai_bb_set(AIBLK_HUMAN_NPC_CURRENT_INTENT_ATTACKS_LEFT, attacks_left - 1)
		return

	if(!AI_INT_SCALE_PROB(src, HUMAN_NPC_INTENT_SWITCH_CHANCE))
		return

	var/skill_level = get_wskill(get_active_held_item())

	var/list/weighted = list()
	for(var/datum/rmb_intent/available in possible_rmb_intents)
		if(istype(available, /datum/rmb_intent/feint))
			weighted[available.type] = 15
		else if(istype(available, /datum/rmb_intent/strong))
			weighted[available.type] = 30
		else if(istype(available, /datum/rmb_intent/swift))
			weighted[available.type] = 15
		else if(istype(available, /datum/rmb_intent/aimed))
			weighted[available.type] = 5
		else if(istype(available, /datum/rmb_intent/weak))
			weighted[available.type] = 20
		else if(istype(available, /datum/rmb_intent/riposte))
			weighted[available.type] = 0

	if(!length(weighted))
		return

	if(skill_level >= SKILL_LEVEL_EXPERT)
		if(weighted[/datum/rmb_intent/aimed])
			weighted[/datum/rmb_intent/aimed] += 20
		if(weighted[/datum/rmb_intent/swift])
			weighted[/datum/rmb_intent/swift] += 10
		if(weighted[/datum/rmb_intent/riposte])
			weighted[/datum/rmb_intent/riposte] += 10
	else if(skill_level >= SKILL_LEVEL_JOURNEYMAN)
		if(weighted[/datum/rmb_intent/aimed])
			weighted[/datum/rmb_intent/aimed] += 10
		if(weighted[/datum/rmb_intent/strong])
			weighted[/datum/rmb_intent/strong] += 10
		if(weighted[/datum/rmb_intent/riposte])
			weighted[/datum/rmb_intent/riposte] += 5

	if(isliving(target))
		var/mob/living/carbon/human/htarget = target
		if(istype(htarget?.rmb_intent, /datum/rmb_intent/riposte) || istype(htarget?.rmb_intent, /datum/rmb_intent/guard))
			if(weighted[/datum/rmb_intent/feint])
				weighted[/datum/rmb_intent/feint] += 30

	var/chosen_type = pickweight(weighted)
	var/datum/rmb_intent/chosen = locate(chosen_type) in possible_rmb_intents
	if(chosen)
		rmb_intent = chosen
		AI_THINK(src, "INTENT: picked [chosen.type]")

	ai_bb_set(AIBLK_HUMAN_NPC_CURRENT_INTENT_ATTACKS_LEFT, rand(3, 6))

/mob/living/carbon/human/proc/npc_choose_attack_zone(mob/living/target)
	// Every path below is one swing, and the special opener doesn't care which zone we picked,
	// so account for it once here instead of in each branch. Zeroing on a target change is what
	// keeps "don't open with a special" meaning per fight rather than per mob lifetime.
	if(ai_bb_get(AIBLK_HUMAN_NPC_SWINGS_TARGET) != target)
		ai_bb_set(AIBLK_HUMAN_NPC_SWINGS_TARGET, target)
		ai_bb_set(AIBLK_HUMAN_NPC_SWINGS_TAKEN, 0)
		ai_bb_set(AIBLK_HUMAN_NPC_ZONE_COMMIT_COUNTER, 0)
	ai_bb_set(AIBLK_HUMAN_NPC_SWINGS_TAKEN, ai_bb_get(AIBLK_HUMAN_NPC_SWINGS_TAKEN) + 1)

	var/forced_zone = ai_bb_get(AIBLK_FORCED_ATTACK_ZONE)
	if(forced_zone)
		var/forced_aim = npc_zone_to_aimheight(forced_zone)
		if(forced_aim)
			aimheight_change(forced_aim)
		zone_selected = forced_zone
		return
	var/list/wp = ai_bb_get(AIBLK_HUMAN_NPC_WEAKPOINT)
	if(npc_weakpoint_lock_valid(target))
		// Reuse the aimheight resolved at scan time. Re-deriving it per swing re-rolls the
		// zone every attack, which is the whole reason a cached weakpoint looked like noise.
		aimheight_change(wp[4])
		AI_THINK(src, "ZONE: hitting cached weakpoint [wp[1]] (aim [wp[4]])")
		return

	var/skill_level = get_wskill(get_active_held_item())
	var/switch_threshold = HUMAN_NPC_ZONE_SWITCH_THRESHOLD_BASE
	if(skill_level >= SKILL_LEVEL_MASTER)
		switch_threshold = HUMAN_NPC_ZONE_SWITCH_THRESHOLD_MASTER
	else if(skill_level >= SKILL_LEVEL_EXPERT)
		switch_threshold = HUMAN_NPC_ZONE_SWITCH_THRESHOLD_EXPERT
	else if(skill_level >= SKILL_LEVEL_JOURNEYMAN)
		switch_threshold = HUMAN_NPC_ZONE_SWITCH_THRESHOLD_JOURNEYMAN

	var/counter = ai_bb_get(AIBLK_HUMAN_NPC_ZONE_COMMIT_COUNTER)
	if(counter < switch_threshold)
		ai_bb_set(AIBLK_HUMAN_NPC_ZONE_COMMIT_COUNTER, counter + 1)
		AI_THINK(src, "ZONE: committing to current zone ([counter+1]/[switch_threshold], skill [skill_level])")
		return

	ai_bb_set(AIBLK_HUMAN_NPC_ZONE_COMMIT_COUNTER, 0)
	ai_bb_clear(AIBLK_HUMAN_NPC_WEAKPOINT)
	AI_THINK(src, "ZONE: switching up! (skill [skill_level], threshold was [switch_threshold])")

	if(mind?.has_antag_datum(/datum/antagonist/zombie))
		aimheight_change(deadite_get_aimheight(target))
		return
	if(!(mobility_flags & MOBILITY_STAND))
		aimheight_change(rand(1, 4))
		return
	if(HAS_TRAIT(target, TRAIT_BLOODLOSS_IMMUNE))
		aimheight_change(rand(12, 19))
		return

	if(skill_level >= SKILL_LEVEL_APPRENTICE && isliving(target))
		npc_scan_for_weakpoint(target)
		wp = ai_bb_get(AIBLK_HUMAN_NPC_WEAKPOINT)
		if(length(wp) >= 4)
			aimheight_change(wp[4])
			AI_THINK(src, "ZONE: re-scan found weakpoint [wp[1]] (aim [wp[4]])")
			return
		AI_THINK(src, "ZONE: re-scan found nothing, going random")

	var/new_aim
	if(skill_level >= SKILL_LEVEL_JOURNEYMAN)
		new_aim = pick(50;rand(9, 11), 25;rand(5, 8), 25;rand(12, 19))
		AI_THINK(src, "ZONE: skilled random pick -> aim [new_aim] (chest-favored)")
	else
		new_aim = pick(rand(5, 8), rand(9, 11), rand(12, 19))
		AI_THINK(src, "ZONE: random pick -> aim [new_aim]")
	aimheight_change(new_aim)

/mob/living/carbon/human/proc/npc_try_weapon_special()
	if(has_status_effect(/datum/status_effect/debuff/specialcd))
		return FALSE

	var/next_technique = ai_bb_get(AIBLK_HUMAN_NPC_TECHNIQUE_CD)
	if(next_technique && world.time < next_technique)
		return FALSE

	var/obj/item/rogueweapon/held_weapon = get_active_held_item()
	if(!istype(held_weapon) || !held_weapon.special)
		return FALSE

	var/datum/special_intent/special = held_weapon.get_special()
	if(special.stamcost)
		var/cost = (special.stamcost < 1) ? (max_stamina * special.stamcost) : special.stamcost
		if(stamina + cost > max_stamina)
			return FALSE

	var/atom/target = ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET)
	if(!target)
		return FALSE

	// Certain special will judge its own usage conditions on the battlefield, others just guarantee a fire
	var/use_chance = special.npc_use_chance(src, target)
	if(isnull(use_chance))
		use_chance = HUMAN_NPC_WEAPON_SPECIAL_CHANCE
	if(use_chance <= 0)
		return FALSE
	if(use_chance < 100)
		var/next_eval = ai_bb_get(AIBLK_HUMAN_NPC_SPECIAL_EVAL_AT)
		if(next_eval && world.time < next_eval)
			return FALSE
		if(!AI_INT_SCALE_PROB(src, use_chance))
			ai_bb_set(AIBLK_HUMAN_NPC_SPECIAL_EVAL_AT, world.time + HUMAN_NPC_SPECIAL_EVAL_INTERVAL)
			return FALSE
		AI_THINK(src, "SPECIAL: rolled [use_chance]% and passed")
	else
		AI_THINK(src, "SPECIAL: conditions met, firing [special.name] immediately")

	if(!special.check_reqs(src, held_weapon))
		return FALSE
	if(!special.apply_cost(src))
		return FALSE
	SEND_SIGNAL(src, COMSIG_MOB_TRY_BARK, 100)
	special.deploy(src, held_weapon, target)
	ai_bb_set(AIBLK_HUMAN_NPC_TECHNIQUE_CD, world.time + 3 SECONDS)
	// AI penalty: re-stamp the special cooldown longer than the player baseline so NPCs
	// can't chain specials as tightly as a human player could. Override replaces the
	// debuff applied inside deploy() with our extended version. Conjured summons keep
	// the player-baseline cooldown via npc_technique_cd.
	var/special_cd = npc_technique_cd(src, special.cooldown * HUMAN_NPC_SPECIAL_CD_PENALTY)
	special.apply_cooldown(special_cd, override = TRUE)
	propagate_technique_cd(src, target, specialcd_duration = special_cd)
	// Recovery: block the next swing for longer than a normal attack so specials don't chain
	if(next_click < world.time + used_intent?.clickcd * 1.8)
		next_click = world.time + (used_intent?.clickcd * 1.8)
	return TRUE

/proc/npc_pick_weighted_zone(list/zones)
	if(!length(zones))
		return null
	var/list/weighted = list()
	for(var/zone in zones)
		weighted[zone] = GLOB.npc_weakpoint_zone_weights[zone] || 10
	return pickweight(weighted)

/mob/living/carbon/human/proc/npc_weakpoint_lock_valid(mob/living/target)
	var/list/wp = ai_bb_get(AIBLK_HUMAN_NPC_WEAKPOINT)
	if(length(wp) < 4)
		return FALSE
	if(world.time >= wp[2] || wp[3] != target)
		return FALSE
	if(iscarbon(target))
		var/mob/living/carbon/carbon_target = target
		if(!carbon_target.get_bodypart(check_zone(wp[1])))
			return FALSE
	return TRUE

/mob/living/carbon/human/proc/npc_scan_for_weakpoint(mob/living/target)
	if(!istype(target, /mob/living/carbon/human))
		return
	if(npc_weakpoint_lock_valid(target))
		return
	var/mob/living/carbon/human/htarget = target

	var/bclass = null
	var/intent_reach = 1
	var/skill_level = SKILL_LEVEL_NONE
	if(used_intent)
		bclass = used_intent.blade_class
		intent_reach = used_intent.reach || 1
		skill_level = get_wskill(get_active_held_item())
	var/armor_rating = bclass ? bclass_to_armor_rating(bclass) : "blunt"

	var/list/wounded	= list()
	var/list/exposed	= list()
	var/list/soft		= list()

	for(var/obj/item/bodypart/part in htarget.bodyparts)
		if(!part)
			continue

		var/wound_visible = (part.brute_dam > 40 || part.burn_dam > 40)
		if(!wound_visible && skill_level >= SKILL_LEVEL_JOURNEYMAN && STAPER >= 10)
			wound_visible = (part.brute_dam > 20 || part.burn_dam > 20)

		for(var/zone in (GLOB.npc_weakpoint_subzones[part.body_zone] || list(part.body_zone)))
			if(wound_visible)
				wounded += zone

			var/obj/item/clothing/worn = htarget.get_best_armor(zone, armor_rating)
			if(!worn)
				exposed += zone
				continue

			// Basic+ fighters read armor and seek soft coverage for their damage type
			if(skill_level >= SKILL_LEVEL_NOVICE)
				var/rating = worn.armor.getRating(armor_rating)
				if(rating < 25)
					soft += zone

	var/chosen = null
	if(length(wounded))
		chosen = npc_pick_weighted_zone(wounded)
	else if(length(exposed))
		chosen = npc_pick_weighted_zone(exposed)
	else if(length(soft))
		chosen = npc_pick_weighted_zone(soft)
	else if(skill_level >= SKILL_LEVEL_EXPERT)
		var/lowest_rating = INFINITY
		var/lowest_zone = null
		for(var/obj/item/bodypart/part in htarget.bodyparts)
			if(!part)
				continue
			for(var/zone in (GLOB.npc_weakpoint_subzones[part.body_zone] || list(part.body_zone)))
				var/obj/item/clothing/fallback_armor = htarget.get_best_armor(zone, armor_rating)
				if(!fallback_armor)
					continue
				var/rating = fallback_armor.armor.getRating(armor_rating)
				if(rating < lowest_rating)
					lowest_rating = rating
					lowest_zone = zone
		chosen = lowest_zone

	if(!chosen)
		AI_THINK(src, "SCAN: no weakpoint found (wounded=[length(wounded)] exposed=[length(exposed)] soft=[length(soft)], skill [skill_level])")
		return

	var/aimheight = npc_zone_to_aimheight(chosen)
	if(!aimheight)
		AI_THINK(src, "SCAN: [chosen] has no aimheight mapping, discarding")
		return

	AI_THINK(src, "SCAN: targeting [chosen] (aim [aimheight], skill [skill_level])")

	var/cache_duration = HUMAN_NPC_WEAKPOINT_CACHE_DURATION
	if(skill_level >= SKILL_LEVEL_LEGENDARY)
		cache_duration *= 3.0
	else if(skill_level >= SKILL_LEVEL_MASTER)
		cache_duration *= 2.0
	else if(skill_level >= SKILL_LEVEL_EXPERT)
		cache_duration *= 1.5
	else if(skill_level >= SKILL_LEVEL_JOURNEYMAN)
		cache_duration *= 1.0
	else if(skill_level >= SKILL_LEVEL_APPRENTICE)
		cache_duration *= 0.8
	else if(skill_level >= SKILL_LEVEL_NOVICE)
		cache_duration *= 0.6
	else
		cache_duration *= 0.35

	cache_duration *= (1 + ((intent_reach - 1) * 0.1))

	ai_bb_set(AIBLK_HUMAN_NPC_WEAKPOINT, list(
		chosen,
		world.time + cache_duration,
		target,
		aimheight,
	))

/proc/npc_zone_to_aimheight(zone)
	switch(zone)
		if(BODY_ZONE_HEAD)
			return 19
		if(BODY_ZONE_PRECISE_SKULL)
			return 18
		if(BODY_ZONE_PRECISE_EARS)
			return 17
		if(BODY_ZONE_PRECISE_R_EYE)
			return 16
		if(BODY_ZONE_PRECISE_L_EYE)
			return 15
		if(BODY_ZONE_PRECISE_NOSE)
			return 14
		if(BODY_ZONE_PRECISE_MOUTH)
			return 13
		if(BODY_ZONE_PRECISE_NECK)
			return 12
		if(BODY_ZONE_CHEST)
			return 11
		if(BODY_ZONE_PRECISE_STOMACH)
			return 10
		if(BODY_ZONE_PRECISE_GROIN)
			return 9
		if(BODY_ZONE_R_ARM)
			return 8
		if(BODY_ZONE_L_ARM)
			return 7
		if(BODY_ZONE_PRECISE_R_HAND)
			return 6
		if(BODY_ZONE_PRECISE_L_HAND)
			return 5
		if(BODY_ZONE_R_LEG)
			return 4
		if(BODY_ZONE_L_LEG)
			return 3
		if(BODY_ZONE_PRECISE_R_FOOT)
			return 2
		if(BODY_ZONE_PRECISE_L_FOOT)
			return 1
	return null

/proc/bclass_to_armor_rating(bclass)
	switch(bclass)
		if(BCLASS_BLUNT, BCLASS_SMASH, BCLASS_PUNCH, BCLASS_LASHING)
			return "blunt"
		if(BCLASS_CUT, BCLASS_CHOP)
			return "slash"
		if(BCLASS_STAB, BCLASS_DRILL, BCLASS_PICK, BCLASS_TWIST, BCLASS_BITE)
			return "stab"
		if(BCLASS_PIERCE)
			return "piercing"
		if(BCLASS_BURN)
			return "fire"
	return "blunt"

#undef HUMAN_NPC_WEAKPOINT_SCAN_CHANCE
#undef HUMAN_NPC_WEAKPOINT_CACHE_DURATION
#undef HUMAN_NPC_WEAPON_SPECIAL_CHANCE
#undef HUMAN_NPC_SPECIAL_EVAL_INTERVAL
#undef HUMAN_NPC_INTENT_SWITCH_CHANCE
#undef HUMAN_NPC_RMB_ATTEMPT_CHANCE
#undef HUMAN_NPC_MIN_INT_FOR_TACTICS
#undef HUMAN_NPC_FEINT_COOLDOWN
#undef HUMAN_NPC_CLICK_RECOVERY_JITTER_MIN
#undef HUMAN_NPC_CLICK_RECOVERY_JITTER_MAX
#undef HUMAN_NPC_FEINT_RECOVERY_MULT
#undef HUMAN_NPC_SPECIAL_CD_PENALTY
#undef HUMAN_NPC_ZONE_SWITCH_THRESHOLD_BASE
#undef HUMAN_NPC_ZONE_SWITCH_THRESHOLD_JOURNEYMAN
#undef HUMAN_NPC_ZONE_SWITCH_THRESHOLD_EXPERT
#undef HUMAN_NPC_ZONE_SWITCH_THRESHOLD_MASTER
