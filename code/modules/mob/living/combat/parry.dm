// [SURREALIS-EDIT] - VRCOMBAT
// SURREALIS-EDIT - ORIGINAL
/*
// Unarmed base weapon defense equivalents — fed into the same (skill * 20) + (wdef * 10) formula as weapons

/mob/living/proc/attempt_parry(datum/intent/attack_intent, mob/living/user)
	var/prob2defend = 0
*/
/mob/living/proc/attempt_parry(datum/intent/attack_intent, mob/living/user)
// [/SURREALIS-EDIT]
	var/mob/living/defender = src
	var/mob/living/attacker = user

	if(!can_see_cone(user))
		// [SURREALIS-EDIT] - VRCOMBAT
		// SURREALIS-EDIT - ORIGINAL
		/*
		if(!defender.get_tempo_bonus(TEMPO_TAG_NOLOS_PARRY))
			return FALSE
		if(d_intent == INTENT_PARRY)
			return FALSE
		else
			prob2defend = max(prob2defend-15,0)

//	if(!cmode) // not currently used, see cmode check above
//		prob2defend = max(prob2defend-15,0)

	if(m_intent == MOVE_INTENT_RUN)
		prob2defend = max(prob2defend-15,0)
		*/
		return FALSE
		// [/SURREALIS-EDIT]
	if(HAS_TRAIT(src, TRAIT_CHUNKYFINGERS))
		return FALSE
	if(pulledby || pulling)
		return FALSE

	// [SURREALIS-EDIT] - VRCOMBAT
	// SURREALIS-EDIT - ORIGINAL
	/*
	var/paired_swing = user?.dualwield_processing
	if(!paired_swing && world.time < (last_parry + parrydelay))
		if(!istype(rmb_intent, /datum/rmb_intent/riposte))
			return FALSE
	*/
	var/obj/item/mainhand = get_active_held_item() || null
	var/obj/item/offhand = get_inactive_held_item() || null
	var/skill_cooldown_reduction = 0
	if(mainhand && mainhand.can_parry && mainhand.associated_skill)
		skill_cooldown_reduction = max(skill_cooldown_reduction, defender.get_wskill(mainhand))
	if(offhand && offhand.can_parry && offhand.associated_skill)
		skill_cooldown_reduction = max(skill_cooldown_reduction, defender.get_wskill(offhand))
	if(!mainhand || !mainhand.can_parry && !offhand)
		skill_cooldown_reduction = defender.get_skill_level(/datum/skill/combat/unarmed)
	var/actual_parry_cooldown = max(setparrytime - skill_cooldown_reduction, 0)

	var/off_index = parry_offhand_index()
	var/main_ready = parry_hand_ready(active_hand_index, actual_parry_cooldown)
	var/off_ready = off_index && parry_hand_ready(off_index, actual_parry_cooldown)
	if(!main_ready && !off_ready)
		return FALSE
	// [/SURREALIS-EDIT]
	if(has_status_effect(/datum/status_effect/debuff/exposed) || has_status_effect(/datum/status_effect/debuff/vulnerable))
		return FALSE
	if(has_status_effect(/datum/status_effect/debuff/riposted))
		return FALSE

	if(!attack_intent)
		attack_intent = user.used_intent

	if(attack_intent && !attack_intent.canparry)
		return FALSE

	// [SURREALIS-EDIT] - VRCOMBAT
	// SURREALIS-EDIT - ORIGINAL
	/*
	if(!paired_swing)
		last_parry = world.time
		if(!istype(rmb_intent, /datum/rmb_intent/riposte))
			var/parrytime = setparrytime
			parrytime -= get_tempo_bonus(TEMPO_TAG_PARRYCD_BONUS)
			changeNext_def(parrytime)

	var/drained = BASE_PARRY_STAMINA_DRAIN
	*/
	var/drained = BASE_PARRY_STAMINA_DRAIN
	if(istype(rmb_intent, /datum/rmb_intent/riposte))
		drained = drained * 0.5
		// [/SURREALIS-EDIT]
	var/weapon_parry = FALSE
	var/offhand_defense = 0
	var/mainhand_defense = 0
	var/highest_defense = 0
	// [SURREALIS-EDIT] - VRCOMBAT
	// SURREALIS-EDIT - ORIGINAL
	/*
	var/obj/item/mainhand = get_active_held_item()
	var/obj/item/offhand = get_inactive_held_item()
	var/obj/item/used_weapon = mainhand
	var/obj/item/rogueweapon/shield/buckler/offhand_buckler = get_inactive_held_item()	// buckler code
	*/
	var/obj/item/used_weapon = mainhand
	var/obj/item/rogueweapon/shield/buckler/offhand_buckler = get_inactive_held_item()
	// [/SURREALIS-EDIT]
	var/obj/item/rogueweapon/shield/buckler/mainhand_buckler = get_active_held_item()

	if(istype(offhand, /obj/item/rogueweapon/shield/buckler))
		offhand_buckler.bucklerskill(defender)
	if(istype(mainhand, /obj/item/rogueweapon/shield/buckler))
		// [SURREALIS-EDIT] - VRCOMBAT
		// SURREALIS-EDIT - ORIGINAL
		/*
		mainhand_buckler.bucklerskill(defender)	//buckler code end

	if(mainhand)
		if(mainhand.can_parry)
			mainhand_defense += (defender.get_wskill(mainhand) * PARRY_PER_SKILL_LEVEL)
			mainhand_defense += (mainhand.wdefense_dynamic * PARRY_PER_WDEF_POINT)
	if(offhand)
		if(offhand.can_parry)
			offhand_defense += (defender.get_wskill(offhand) * PARRY_PER_SKILL_LEVEL)
			offhand_defense += (offhand.wdefense_dynamic * PARRY_PER_WDEF_POINT)
		*/
		mainhand_buckler.bucklerskill(defender)

	if(mainhand && mainhand.can_parry && main_ready)
		mainhand_defense += skill_combat_bonus(defender.get_wskill(mainhand))
		mainhand_defense += floor(mainhand.wdefense_dynamic / 2)
	if(offhand && offhand.can_parry && off_ready)
		offhand_defense += skill_combat_bonus(defender.get_wskill(offhand))
		offhand_defense += floor(offhand.wdefense_dynamic / 2)
		// [/SURREALIS-EDIT]

	if(mainhand_defense >= offhand_defense)
		highest_defense += mainhand_defense
	else
		used_weapon = offhand
		highest_defense += offhand_defense

	var/defender_skill = 0
	var/attacker_skill = 0
	var/obj/item/clothing/wrists/roguetown/bracers/unarmed_bracers
	var/obj/item/clothing/gloves/roguetown/knuckles/unarmed_knuckles
	var/obj/item/clothing/gloves/roguetown/bandages/unarmed_bandages
	// [SURREALIS-EDIT] - VRCOMBAT
	// SURREALIS-EDIT - ORIGINAL
	/*
	// Calculate unarmed parry value from bracers/knuckles/bandages
	var/unarmed_skill = defender.get_skill_level(/datum/skill/combat/unarmed)
	var/unarmed_defense = 0
	var/obj/wrist_item = defender.get_item_by_slot(SLOT_WRISTS)
	var/obj/hand_item = defender.get_item_by_slot(SLOT_GLOVES)
	var/is_pugilist = HAS_TRAIT(defender, TRAIT_CIVILIZEDBARBARIAN) // Only expert pugilists get the generous unarmed wdef
	if(istype(wrist_item, /obj/item/clothing/wrists/roguetown/bracers))
		unarmed_defense = (unarmed_skill * PARRY_PER_SKILL_LEVEL) + ((is_pugilist ? UNARMED_BASE_WDEF_EQUIPPED : UNARMED_BASE_WDEF_BARE) * PARRY_PER_WDEF_POINT)
		unarmed_bracers = wrist_item
	else if(istype(hand_item, /obj/item/clothing/gloves/roguetown/knuckles))
		unarmed_defense = (unarmed_skill * PARRY_PER_SKILL_LEVEL) + ((is_pugilist ? UNARMED_BASE_WDEF_EQUIPPED : UNARMED_BASE_WDEF_BARE) * PARRY_PER_WDEF_POINT)
		unarmed_knuckles = hand_item
	else if(istype(hand_item, /obj/item/clothing/gloves/roguetown/bandages))
		unarmed_defense = (unarmed_skill * PARRY_PER_SKILL_LEVEL) + ((is_pugilist ? UNARMED_BASE_WDEF_EQUIPPED : UNARMED_BASE_WDEF_BARE) * PARRY_PER_WDEF_POINT)
		unarmed_bandages = hand_item
	else
		unarmed_defense = (unarmed_skill * PARRY_PER_SKILL_LEVEL) + (UNARMED_BASE_WDEF_BARE * PARRY_PER_WDEF_POINT)

	// If held weapon uses unarmed skill (katar, etc), allow unarmed parry fallback
	var/allow_unarmed_fallback = FALSE
	if(used_weapon)
		if(used_weapon.associated_skill == /datum/skill/combat/unarmed)
			allow_unarmed_fallback = TRUE
	else	//We have nothing.
		allow_unarmed_fallback = TRUE

	if(highest_defense > 0 && (!allow_unarmed_fallback || highest_defense >= unarmed_defense))
		// Weapon parry wins
		if(used_weapon)
			defender_skill = defender.get_wskill(used_weapon)
		else
			defender_skill = unarmed_skill
		prob2defend += highest_defense
		weapon_parry = TRUE
	else if(allow_unarmed_fallback && unarmed_defense > highest_defense)
		// Unarmed parry is better than the unarmed-skill weapon's own wdefense
		defender_skill = unarmed_skill
		prob2defend += unarmed_defense
		weapon_parry = FALSE
	else
		// No parry-capable weapon - pure unarmed
		defender_skill = unarmed_skill
		prob2defend += unarmed_defense
		weapon_parry = FALSE

	var/att_swift_capable = attacker.check_dodge_skill(check_trait = FALSE) && !HAS_TRAIT(attacker, TRAIT_FREEBLADE)
	var/def_swift_capable = defender.check_dodge_skill(check_trait = FALSE)

	if(used_weapon)
		if(used_weapon.wbalance == WBALANCE_SWIFT)
			if(mainhand && !offhand && def_swift_capable) // We're one-handing a swift-balanced weapon (rapiers, sabres, etc). Small parry boost (1 wdef equiv.)
				prob2defend += 10

	var/obj/item/attacker_weapon = attack_intent.masteritem
	if(attacker_weapon)
		attacker_skill = attacker.get_wskill(attacker_weapon)

		if(attack_intent.sharpness_penalty)
			attacker_weapon.remove_bintegrity(attack_intent.sharpness_penalty)

		prob2defend -= (attacker_skill * PARRY_PER_SKILL_LEVEL)
		if(att_swift_capable)
			if(!has_status_effect(/datum/status_effect/buff/weapon_binded))
				if((attacker_weapon.wbalance == WBALANCE_SWIFT) && (user.STASPD > src.STASPD)) //enemy weapon is quick, so get a bonus based on spddiff
					var/spdmod = ((user.STASPD - src.STASPD) * 10)
					var/permod = ((src.STAPER - user.STAPER) * 5)
					var/intmod = ((src.STAINT - user.STAINT) * 3)
					var/finalmod = spdmod
					if(mind)
						var/ceilclamp = SWIFTCAP_CHEST
						if(user.zone_selected == BODY_ZONE_CHEST)	// Attacker is targeting chest. Worst boons! INT and PER are subtracted.
							if(permod > 0)
								spdmod -= permod
							if(intmod > 0)
								spdmod -= intmod
						else if(user.zone_selected != check_zone(user.zone_selected))	// They are targeting a precise zone. Best boons! No INT/ PER influence.
							ceilclamp = SWIFTCAP_PRECISE
						else if((check_zone(user.zone_selected) == user.zone_selected) && user.zone_selected != BODY_ZONE_CHEST)
							ceilclamp = SWIFTCAP_LIMBS
							if(permod > 0)
								spdmod -= permod
						finalmod = clamp(spdmod, 0, ceilclamp)
					prob2defend -= finalmod
	else
		attacker_skill = attacker.get_skill_level(/datum/skill/combat/unarmed)
		prob2defend -= (attacker_skill * PARRY_PER_SKILL_LEVEL)
		if(user.STASPD > src.STASPD && !HAS_TRAIT(attacker, TRAIT_FREEBLADE)) //unarmed is inherently swift
			var/spdmod = ((user.STASPD - src.STASPD) * 10)
			var/permod = ((src.STAPER - user.STAPER) * 10)
			var/intmod = ((src.STAINT - user.STAINT) * 3)
			if(mind)
				if(permod > 0)
					spdmod -= permod
				if(intmod > 0)
					spdmod -= intmod
			var/finalmod = spdmod
			if(mind)
				finalmod = clamp(spdmod, 0, 30)
			prob2defend -= finalmod

	// --- Weapon binding! ---

	if(has_status_effect(/datum/status_effect/buff/weapon_binded))
		prob2defend += 20
	if(used_weapon && !allow_unarmed_fallback)
		if(!has_status_effect(/datum/status_effect/buff/weapon_binded) && !has_status_effect(/datum/status_effect/debuff/weapon_binded))
			if(ishuman(src) && user.get_tempo_bonus(TEMPO_TAG_BINDABLE) && mind)
				var/mob/living/carbon/human/binding_defender = src
				if(binding_defender.try_bind(used_weapon, user))
					return TRUE	//Tentative, might be better if it only increased parry chance on the initial binding rather than a full block.

	// --- Weapon Binding End! ---

	if(HAS_TRAIT(user, TRAIT_CURSE_RAVOX))
		prob2defend -= 40

	if(!defender.mind && defender.has_status_effect(/datum/status_effect/debuff/staggered))
		prob2defend *= 0.5

	if(!defender.mind && defender.has_status_effect(/datum/status_effect/debuff/hamstring))
		prob2defend -= 20

	// parrying while knocked down sucks ass
	if(!(mobility_flags & MOBILITY_STAND) && !has_status_effect(/datum/status_effect/buff/weapon_binded))
		prob2defend *= 0.65


	if(HAS_TRAIT(defender, TRAIT_SENTINELOFWITS))
		if(ishuman(defender))
			var/mob/living/carbon/human/sentinel_defender = defender
			var/sentinel = sentinel_defender.calculate_sentinel_bonus()
			prob2defend += sentinel

	if(HAS_TRAIT(attacker, TRAIT_ARMOUR_LIKED))
		if(HAS_TRAIT(attacker, TRAIT_FENCERDEXTERITY))
			prob2defend -= 5

	prob2defend = clamp(prob2defend, 5, 90)
	if(HAS_TRAIT(user, TRAIT_HARDSHELL) && defender.client)	//Dwarf-merc specific limitation w/ their armor on in pvp
		prob2defend = clamp(prob2defend, 5, 70)
	var/untrained_armor = FALSE
	if(!defender?.check_armor_skill())
		prob2defend = clamp(prob2defend, 5, 75)			//Caps your max parry to 75 if using armor you're not trained in. Bad dexerity.
		drained = drained + 5							//More stamina usage for not being trained in the armor you're using.
		untrained_armor = TRUE

	var/text

	// Dual wield drawback (-5%)
	var/dualwield_penalty = HAS_TRAIT(src, TRAIT_DUALWIELDER) && src.can_dualwield(mainhand, offhand)
	if(dualwield_penalty)
		prob2defend = clamp(prob2defend - 5, 5, 90)

	if(has_status_effect(/datum/status_effect/swingdelay/penalty))
		prob2defend = clamp(prob2defend - 50, 5, 90)

	if(HAS_TRAIT(src, TRAIT_NODEF))
		prob2defend = 0

	text += "Roll to parry... [HAS_TRAIT(user, TRAIT_DECEIVING_MEEKNESS) ? "???" : prob2defend]%"
	if(dualwield_penalty)
		text += " (-5%)"

	var/parry_status = prob(prob2defend)

	if(parry_status)
		if(!has_status_effect(/datum/status_effect/buff/weapon_binded))
			if(attacker_weapon)
				if(attacker_weapon.wbalance == WBALANCE_HEAVY && user.STASTR > src.STASTR) //enemy weapon is heavy, so get a bonus scaling on strdiff
					drained = drained + ( attacker_weapon.wbalance * ((user.STASTR - src.STASTR) * STAM_DRAIN_PER_STR_DIFF_HEAVY_BAL) )
	else
		text += span_warning(" The enemy defeated my parry!")
	if(src.client?.prefs.showrolls)
		to_chat(src, span_info("[text]"))

	// Failed parry cutoff here
	if(!parry_status)
		return FALSE
	*/
	var/unarmed_skill = defender.get_skill_level(/datum/skill/combat/unarmed)
	var/obj/wrist_item = defender.get_item_by_slot(SLOT_WRISTS)
	var/obj/hand_item = defender.get_item_by_slot(SLOT_GLOVES)
	if(istype(wrist_item, /obj/item/clothing/wrists/roguetown/bracers))
		unarmed_bracers = wrist_item
	else if(istype(hand_item, /obj/item/clothing/gloves/roguetown/knuckles))
		unarmed_knuckles = hand_item
	else if(istype(hand_item, /obj/item/clothing/gloves/roguetown/bandages))
		unarmed_bandages = hand_item

	var/def_roll = STATIC_DEFENSE_ROLL
	var/unarmed_defense = skill_combat_bonus(unarmed_skill)
	if(highest_defense <= unarmed_defense || !((main_ready && mainhand?.can_parry) || (off_ready && offhand?.can_parry)))
		defender_skill = unarmed_skill
		def_roll += unarmed_defense
		if(!(unarmed_bracers || unarmed_knuckles || unarmed_bandages || HAS_TRAIT(defender, TRAIT_CIVILIZEDBARBARIAN)))
			def_roll -= UNARMED_BARE_PARRY_PENALTY
		weapon_parry = FALSE
	else
		defender_skill = used_weapon ? defender.get_wskill(used_weapon) : unarmed_skill
		def_roll += highest_defense
		weapon_parry = TRUE

	if(weapon_parry)
		mark_parry(used_weapon == offhand ? off_index : active_hand_index, actual_parry_cooldown)
	else if(!main_ready || (off_ready && mainhand?.can_parry && !offhand?.can_parry))
		mark_parry(off_index, actual_parry_cooldown)
	else
		mark_parry(active_hand_index, actual_parry_cooldown)

	if(used_weapon?.wbalance == WBALANCE_SWIFT && mainhand && !offhand && defender.check_dodge_skill(check_trait = FALSE))
		def_roll += 2
	if(istype(defender.rmb_intent, /datum/rmb_intent/riposte))
		def_roll += DEFEND_STANCE_ROLL_BONUS

	var/obj/item/attacker_weapon = attack_intent.masteritem
	var/atk_natural = rand(1, 20)
	attacker_skill = attacker_weapon ? attacker.get_wskill(attacker_weapon) : attacker.get_skill_level(/datum/skill/combat/unarmed)
	var/atk_roll = atk_natural + skill_combat_bonus(attacker_skill)
	if(attacker.mind)
		if(attacker_weapon)
			if(attack_intent.sharpness_penalty)
				attacker_weapon.remove_bintegrity(attack_intent.sharpness_penalty)
			if((attacker_weapon.wbalance == WBALANCE_SWIFT) && (user.STASPD > src.STASPD) && !HAS_TRAIT(attacker, TRAIT_FREEBLADE))
				var/spdmod = ((user.STASPD - src.STASPD) * 2)
				var/permod = ((src.STAPER - user.STAPER) * 2)
				var/intmod = floor((src.STAINT - user.STAINT) * 0.6)
				if(mind)
					if(permod > 0)
						spdmod -= permod
					if(intmod > 0)
						spdmod -= intmod
					spdmod = clamp(spdmod, 0, 6)
				atk_roll += round(spdmod * SWIFT_PARRY_SPEED_SCALE)

	if(has_status_effect(/datum/status_effect/buff/weapon_binded))
		def_roll += 4
	if(used_weapon && used_weapon.associated_skill != /datum/skill/combat/unarmed)
		if(!has_status_effect(/datum/status_effect/buff/weapon_binded) && !has_status_effect(/datum/status_effect/debuff/weapon_binded))
			if(ishuman(src) && mind)
				var/mob/living/carbon/human/binding_defender = src
				if(binding_defender.try_bind(used_weapon, user))
					return TRUE

	if(HAS_TRAIT(user, TRAIT_CURSE_RAVOX))
		def_roll -= 8
	if(HAS_TRAIT(src, TRAIT_CURSE_RAVOX))
		def_roll -= 6
	if(!defender.mind && defender.has_status_effect(/datum/status_effect/debuff/staggered))
		def_roll = floor(def_roll * 0.5)
	if(!defender.mind && defender.has_status_effect(/datum/status_effect/debuff/hamstring))
		def_roll -= 4
	if(!(mobility_flags & MOBILITY_STAND) && !has_status_effect(/datum/status_effect/buff/weapon_binded))
		def_roll = floor(def_roll * 0.65)
	if(HAS_TRAIT(defender, TRAIT_SENTINELOFWITS) && ishuman(defender))
		var/mob/living/carbon/human/sentinel_defender = defender
		def_roll += floor(sentinel_defender.calculate_sentinel_bonus() / 5)
	if(HAS_TRAIT(attacker, TRAIT_ARMOUR_LIKED) && HAS_TRAIT(attacker, TRAIT_FENCERDEXTERITY))
		def_roll -= 1
	if(has_status_effect(/datum/status_effect/swingdelay/penalty))
		def_roll -= 10
	if(HAS_TRAIT(user, TRAIT_HARDSHELL) && defender.client)
		def_roll = min(def_roll, 14)
	var/untrained_armor = FALSE
	if(!defender?.check_armor_skill())
		def_roll = min(def_roll, 15)
		drained = drained + 5
		untrained_armor = TRUE
	if(HAS_TRAIT(src, TRAIT_NODEF))
		def_roll = -99

	var/no_defense = HAS_TRAIT(src, TRAIT_NODEF)
	var/parry_status = !no_defense && !contest_won(atk_natural, atk_roll, def_roll)

	if(src.client?.prefs.showrolls)
		to_chat(src, span_info("Parry Roll: [def_roll] Defense vs [HAS_TRAIT(user, TRAIT_DECEIVING_MEEKNESS) ? "???" : atk_roll] Attack"))

	if(!parry_status)
		to_chat(src, span_warning("The enemy defeated my parry!"))
		return FALSE

	var/balance_diff = 0
	if(attacker_weapon)
		if(used_weapon && weapon_parry)
			balance_diff = used_weapon.wbalance - attacker_weapon.wbalance
		else
			balance_diff = WBALANCE_NORMAL - attacker_weapon.wbalance
		drained = drained - (balance_diff * 3)
		if(user.STASTR > src.STASTR)
			var/str_bonus = 3
			switch(attacker_weapon.wbalance)
				if(WBALANCE_SWIFT)
					str_bonus = 1
				if(WBALANCE_NORMAL)
					str_bonus = 2
			drained = drained + ((user.STASTR - src.STASTR) * str_bonus)

	// [/SURREALIS-EDIT]

	var/crushing = !attacker_weapon && isanimal(attacker) && attacker.mob_size >= MOB_SIZE_HUGE
	if(crushing && user.STASTR > src.STASTR)
		drained = drained + ((user.STASTR - src.STASTR) * 3)

	drained = max(drained, 5)

	var/exp_multi = 1

	if(!attacker.mind)
		exp_multi = exp_multi/2
	if(istype(user.rmb_intent, /datum/rmb_intent/weak))
		exp_multi = exp_multi/2

	var/attacker_skilltype
	var/attacker_factor = 1

	if(attacker_weapon)
		attacker_skilltype = attacker.get_wskill_type(attacker_weapon)
		attacker_factor = attacker.get_wskill_factor(attacker_weapon)
	else
		attacker_skilltype = /datum/skill/combat/unarmed

	if(weapon_parry == TRUE)
		// [SURREALIS-EDIT] - VRCOMBAT
		// if(do_parry(used_weapon, drained, user, untrained_armor)) //show message // SURREALIS-EDIT - ORIGINAL
		var/parry_result = do_parry(used_weapon, istype(used_weapon, /obj/item/rogueweapon/shield) ? ceil(drained / 2) : (crushing ? drained * HUGE_PARRY_DRAIN_MULT : drained), user, untrained_armor, balance_diff)
		if(parry_result == PARRY_DISARM)
			if(used_weapon)
				var/disarm_msg = "<b>[src]</b> parries [user] with [used_weapon]! The [used_weapon.name] flies free from [src]'s grasp!"
				dropItemToGround(used_weapon, TRUE)
				playsound(src, 'sound/combat/clash_disarm_us.ogg', 100, FALSE)
				visible_message(span_combatsecondary(disarm_msg), span_boldwarning(disarm_msg), vision_distance = COMBAT_MESSAGE_RANGE, ignored_mobs = list(user))
				to_chat(user, span_boldwarning(disarm_msg))
			return TRUE
		if(parry_result) //show message
		// [/SURREALIS-EDIT]
			var/defender_skilltype = get_wskill_type(used_weapon)
			var/defender_factor = get_wskill_factor(used_weapon)
			//only gain experience if attacker and defender aren't using non-combat skills for their weapons
			if(ispath(attacker_skilltype, /datum/skill/combat) && ispath(defender_skilltype, /datum/skill/combat))
				if ((mobility_flags & MOBILITY_STAND) && !isanimal(attacker))
					var/skill_target = attacker_skill
					if(!HAS_TRAIT(attacker, TRAIT_GOODTRAINER))
						skill_target -= SKILL_LEVEL_NOVICE
					if(HAS_TRAIT(attacker, TRAIT_BADTRAINER))
						skill_target -= SKILL_LEVEL_NOVICE
					if (can_train_combat_skill(src, defender_skilltype, skill_target))
						mind.add_sleep_experience(defender_skilltype, max(round(STAINT*exp_multi*defender_factor), 0), FALSE)

				//attacker skill gain
				if(attacker.mind && !isanimal(attacker))
					if ((mobility_flags & MOBILITY_STAND))
						var/skill_target = defender_skill
						if(!HAS_TRAIT(src, TRAIT_GOODTRAINER))
							skill_target -= SKILL_LEVEL_NOVICE
						if(HAS_TRAIT(src, TRAIT_BADTRAINER))
							skill_target -= SKILL_LEVEL_NOVICE
						if (can_train_combat_skill(attacker, attacker_skilltype, skill_target))
							attacker.mind.add_sleep_experience(attacker_skilltype, max(round(STAINT*exp_multi*attacker_factor), 0), FALSE)

			if(prob(66) && attacker_weapon)
				if((used_weapon.flags_1 & CONDUCT_1) && (attacker_weapon.flags_1 & CONDUCT_1))
					flash_fullscreen("whiteflash")
					user.flash_fullscreen("whiteflash")
					var/datum/effect_system/spark_spread/S = new()
					var/turf/front = get_step(src,src.dir)
					S.set_up(1, 1, front)
					S.start()
				else
					flash_fullscreen("blackflash2")
			else
				flash_fullscreen("blackflash2")

			if(attacker_weapon)
				var/dam2take = round((get_complex_damage(attacker_weapon,user,used_weapon.blade_dulling)/2),1)
				if(dam2take)
					var/intdam = used_weapon.max_blade_int ? INTEG_PARRY_DECAY : INTEG_PARRY_DECAY_NOSHARP
					var/sharp_loss = SHARPNESS_ONHIT_DECAY
					if(used_weapon == offhand)
						intdam = INTEG_PARRY_DECAY_NOSHARP

					if(istype(user.rmb_intent, /datum/rmb_intent/strong))
						sharp_loss += STRONG_SHP_BONUS
						intdam += STRONG_INTG_BONUS

					// Heavy weapons chew through shields — use higher of demolition_mod or intent intdamage_factor
					if(istype(used_weapon, /obj/item/rogueweapon/shield) && attack_intent)
						var/shield_mult = max(attack_intent.demolition_mod, attack_intent.intent_intdamage_factor)
						intdam *= shield_mult
						// [SURREALIS-EDIT] - VRCOMBAT
						// SURREALIS-EDIT - ORIGINAL
						/*
					var/tempobonus = defender.get_tempo_bonus(TEMPO_TAG_DEF_INTEGFACTOR)
					if(tempobonus)	//It is either null or 0.1 to 1, multiplication by null results in 0, so we check.
						intdam *= tempobonus
						*/
						intdam *= shield_degradation_mult(used_weapon, attack_intent.blade_class)
						// [/SURREALIS-EDIT]

					if(!has_status_effect(/datum/status_effect/buff/weapon_binded))
						used_weapon.take_damage(intdam, BRUTE, used_weapon.d_type)
						used_weapon.remove_bintegrity(sharp_loss, defender)
			else
				// Unarmed attacker
				var/intdam = INTEG_PARRY_DECAY_UNARMED
				var/sharp_loss = SHARPNESS_ONHIT_DECAY

				if(istype(user.rmb_intent, /datum/rmb_intent/strong))
					sharp_loss += STRONG_SHP_BONUS
					intdam += STRONG_INTG_BONUS

				if(istype(used_weapon, /obj/item/rogueweapon/shield) && attack_intent)
					intdam *= attack_intent.intent_intdamage_factor
					// [SURREALIS-ADD] - VRCOMBAT
					intdam *= shield_degradation_mult(used_weapon, attack_intent.blade_class)
					// [/SURREALIS-ADD]
				used_weapon.take_damage(intdam, BRUTE, used_weapon.d_type)
				used_weapon.remove_bintegrity(sharp_loss, defender)
			if(mind)
				dodgetime = CLAMP(dodgetime - 2, 0, CLICK_CD_DODGE)
				changeMaxDodge(2)
			return TRUE
		else
			return FALSE

	if(weapon_parry == FALSE)
		var/block_arm = get_arm_block_zone(unarmed_knuckles)
		if(do_unarmed_parry(crushing ? drained * HUGE_PARRY_DRAIN_MULT : drained, user, untrained_armor, block_arm, unarmed_bracers))
			//only gain experience if attacker isn't using a non-combat skill for their weapon
			if(ispath(attacker_skilltype, /datum/skill/combat))
				if((mobility_flags & MOBILITY_STAND) && !isanimal(attacker))
					var/skill_target = attacker_skill
					if(!HAS_TRAIT(attacker, TRAIT_GOODTRAINER))
						skill_target -= SKILL_LEVEL_NOVICE
					if(HAS_TRAIT(attacker, TRAIT_BADTRAINER))
						skill_target -= SKILL_LEVEL_NOVICE
					if(can_train_combat_skill(defender, /datum/skill/combat/unarmed, skill_target))
						defender.mind?.add_sleep_experience(/datum/skill/combat/unarmed, max(round(STAINT*exp_multi), 0), FALSE)

			if(block_arm)
				set_arm_block(block_arm, user)
				return FALSE
			if(unarmed_bracers)
				unarmed_bracers.take_damage(INTEG_PARRY_DECAY_NOSHARP, BRUTE)
			else if(unarmed_knuckles)
				unarmed_knuckles.take_damage(INTEG_PARRY_DECAY_NOSHARP, BRUTE)
			else if(unarmed_bandages)
				unarmed_bandages.take_damage(INTEG_PARRY_DECAY_NOSHARP, BRUTE)
			flash_fullscreen("blackflash2")
			if(mind)
				dodgetime = CLAMP(dodgetime - 2, 0, CLICK_CD_DODGE)
				changeMaxDodge(2)
			return TRUE
		else

			return FALSE

// [SURREALIS-EDIT] - VRCOMBAT
// SURREALIS-EDIT - ORIGINAL
/*
/mob/proc/do_parry(obj/item/parry_weapon, parrydrain as num, mob/living/user, untrained_armor = FALSE)
	if(ishuman(src))
		var/mob/living/carbon/human/defender_human = src
		//Tempo bonus
		parrydrain -= defender_human.get_tempo_bonus(TEMPO_TAG_STAMLOSS_PARRY)
		if(defender_human.stamina_add(parrydrain))
*/
/mob/proc/do_parry(obj/item/parry_weapon, parrydrain as num, mob/living/user, untrained_armor = FALSE, balance_diff = 0)
	if(ishuman(src))
		var/mob/living/carbon/human/defender_human = src
		var/stamina_before = defender_human.stamina
		var/stamina_held = defender_human.stamina_add(parrydrain, skill_used = defender_human.fatigue_skill_for(parry_weapon))
		if(parry_weapon && stamina_before + parrydrain >= defender_human.max_stamina && ishuman(user))
			var/disarm_natural = rand(1, 20)
			if(contest_won(disarm_natural, disarm_natural + STAT_MOD(user.STASTR), get_stat_target(defender_human.STASTR) + (balance_diff * 3) + 10, TRUE))
				return PARRY_DISARM
		if(stamina_held)
// [/SURREALIS-EDIT]
			if(parry_weapon)
				playsound(src, pick(parry_weapon.parrysound), 100, FALSE)
			if(src.client)
				record_round_statistic(STATS_PARRIES)
				log_combat(src, user, "parried")


			var/def_verb = "parries"
			var/att_verb = ""
			if(istype(rmb_intent, /datum/rmb_intent/riposte))
				def_verb = "[pick("expertly", "deftly")] parries"
			if(istype(user.rmb_intent, /datum/rmb_intent/strong))
				att_verb = "'s [pick("hefty", "strong")] attack"
			var/def_msg = "<b>[src]</b> [def_verb] [user][att_verb] with [parry_weapon]!"
			if(untrained_armor)
				def_msg += " Untrained Armor Penalty!"

			visible_message(span_combatsecondary(def_msg), span_boldwarning(def_msg), COMBAT_MESSAGE_RANGE, list(user))
			to_chat(user, span_boldwarning(def_msg))
			// [SURREALIS-ADD] - VRCOMBAT
			if(parry_weapon && ishuman(user) && defender_human.stamina + parrydrain >= defender_human.max_stamina)
				to_chat(src, span_warning("I start to lose my grip on the [parry_weapon.name]!"))
			// [/SURREALIS-ADD]

			for(var/mob/living/hearer in get_hearers_in_view(4, src, RECURSIVE_CONTENTS_CLIENT_MOBS))
				if(!hearer.has_flaw(/datum/charflaw/addiction/clamorous))
					continue
				if(prob(7 + (hearer.STALUC - 10)))
					hearer.sate_addiction(/datum/charflaw/addiction/clamorous)

			return TRUE
		else
			to_chat(src, span_warning("I'm too tired to parry!"))
			return FALSE //crush through
	else
		if(parry_weapon)
			playsound(src, pick(parry_weapon.parrysound), 100, FALSE)
		return TRUE

/mob/proc/do_unarmed_parry(parrydrain as num, mob/living/user, untrained_armor = FALSE, block_arm, obj/item/bracers)
	if(ishuman(src))
		var/mob/living/carbon/human/defender_human = src
		// [SURREALIS-REMOVE] - VRCOMBAT
		/*
		//Tempo bonus
		parrydrain -= defender_human.get_tempo_bonus(TEMPO_TAG_STAMLOSS_PARRY)
		*/
		// [/SURREALIS-REMOVE]
		// [SURREALIS-EDIT] - VRCOMBAT
		// if(defender_human.stamina_add(parrydrain)) // SURREALIS-EDIT - ORIGINAL
		if(defender_human.stamina_add(parrydrain, skill_used = /datum/skill/combat/unarmed))
		// [/SURREALIS-EDIT]
			playsound(src, pick(parry_sound), 100, FALSE)
			var/parry_msg = "<b>[src]</b> parries [user]!"
			if(block_arm)
				parry_msg = "<b>[src]</b> blocks [user] with [bracers ? "[p_their()] [bracers.name]" : "[p_their()] [parse_zone(block_arm)]"]!"
			if(untrained_armor)
				parry_msg += " Untrained Armor Penalty!"
			src.visible_message(span_warning(parry_msg))
			if(src.client)
				record_round_statistic(STATS_PARRIES)
				log_combat(src, user, "parried")
			return TRUE
		else
			to_chat(src, span_boldwarning("I'm too tired to parry!"))
			return FALSE
	else
		if(src.client)
			record_round_statistic(STATS_PARRIES)
			log_combat(src, user, "parried")
		playsound(src, pick(parry_sound), 100, FALSE)
		return TRUE

/mob/living/proc/parry_offhand_index()
	if(two_handing())
		return 0
	var/off_index = get_inactive_hand_index()
	if(off_index && has_hand_for_held_index(off_index))
		return off_index
	return 0

/mob/living/proc/parry_hand_ready(hand, cooldown = parrydelay)
	return world.time >= min(last_parry, (hand % 2) ? last_lparry : last_rparry) + cooldown

/mob/living/proc/parry_available()
	if(parry_hand_ready(active_hand_index))
		return TRUE
	var/off_index = parry_offhand_index()
	return off_index && parry_hand_ready(off_index)

/mob/living/proc/mark_parry(hand, cooldown)
	last_parry = world.time
	if(two_handing() || (hand % 2))
		last_lparry = world.time
	if(two_handing() || !(hand % 2))
		last_rparry = world.time
	changeNext_def(cooldown)

/mob/living/proc/pick_bind_sfx(wbalance)
	switch(wbalance)
		if(WBALANCE_NORMAL)
			return pick('sound/foley/binds/bind_normal1.ogg','sound/foley/binds/bind_normal2.ogg','sound/foley/binds/bind_normal3.ogg','sound/foley/binds/bind_normal4.ogg','sound/foley/binds/bind_normal5.ogg','sound/foley/binds/bind_normal6.ogg','sound/foley/binds/bind_normal7.ogg','sound/foley/binds/bind_normal8.ogg','sound/foley/binds/bind_normal9.ogg','sound/foley/binds/bind_normal10.ogg','sound/foley/binds/bind_normal11.ogg','sound/foley/binds/bind_normal12.ogg','sound/foley/binds/bind_normal13.ogg','sound/foley/binds/bind_normal14.ogg')
		if(WBALANCE_HEAVY)
			return pick('sound/foley/binds/bind_heavy1.ogg','sound/foley/binds/bind_heavy2.ogg','sound/foley/binds/bind_heavy3.ogg','sound/foley/binds/bind_heavy4.ogg','sound/foley/binds/bind_heavy5.ogg','sound/foley/binds/bind_heavy6.ogg','sound/foley/binds/bind_heavy7.ogg','sound/foley/binds/bind_heavy8.ogg','sound/foley/binds/bind_heavy9.ogg','sound/foley/binds/bind_heavy10.ogg','sound/foley/binds/bind_heavy11.ogg','sound/foley/binds/bind_heavy12.ogg')
		if(WBALANCE_SWIFT)
			return pick('sound/foley/binds/bind_swift1.ogg','sound/foley/binds/bind_swift2.ogg','sound/foley/binds/bind_swift3.ogg','sound/foley/binds/bind_swift4.ogg','sound/foley/binds/bind_swift5.ogg','sound/foley/binds/bind_swift6.ogg')
