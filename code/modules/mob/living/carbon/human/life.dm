

//NOTE: Breathing happens once per FOUR TICKS, unless the last breath fails. In which case it happens once per ONE TICK! So oxyloss healing is done once per 4 ticks while oxyloss damage is applied once per tick!

#define THERMAL_PROTECTION_HEAD			0.3

/mob/living/carbon/human
	var/leprosy = 2
	var/allmig_reward = 0

/mob/living/carbon/human/Life()
	if (notransform)
		return

	// Sleep gate: skip Life() for idle NPCs to save cycles, but only if fully conscious.
	// If not conscious, we must run Life() so update_stat() can transition us back and re-wake the AI.
	if(!client && stat == CONSCIOUS && has_ai_brain() && ai_current_status() != AI_STATUS_ON)
		return

	. = ..()

	if (QDELETED(src))
		return 0

	SEND_SIGNAL(src, COMSIG_HUMAN_LIFE)

	if(mind)
		mind.sleep_adv.add_stress_cycle(get_stress_amount())
		for(var/datum/antagonist/A as anything in mind.antag_datums)
			A.on_life(src)

	handle_vamp_dreams()
	if(IsSleeping())
		if(health > 0)
			if(has_status_effect(/datum/status_effect/debuff/sleepytime))
				remove_status_effect(/datum/status_effect/debuff/sleepytime)
				remove_stress(/datum/stressevent/sleepytime)
				if(mind)
					mind.sleep_adv.advance_cycle()
	if(leprosy == 1)
		adjustToxLoss(2)
	else if(leprosy == 2)
		if(client)
			leprosy = 3
	// [SURREALIS-REMOVE] - VRCOMBAT
	/*
	//heart attack stuff
	handle_heart()
	*/
	// [/SURREALIS-REMOVE]
	update_energy()
	// [SURREALIS-EDIT] - PLASMA_OPTS
	// update_stamina() // SURREALIS-EDIT - ORIGINAL
	handle_stamina_regen()
	// [/SURREALIS-EDIT]
	for(var/datum/charflaw/cf in charflaws)
		if(!cf.ephemeral && mind)
			cf.flaw_on_life(src)
	if(health <= 0)
		// [SURREALIS-EDIT] - VRCOMBAT
		// adjustOxyLoss(0.5) // SURREALIS-EDIT - ORIGINAL
		adjust_dying_oxyloss(0.5)
		// [/SURREALIS-EDIT]
	if(!client && !has_ai_brain() && !HAS_TRAIT(src, TRAIT_NOSLEEP))
		if(mob_timers["slo"])
			if(world.time > mob_timers["slo"] + 90 SECONDS)
				Sleeping(100)
		else
			mob_timers["slo"] = world.time
	else
		if(mob_timers["slo"])
			mob_timers["slo"] = null

	if(dna?.species)
		dna.species.spec_life(src) // for mutantraces

	//Update our name based on whether our face is obscured/disfigured
	name = get_visible_name()

	handle_gas_mask_sound()

	// [SURREALIS-REMOVE] - VRCOMBAT
	/*
	if(world.time > next_tempo_cull)
		cull_tempo_list()
		next_tempo_cull = world.time + TEMPO_CULL_DELAY
	*/
	// [/SURREALIS-REMOVE]
	if(stat != DEAD)
		return 1

/mob/living/carbon/human/DeadLife()
	set invisibility = 0

	if(notransform)
		return

	if(mind)
		for(var/datum/antagonist/A as anything in mind.antag_datums)
			A.on_life(src)

	. = ..()
	name = get_visible_name()
/mob/living/carbon/human/proc/on_daypass()
	if(dna?.species)
		if(STUBBLE in dna.species.species_traits)
			if(gender == MALE)
				has_stubble = TRUE
				update_hair()

/mob/living/carbon/human/proc/get_thermal_protection()
	var/thermal_protection = 0 //Simple check to estimate how protected we are against multiple temperatures
	if(wear_armor)
		if(wear_armor.max_heat_protection_temperature >= FIRE_SUIT_MAX_TEMP_PROTECT)
			thermal_protection += (wear_armor.max_heat_protection_temperature*0.7)
	if(head)
		if(head.max_heat_protection_temperature >= FIRE_HELM_MAX_TEMP_PROTECT)
			thermal_protection += (head.max_heat_protection_temperature*THERMAL_PROTECTION_HEAD)
	thermal_protection = round(thermal_protection)
	return thermal_protection

/mob/living/carbon/human/proc/burns_without_fuel()
	if(has_status_effect(/datum/status_effect/fire_handler/fire_stacks) || has_status_effect(/datum/status_effect/fire_handler/wet_stacks) || has_status_effect(/datum/status_effect/buff/emberward))
		return FALSE
	if(HAS_TRAIT(src, TRAIT_NOFIREDECAY) || HAS_TRAIT(src, TRAIT_NO_EXTINGUISH))
		return FALSE
	return !dna || dna.species.Canignite_mob(src)

/mob/living/carbon/human/fire_act(added, maxstacks)
	if(added < 0 || !burns_without_fuel())
		return ..()
	ignite_mob(FALSE, min(added || 1, 20))

/mob/living/carbon/human/ignite_mob(silent, flash_fuel = 0)
	//If have no DNA or can be Ignited, call parent handling to light user
	//If firestacks are high enough
	if(!dna || dna.species.Canignite_mob(src))
		var/datum/status_effect/fire_handler/fire_stacks/fire_status = has_status_effect(/datum/status_effect/fire_handler/fire_stacks)
		if(!on_fire)
			var/datum/status_effect/fire_handler/fire_stacks/sunder_status = has_status_effect(/datum/status_effect/fire_handler/fire_stacks/sunder)
			var/datum/status_effect/fire_handler/fire_stacks/divine_status = has_status_effect(/datum/status_effect/fire_handler/fire_stacks/divine)
			var/datum/status_effect/fire_handler/fire_stacks/vheslyn_status = has_status_effect(/datum/status_effect/fire_handler/fire_stacks/vheslyn)
			var/datum/status_effect/fire_handler/fire_stacks/sunder/blessed/blessed_sunder = has_status_effect(/datum/status_effect/fire_handler/fire_stacks/sunder/blessed)
			if(!HAS_TRAIT(src, TRAIT_UNFORGIVABLE)) //VHESLYNITES DO NOT CARE, THEY UNIQUELY CAN PUSH THROUGH LETHAL FIRESTACKS WITHOUT A STUN. FUCKING RUN.
				if(flash_fuel + fire_status?.stacks + sunder_status?.stacks + divine_status?.stacks + vheslyn_status?.stacks + blessed_sunder?.stacks > 10)
					Immobilize(30)
					emote("firescream", TRUE)
				else
					emote("pain", TRUE)
		if(flash_fuel)
			set_alight(max(1, CEILING(flash_fuel / 2, 1)))
		else if(fire_status && !fire_status.on_fire && !HAS_TRAIT(src, TRAIT_NOFIREDECAY) && !HAS_TRAIT(src, TRAIT_NO_EXTINGUISH))
			var/fuel = fire_status.stacks
			remove_status_effect(/datum/status_effect/fire_handler/fire_stacks)
			set_alight(max(1, CEILING(fuel / 2, 1)))
		return ..()
	. = FALSE //No ignition

/mob/living/carbon/human/extinguish_mob()
	if(!dna || !dna.species.extinguish_mob(src))
		last_fire_update = null
		..()

/mob/living/carbon/human/SoakMob(locations, amount = 100)
	. = ..()
	wet_gear(locations, amount)
	var/coverhead
	//add belt slots to this for rusting
	var/list/body_parts = list(head, wear_mask, wear_wrists, wear_shirt, wear_neck, cloak, wear_armor, wear_pants, backr, backl, gloves, shoes, belt, s_store, glasses, ears, wear_ring) //Everything but pockets. Pockets are l_store and r_store. (if pockets were allowed, putting something armored, gloves or hats for example, would double up on the armor)
	for(var/bp in body_parts)
		if(!bp)
			continue
		if(bp && istype(bp , /obj/item/clothing))
			var/obj/item/clothing/C = bp
			if(zone2covered(BODY_ZONE_HEAD, C.body_parts_covered))
				coverhead = TRUE
	if(locations & HEAD)
		// An exception for Abyssorites, since otherwise they gain stress in rain when they shouldn't.
		if(!coverhead && !HAS_TRAIT(src, TRAIT_ABYSSOR_SWIM))
			add_stress(/datum/stressevent/coldhead)

//END FIRE CODE


/mob/living/carbon/human/proc/handle_gas_mask_sound()
	if(!istype(wear_mask, /obj/item/clothing/mask/rogue/facemask/steel/confessor))
		if(breathe_tick)
			breathe_tick = 0
		return
	if(stat == DEAD)
		return
	if(HAS_TRAIT(src, TRAIT_NOBREATH))
		return
	breathe_tick++
	var/mask_sound
	if(istype(wear_mask, /obj/item/clothing/mask/rogue/facemask/steel/confessor))
		if(breathe_tick>=rand(3,5))
			breathe_tick = 0
			mask_sound = pick('sound/items/confessormask1.ogg', 'sound/items/confessormask2.ogg', 'sound/items/confessormask3.ogg',
							'sound/items/confessormask4.ogg', 'sound/items/confessormask5.ogg', 'sound/items/confessormask6.ogg',
							'sound/items/confessormask7.ogg', 'sound/items/confessormask8.ogg', 'sound/items/confessormask9.ogg',
								'sound/items/confessormask10.ogg')
			playsound(src, mask_sound, 90, FALSE, 4, 0)
			return



/mob/living/carbon/human/handle_random_events()
	..()
	//Puke if toxloss is too high
	if(!stat)
		if(prob(33) && getToxLoss() >= 75)
			mob_timers["puke"] = world.time
			vomit(1, blood = TRUE)

/mob/living/carbon/human/has_smoke_protection()
	if(wear_mask)
		if(wear_mask.clothing_flags & BLOCK_GAS_SMOKE_EFFECT)
			return TRUE
	if(glasses)
		if(glasses.clothing_flags & BLOCK_GAS_SMOKE_EFFECT)
			return TRUE
	if(head && istype(head, /obj/item/clothing))
		var/obj/item/clothing/CH = head
		if(CH.clothing_flags & BLOCK_GAS_SMOKE_EFFECT)
			return TRUE
	return ..()

/mob/living/carbon/human/proc/handle_heart()
	var/we_breath = !HAS_TRAIT_FROM(src, TRAIT_NOBREATH, SPECIES_TRAIT)

	if(!undergoing_cardiac_arrest())
		return

	if(we_breath)
		// [SURREALIS-EDIT] - VRCOMBAT
		// adjustOxyLoss(8) // SURREALIS-EDIT - ORIGINAL
		adjust_dying_oxyloss(8)
		// [/SURREALIS-EDIT]
		Unconscious(80)
	// Tissues die without blood circulation
	adjustBruteLoss(2)

/mob/living/carbon/human/proc/handle_vamp_dreams()
	if(!HAS_TRAIT(src, TRAIT_VAMP_DREAMS))
		return
	if(!mind)
		return
	if(!has_status_effect(/datum/status_effect/debuff/vamp_dreams))
		return
	if(!eyesclosed)
		return
	if(mobility_flags & MOBILITY_STAND)
		return
	if(!istype(loc, /obj/structure/closet/crate/coffin))
		return
	var/obj/structure/closet/crate/coffin/coffin = loc
	if(coffin.opened)
		return
	remove_status_effect(/datum/status_effect/debuff/vamp_dreams)
	mind.sleep_adv.advance_cycle()

#undef THERMAL_PROTECTION_HEAD
