/datum/wound/infection
	name = "infected wound"
	check_name = span_infection("<B>INFECTED</B>")
	severity = WOUND_SEVERITY_CRITICAL
	crit_message = ""
	sound_effect = null
	whp = 200
	woundpain = 0
	bleed_rate = null
	can_sew = FALSE
	can_cauterize = TRUE
	disabling = FALSE
	critical = TRUE
	sleep_healing = 0
	passive_healing = 0
	healable_by_miracles = FALSE
	bypass_bloody_wound_check = TRUE
	var/infection_stage = 1
	var/time_to_next_stage = 0
	var/progression_multiplier = 1
	var/next_spread_attempt = 0
	var/last_stage_duration = 0
	var/stage_4_time = 60 MINUTES
	var/necrotic_overlay_applied = FALSE
	var/notice_time = 0
	var/noticed = FALSE
	var/last_alive_tick = 0
	var/throb_until = 0

/datum/wound/infection/can_stack_with(datum/wound/other)
	return !istype(other, /datum/wound/infection)

/datum/wound/infection/can_apply_to_bodypart(obj/item/bodypart/affected)
	if(affected.skeletonized || !affected.is_organic_limb())
		return FALSE
	if(affected.owner && ARTIFICIAL_BODY(affected.owner)) // SURREALIS-EDIT - NEW_SPECIES
		return FALSE
	return ..()

/datum/wound/infection/on_bodypart_gain(obj/item/bodypart/affected)
	. = ..()
	bleed_rate = null
	time_to_next_stage = world.time + (rand(INFECTION_FESTER_MIN_TIME, INFECTION_FESTER_MAX_TIME) * INFECTION_FIRST_STAGE_TIME_MULT * get_con_modifier()) / progression_multiplier
	notice_time = world.time + (time_to_next_stage - world.time) / 2
	last_alive_tick = world.time

/datum/wound/infection/on_bodypart_loss(obj/item/bodypart/affected)
	. = ..()
	if(!necrotic_overlay_applied || affected.skeletonized)
		return
	affected.rotted = FALSE
	affected.owner?.update_body_parts()

/datum/wound/infection/proc/get_con_modifier()
	return owner ? owner.infection_con_modifier() : 1

/// Returns the CON multiplier for infection and rot times.
/mob/living/proc/infection_con_modifier()
	if(!ishuman(src))
		return 1
	return clamp(1 + ((STACON - 10) * 0.05), 0.5, 2)

/// Returns TRUE if the owner is dead or has TRAIT_DEADITE or TRAIT_ROTMAN.
/datum/wound/infection/proc/is_harmless()
	return owner && (owner.stat == DEAD || HAS_TRAIT(owner, TRAIT_DEADITE) || HAS_TRAIT(owner, TRAIT_ROTMAN))

/datum/wound/infection/proc/stage_pain()
	switch(infection_stage)
		if(2)
			return 80
		if(3)
			return 150
	return 0

/datum/wound/infection/proc/refresh_harm()
	var/harmless = is_harmless()
	woundpain = harmless ? 0 : stage_pain() + (world.time < throb_until ? INFECTION_THROB_PAIN : 0)
	disabling = !harmless && infection_stage >= INFECTION_STAGE_SKELETAL

/datum/wound/infection/on_life()
	. = ..()
	if(!owner || !bodypart_owner)
		return
	try_throb()
	refresh_harm()
	if(owner.stat == DEAD)
		return
	var/mob/living/carbon/carbon_owner = owner
	if(infection_stage >= INFECTION_STAGE_SKELETAL && !is_harmless() && (bodypart_owner.body_zone in GLOB.vital_body_zones) && !(istype(carbon_owner) && (NOBLOOD in carbon_owner.dna?.species?.species_traits)))
		to_chat(owner, span_userdanger("There is nothing left of my [bodypart_owner.name] but bone!"))
		owner.death()
		return
	tick_clock(INFECTION_CLOCK_PAUSE_GAP)
	apply_stage_effects()

/datum/wound/infection/proc/try_throb()
	if(infection_stage >= INFECTION_STAGE_SKELETAL || world.time < throb_until || is_harmless())
		return
	if(!prob(INFECTION_THROB_CHANCE))
		return
	throb_until = world.time + rand(INFECTION_THROB_MIN_TIME, INFECTION_THROB_MAX_TIME)
	to_chat(owner, span_warning("My [bodypart_owner.name] throbs with pain!"))

/// Advances the infection stage when its timer ends. If the last tick was more than pause_gap ago, the timers are extended by that time. Returns TRUE if the stage advanced.
/datum/wound/infection/proc/tick_clock(pause_gap)
	var/paused_for = world.time - last_alive_tick
	last_alive_tick = world.time
	if(infection_stage >= INFECTION_STAGE_SKELETAL)
		return FALSE
	if(paused_for > pause_gap)
		time_to_next_stage += paused_for
		notice_time += paused_for
	else
		var/hurry = paused_for * (owner.zombie_rot_speed(infection_stage) - 1)
		time_to_next_stage -= hurry
		notice_time -= hurry
	if(world.time >= time_to_next_stage)
		advance_stage(owner.stat == DEAD)
		return TRUE
	if(!noticed && world.time >= notice_time)
		if(owner.stat == DEAD)
			noticed = TRUE
		else
			notice_rot()
	return FALSE

/// Advances to at least target_stage without messages.
/datum/wound/infection/proc/advance_to(target_stage)
	noticed = TRUE
	while(infection_stage < target_stage && bodypart_owner && !QDELETED(src))
		advance_stage(TRUE)

/datum/wound/infection/proc/notice_rot()
	noticed = TRUE
	to_chat(owner, span_warning("You smell something starting to rot..."))
	var/turf/owner_turf = get_turf(owner)
	owner_turf?.pollute_turf(/datum/pollutant/rot, 2)

/datum/wound/infection/proc/advance_stage(silent = FALSE)
	if(!owner || !bodypart_owner)
		return
	infection_stage++
	noticed = TRUE
	last_alive_tick = world.time
	switch(infection_stage)
		if(INFECTION_STAGE_FESTERING)
			name = "festering wound"
			check_name = span_infection_purple("<B>FESTERING</B>")
			if(!silent)
				to_chat(owner, span_userdanger("The wound on my [bodypart_owner.name] begins to fester!"))
			last_stage_duration = (rand(20 MINUTES, 40 MINUTES) * INFECTION_LATER_STAGE_TIME_MULT * get_con_modifier()) / progression_multiplier
			time_to_next_stage = world.time + last_stage_duration
		if(INFECTION_STAGE_NECROTIC)
			name = "necrotic wound"
			check_name = null
			if(!silent)
				to_chat(owner, span_userdanger("The wound on my [bodypart_owner.name] turns necrotic!"))
				owner.visible_message(span_danger("[owner]'s [bodypart_owner.name] begins to rot!"))
			var/time_since_infection = world.time - (time_to_next_stage - last_stage_duration)
			time_to_next_stage = world.time + max(stage_4_time * INFECTION_LATER_STAGE_TIME_MULT - time_since_infection, 5 MINUTES * INFECTION_LATER_STAGE_TIME_MULT)
			next_spread_attempt = world.time + 1 MINUTES
			apply_necrotic_overlay()
		if(INFECTION_STAGE_SKELETAL)
			name = "skeletal limb"
			check_name = null
			if(!silent)
				to_chat(owner, span_userdanger("The flesh on my [bodypart_owner.name] has completely rotted away!"))
				owner.visible_message(span_danger("[owner]'s [bodypart_owner.name] turns to bare bone!"))
			bodypart_owner.skeletonize(!is_harmless() && (bodypart_owner.body_zone in GLOB.vital_body_zones))
	can_cauterize = infection_stage < INFECTION_STAGE_NECROTIC
	refresh_harm()

/datum/wound/infection/proc/apply_stage_effects()
	if(!owner || !bodypart_owner)
		return
	switch(infection_stage)
		if(2)
			var/turf/owner_turf = get_turf(owner)
			if(owner_turf && prob(10))
				owner_turf.pollute_turf(/datum/pollutant/rot, 2)
		if(3)
			apply_necrotic_effects()

/datum/wound/infection/proc/apply_necrotic_effects()
	if(!necrotic_overlay_applied)
		apply_necrotic_overlay()
	if(is_harmless())
		return
	if(prob(3))
		bodypart_owner.set_disabled(BODYPART_DISABLED_ROT)
		owner.visible_message(span_warning("[owner]'s [bodypart_owner.name] seizes up from the rot!"))
		addtimer(CALLBACK(src, PROC_REF(reenable_bodypart)), rand(5 SECONDS, 15 SECONDS))
	if(world.time >= next_spread_attempt)
		attempt_spread()
		next_spread_attempt = world.time + rand(1, 3) MINUTES
	if((bodypart_owner.body_zone in GLOB.vital_body_zones) && !HAS_TRAIT(owner, TRAIT_TOXIMMUNE))
		owner.adjustToxLoss(2)

/datum/wound/infection/proc/reenable_bodypart()
	if(!bodypart_owner)
		return
	bodypart_owner.set_disabled(BODYPART_NOT_DISABLED)
	owner?.visible_message(span_notice("[owner]'s [bodypart_owner.name] relaxes slightly."))

/datum/wound/infection/proc/apply_necrotic_overlay()
	if(!bodypart_owner || necrotic_overlay_applied)
		return
	bodypart_owner.rotted = TRUE
	if(iscarbon(owner))
		var/mob/living/carbon/carbon_owner = owner
		carbon_owner.update_body_parts()
	necrotic_overlay_applied = TRUE

/datum/wound/infection/proc/attempt_spread()
	if(!bodypart_owner || !owner)
		return
	for(var/obj/item/bodypart/adjacent_part as anything in get_adjacent_bodyparts())
		if(adjacent_part.has_wound(/datum/wound/infection))
			continue
		if(!prob(30))
			continue
		var/datum/wound/infection/spread_infection = new /datum/wound/infection()
		spread_infection.progression_multiplier = 2
		if(adjacent_part.add_wound(spread_infection))
			owner.visible_message(span_danger("The infection spreads from [owner]'s [bodypart_owner.name] to [owner.p_their()] [adjacent_part.name]!"))

/datum/wound/infection/proc/get_adjacent_bodyparts()
	. = list()
	if(!bodypart_owner || !owner)
		return
	var/static/list/chest_only = list(BODY_ZONE_CHEST)
	var/static/list/from_chest = list(BODY_ZONE_HEAD, BODY_ZONE_R_ARM, BODY_ZONE_L_ARM, BODY_ZONE_R_LEG, BODY_ZONE_L_LEG)
	var/list/adjacent_zones
	switch(bodypart_owner.body_zone)
		if(BODY_ZONE_HEAD, BODY_ZONE_R_ARM, BODY_ZONE_L_ARM, BODY_ZONE_R_LEG, BODY_ZONE_L_LEG)
			adjacent_zones = chest_only
		if(BODY_ZONE_CHEST)
			adjacent_zones = from_chest
	for(var/zone in adjacent_zones)
		var/obj/item/bodypart/adjacent_part = owner.get_bodypart(zone)
		if(adjacent_part)
			. += adjacent_part

/datum/wound/infection/heal_wound(heal_amount, special_treatment = FALSE)
	if(!special_treatment)
		return 0
	return ..()

/datum/wound/infection/cauterize_wound(surgical = FALSE, mob/user)
	return try_cauterize_treatment(surgical, user)

/proc/infection_clean_chance(mob/living/healer)
	var/skill = healer?.get_skill_level(/datum/skill/misc/medicine) || 0
	return clamp(INFECTION_CLEAN_BASE_CHANCE + skill * INFECTION_CLEAN_PER_SKILL, 0, 100)

/proc/festering_alcohol_chance(mob/living/healer)
	var/skill = healer?.get_skill_level(/datum/skill/misc/medicine) || 0
	return clamp(FESTERING_ALCOHOL_BASE_CHANCE + skill * FESTERING_ALCOHOL_PER_SKILL, 0, 100)

/proc/cautery_burn_damage(mob/user, surgical = FALSE)
	var/skill = user?.get_skill_level(/datum/skill/misc/medicine) || 0
	if(surgical)
		return max(round(CAUTERY_BURN * (1 - skill / SKILL_LEVEL_LEGENDARY), 1), 0)
	return max(IMPROVISED_CAUTERY_BURN - skill * IMPROVISED_CAUTERY_BURN_PER_SKILL, 0)

/datum/wound/infection/proc/try_alcohol_treatment(mob/living/healer)
	if(infection_stage >= INFECTION_STAGE_NECROTIC)
		return FALSE
	var/festering = infection_stage >= INFECTION_STAGE_FESTERING
	var/chance = festering ? festering_alcohol_chance(healer) : infection_clean_chance(healer)
	if(!prob(chance))
		to_chat(owner, span_warning("The alcohol stings, but the [festering ? "festering rot" : "infection"] in my [bodypart_owner.name] persists..."))
		if(healer && healer != owner)
			to_chat(healer, span_warning("The alcohol fails to clean the [festering ? "festering rot" : "infection"] in [owner]'s [bodypart_owner.name]."))
		return FALSE
	to_chat(owner, span_notice("The alcohol burns away the [festering ? "festering rot" : "infection"] in my [bodypart_owner.name]!"))
	owner.visible_message(span_notice("The [festering ? "festering rot" : "infection"] on [owner]'s [bodypart_owner.name] is washed clean with alcohol."))
	qdel(src)
	return TRUE

/datum/wound/infection/proc/try_cauterize_treatment(surgical = FALSE, mob/user)
	if(bodypart_owner?.skeletonized)
		return FALSE
	if(!user)
		user = owner
	if(infection_stage >= INFECTION_STAGE_NECROTIC)
		to_chat(user, span_warning("The rot in [user == owner ? "my" : "[owner]'s"] [bodypart_owner.name] runs too deep to burn out. The flesh must be cut away."))
		return FALSE
	if(surgical)
		to_chat(owner, span_notice("The surgical cautery burns away the infected tissue!"))
		user.visible_message(span_danger("[user] cauterizes the infected tissue on [user == owner ? owner.p_their() : "[owner]'s"] [bodypart_owner.name]!"))
		owner.emote("painscream", TRUE)
		qdel(src)
		return TRUE
	to_chat(owner, span_notice("The flame sears away the infected tissue!"))
	user.visible_message(span_danger("[user] cauterizes the infection on [user == owner ? owner.p_their() : "[owner]'s"] [bodypart_owner.name]!"))
	owner.emote("paincrit", TRUE)
	qdel(src)
	return TRUE

/datum/reagent/consumable/ethanol/reaction_mob(mob/living/M, method = TOUCH, reac_volume)
	var/static/list/external_methods = list(TOUCH, VAPOR, PATCH)
	if(iscarbon(M) && (method in external_methods))
		var/mob/living/carbon/carbon_target = M
		for(var/obj/item/bodypart/bodypart as anything in carbon_target.bodyparts)
			var/datum/wound/infection/infection = bodypart.has_wound(/datum/wound/infection)
			infection?.try_alcohol_treatment(M.reagent_toucher)
	return ..()

/mob/living
	var/mob/living/reagent_toucher

/datum/surgery_step/cauterize/meets_skill_requirement(mob/user, mob/living/target, target_zone)
	if(burnable_infection(target, target_zone))
		return TRUE
	return ..()

/datum/surgery_step/cauterize/get_success_probability(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent)
	return 100

/datum/surgery_step/cauterize/proc/roll_infection(mob/user, mob/living/target, target_zone, obj/item/tool, datum/intent/intent, obj/item/bodypart/bodypart)
	var/clean_chance = get_operation_odds(user, target, target_zone, tool, intent)
	if(prob(clean_chance) || bodypart.resists_infection())
		return
	if(!bodypart.add_wound(/datum/wound/infection, silent = TRUE))
		return
	user.visible_message(span_warning("[user] sears [target == user ? user.p_their() : "[target]'s"] [bodypart.name] poorly, and it becomes infected!"), span_warning("I sear [target == user ? "my" : "[target]'s"] [bodypart.name] poorly, and it becomes infected!"), vision_distance = 1)
	if(user.client?.prefs.showrolls)
		to_chat(user, span_warning("Clean sear failed... [clean_chance]%"))

/datum/surgery_step/cauterize/proc/burnable_infection(mob/living/target, target_zone)
	if(!iscarbon(target))
		return null
	var/mob/living/carbon/carbon_target = target
	var/obj/item/bodypart/bodypart = carbon_target.get_bodypart(check_zone(target_zone))
	var/datum/wound/infection/infection = bodypart?.has_wound(/datum/wound/infection)
	if(!infection?.can_cauterize || bodypart.skeletonized)
		return null
	return infection

GLOBAL_LIST_INIT(filthy_weapon_types, typecacheof(list(
	/obj/item/rogueweapon/contraption/linker/mace/decrepit,
	/obj/item/rogueweapon/contraption/linker/mace/big/decrepit,
	/obj/item/rogueweapon/flail/aflail,
	/obj/item/rogueweapon/greatsword/aalloy,
	/obj/item/rogueweapon/halberd/bardiche/aalloy,
	/obj/item/rogueweapon/huntingknife/idagger/adagger,
	/obj/item/rogueweapon/huntingknife/throwingknife/aalloy,
	/obj/item/rogueweapon/mace/alloy,
	/obj/item/rogueweapon/mace/goden/aalloy,
	/obj/item/rogueweapon/mace/warhammer/alloy,
	/obj/item/rogueweapon/spear/aalloy,
	/obj/item/rogueweapon/stoneaxe/woodcut/aaxe,
	/obj/item/rogueweapon/sword/sabre/alloy,
	/obj/item/rogueweapon/sword/short/ashort,
	/obj/item/rogueweapon/sword/short/gladius/agladius,
)))

/obj/item/rogueweapon/Initialize(mapload)
	. = ..()
	if(is_type_in_typecache(src, GLOB.filthy_weapon_types))
		ADD_TRAIT(src, TRAIT_FILTHY_WEAPON, INNATE_TRAIT)

/obj/item/bodypart/var/cauterizing = FALSE

/obj/item/bodypart/proc/check_wound_infection(datum/wound/new_wound, mob/living/user, obj/item/weapon)
	if(!owner || cauterizing || !istype(new_wound, /datum/wound/dynamic))
		return
	if(resists_infection())
		return
	if(prob(calculate_infection_chance(user, weapon, new_wound)))
		add_wound(/datum/wound/infection, silent = TRUE)

/obj/item/bodypart/proc/resists_infection()
	return HAS_TRAIT(owner, TRAIT_NOMETABOLISM) || HAS_TRAIT(owner, TRAIT_DEADITE) || HAS_TRAIT(owner, TRAIT_ROTMAN)

/obj/item/bodypart/proc/calculate_infection_chance(mob/living/user, obj/item/weapon, datum/wound/new_wound)
	var/chance = 0
	if((weapon && HAS_TRAIT(weapon, TRAIT_FILTHY_WEAPON)) || isanimal(user) || istype(new_wound, /datum/wound/dynamic/bite))
		chance += INFECTION_FILTHY_BONUS
	var/filth_bonus = 0
	if(weapon && weapon.blood_DNA_length() > 0)
		filth_bonus = 3
	if(user)
		if(user.blood_DNA_length() > 0)
			filth_bonus = max(filth_bonus, 2)
		if(HAS_TRAIT(user, TRAIT_DEADITE))
			chance += INFECTION_DEADITE_BONUS
	var/turf/owner_turf = get_turf(owner)
	if(owner_turf)
		if(locate(/obj/effect/decal/cleanable) in owner_turf)
			filth_bonus = max(filth_bonus, 2)
		if(istype(owner_turf, /turf/open/water/sewer) || istype(owner_turf, /turf/open/water/swamp) || istype(owner_turf, /turf/open/water/bloody))
			chance += INFECTION_FOUL_WATER_BONUS
	chance += filth_bonus
	if(ishuman(owner))
		chance -= (owner.STACON - 10) * INFECTION_CON_PER_POINT
	for(var/datum/wound/dynamic/burn/burn in wounds)
		if(burn.whp >= 70 && burn.bleed_rate > 0)
			chance += 95
			if(ishuman(owner) && owner.STACON >= 15)
				chance -= min((owner.STACON - 15) * 5, 25)
			break
	return clamp(chance, 0, 100)

/datum/surgery_step/cauterize/proc/explain_infection_failure(mob/user, mob/living/carbon/target, target_zone, obj/item/tool)
	var/obj/item/bodypart/bodypart = target.get_bodypart(check_zone(target_zone))
	if(!bodypart?.has_wound(/datum/wound/infection))
		return null
	if(!user.Adjacent(target))
		return "I need to be next to [target]."
	if(!tool_check(user, tool))
		return "[tool] isn't hot enough to sear the infection. It needs to be burning."
	if(possible_locs && !(target_zone in possible_locs))
		return "I can't sear that spot. I should aim at the limb itself."
	if(!meets_skill_requirement(user, target, target_zone))
		return "I don't know enough medicine to sear out an infection."
	if(!self_operable && user == target)
		return "I can't do this to myself."
	if(lying_required && (target.mobility_flags & MOBILITY_STAND))
		return "[target] needs to be lying down."
	if(bodypart.skeletonized)
		return "There's no flesh left on [target == user ? "my" : "[target]'s"] [bodypart.name] to sear."
	var/bodypart_flags = bodypart.get_surgery_flags()
	if((surgery_flags & bodypart_flags) != surgery_flags || (surgery_flags_blocked & bodypart_flags))
		return "Fire won't take to [target == user ? "my" : "[target]'s"] [bodypart.name]."
	if(!ignore_clothes && !get_location_accessible(target, target_zone || bodypart.body_zone))
		return "Something is covering [target == user ? "my" : "[target]'s"] [bodypart.name]."
	if(target_zone && LAZYACCESS(target.surgeries, target_zone))
		return "Someone is already operating there."
	return null
