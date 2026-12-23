/mob/living/carbon/human/species/npc/deadite
	d_intent = INTENT_PARRY //Test if stuff breaks because make_deadite() should override this.
	dodgetime = 30
	ambushable = FALSE

/mob/living/carbon/human/species/npc/deadite/Initialize(mapload)
	. = ..()
	// This used to build a new list full of duplicate entries to pick() from.
	// Instead, we now use pickweight() to select from a static list of species with weights.
	// I don't even like writing comments, but if anyone reads this, please remember how it
	// was done and do it correctly in the future. - Plasmatik
	var/static/list/species_weights = list(
		/datum/species/human/northern = 4,
		/datum/species/elf/wood = 4,
		/datum/species/human/halfelf = 4,
		/datum/species/dwarf/mountain = 1,
		/datum/species/goblinp = 1,
		/datum/species/elf/dark = 1,
		/datum/species/aasimar = 1,
		/datum/species/halforc = 1,
	)
	// These species are removed from horde mode for ruining the vibe by being too cute.
	var/static/list/cute_species_weights = list(
		/datum/species/tieberian = 1,
		/datum/species/anthromorph = 1,
		/datum/species/anthromorphsmall = 1,
		/datum/species/demihuman = 1,
		/datum/species/akula = 1,
		/datum/species/moth = 1,
		/datum/species/tabaxi = 1,
		/datum/species/vulpkanin = 2,
		/datum/species/dracon = 1,
	)

	set_species(pickweight(SShorde.enabled ? species_weights : species_weights + cute_species_weights))
	gender = pick(MALE, FEMALE)
	dna.species.handle_body(src)
	dna.species.random_character(src)
	//Random voices, this can probably be more random-ish but it'll do for now
	random_voice_NPC()
	random_hair_NPC()
	var/static/list/unkempt_hairstyles = list(
		/datum/sprite_accessory/hair/head/balding,
		/datum/sprite_accessory/hair/head/thinning,
		/datum/sprite_accessory/hair/head/thinningfront,
		/datum/sprite_accessory/hair/head/thinningrear,
		/datum/sprite_accessory/hair/head/forsaken,
		/datum/sprite_accessory/hair/head/badlycut,
		/datum/sprite_accessory/hair/head/bedheadlong,
		/datum/sprite_accessory/hair/head/bedheadlongest,
		/datum/sprite_accessory/hair/head/sodden,
		/datum/sprite_accessory/hair/head/strand,
		/datum/sprite_accessory/hair/head/ghast,
		/datum/sprite_accessory/hair/head/unkempt_curls,
		/datum/sprite_accessory/hair/head/messylocs,
		/datum/sprite_accessory/hair/head/mediumessy,
		/datum/sprite_accessory/hair/head/halfshave_messy,
	)
	var/datum/bodypart_feature/hair/head/hair = get_bodypart_feature_of_slot(BODYPART_FEATURE_HAIR)
	if(hair)
		hair.accessory_type = prob(50) ? /datum/sprite_accessory/hair/head/bald : pick(unkempt_hairstyles)
		update_body()

	var/list/deadite_firstnames = world.file2list("strings/rt/names/other/deaditenpcfirst.txt")
	var/list/deadite_lastnames	= world.file2list("strings/rt/names/other/deaditenpclast.txt")


	real_name = "[pick(deadite_firstnames)] [pick(deadite_lastnames)]"

	addtimer(CALLBACK(src, PROC_REF(after_creation)), 1 SECONDS) //A second delay, let us race up first

/mob/living/carbon/human/species/npc/deadite/after_creation()
	. = ..()
	equipOutfit(new /datum/outfit/job/roguetown/deadite)
	if(prob(50))
		wardrobe_malfunction()
	make_deadite()

/mob/living/carbon/human/species/npc/deadite/proc/wardrobe_malfunction()
	var/list/tearable = list()
	for(var/obj/item/clothing/garment in list(wear_shirt, wear_armor, wear_pants))
		if(!garment.nodismemsleeves && (garment.r_sleeve_status == SLEEVE_NORMAL || garment.l_sleeve_status == SLEEVE_NORMAL))
			tearable += garment
	if(wear_shirt && (!length(tearable) || prob(33)))
		qdel(wear_shirt)
		return
	if(!length(tearable))
		return
	var/obj/item/clothing/garment = pick(tearable)
	var/right = garment.r_sleeve_status == SLEEVE_NORMAL && (garment.l_sleeve_status != SLEEVE_NORMAL || prob(50))
	garment.tear_sleeve(right)
	if(prob(50))
		garment.tear_sleeve(!right)

/obj/item/clothing/proc/tear_sleeve(right)
	if(right)
		if(r_sleeve_status != SLEEVE_NORMAL)
			return FALSE
		r_sleeve_status = SLEEVE_TORN
	else
		if(l_sleeve_status != SLEEVE_NORMAL)
			return FALSE
		l_sleeve_status = SLEEVE_TORN
	torn_sleeve_number++
	switch(right ? r_sleeve_zone : l_sleeve_zone)
		if(BODY_ZONE_R_ARM)
			body_parts_covered &= ~ARM_RIGHT
		if(BODY_ZONE_L_ARM)
			body_parts_covered &= ~ARM_LEFT
		if(BODY_ZONE_R_LEG)
			body_parts_covered &= ~LEG_RIGHT
		if(BODY_ZONE_L_LEG)
			body_parts_covered &= ~LEG_LEFT
	return TRUE

/datum/outfit/job/roguetown/deadite/pre_equip(mob/living/carbon/human/H)
	..()
	//We simulate being a """deadite""" here
	head = null
	beltr = null
	beltl = null
	if(prob(30))
		cloak = /obj/item/clothing/cloak/raincloak/brown
	else
		cloak = null
	if(prob(10))
		gloves = /obj/item/clothing/gloves/roguetown/fingerless
	else
		gloves = null

	if(H.gender == FEMALE)
		armor = /obj/item/clothing/suit/roguetown/shirt/rags
	else
		armor = null
		pants = /obj/item/clothing/under/roguetown/tights/vagrant
		if(prob(50))
			pants = /obj/item/clothing/under/roguetown/tights/vagrant/l
		shirt = /obj/item/clothing/suit/roguetown/shirt/undershirt/vagrant
		if(prob(50))
			shirt = /obj/item/clothing/suit/roguetown/shirt/undershirt/vagrant/l

/mob/living/carbon/human/proc/deadite_get_aimheight(victim)
	if(!(mobility_flags & MOBILITY_STAND))
		return rand(1, 2) // Bite their ankles!
	return pick(rand(11, 13), rand(14, 17), rand(5, 8)) // Chest, neck, and mouth; face and ears; arms and hands.

// This proc exists because non-converted deadites don't have minds and can't have the antag datum
// So we need two separate entry points for this logic
/mob/living/carbon/human/proc/do_deadite_attack(mob/living/victim)
	// first, we try to bite
	if(try_do_deadite_bite(victim))
		return TRUE // spent our turn
	return FALSE

/mob/living/carbon/human/proc/try_do_deadite_bite(mob/living/victim)
	if(!src || stat >= DEAD)
		return FALSE

	var/obj/item/grabbing/bite/bite = get_item_by_slot(SLOT_MOUTH)
	if(istype(bite))
		// 50% chance to continue biting if already started
		if(prob(50))
			bite.bitelimb(src)
			return TRUE
		return FALSE // try something else like grappling

	if(!victim) // if we aren't passed a target, find one at random from nearby. this is currently unused
		for(var/mob/living/carbon/human in view(1, src))
			if(human == src) //prevent self biting
				continue
			if((human.mob_biotypes & MOB_UNDEAD) || ("undead" in human.faction) || HAS_TRAIT(human, TRAIT_ZOMBIE_IMMUNE))
				continue
			victim = human

	if(!victim) // still no one to bite
		return FALSE

	if(!get_location_accessible(src, BODY_ZONE_PRECISE_MOUTH, grabs = TRUE)) // can't bite, mouth is covered!
		return FALSE

	victim.onbite(src)
	// onbite doesn't directly apply the attack delay so we do it here
	changeNext_move(/datum/intent/bite::clickcd)
	return TRUE // use up our turn regardless of if the bite succeeded or not

/mob/living/carbon/human/proc/try_do_deadite_idle()

	if(mob_timers["deadite_idle"])
		if(world.time < mob_timers["deadite_idle"] + rand(5 SECONDS, 10 SECONDS))
			return
	mob_timers["deadite_idle"] = world.time
	emote("idle")
/// Use this to attempt to add the zombie antag datum to a human
/mob/living/carbon/human/proc/zombie_check()
	if(!mind)
		return
	var/already_zombie = mind.has_antag_datum(/datum/antagonist/zombie)
	if(already_zombie)
		return already_zombie
	if(mind.has_antag_datum(/datum/antagonist/vampire))
		return
	if(mind.has_antag_datum(/datum/antagonist/werewolf))
		return
	if(mind.has_antag_datum(/datum/antagonist/gnoll))
		return
	if(mind.has_antag_datum(/datum/antagonist/hag))
		return
	if(mind.has_antag_datum(/datum/antagonist/skeleton))
		return
	if(HAS_TRAIT(src, TRAIT_ZOMBIE_IMMUNE))
		return
	return mind.add_antag_datum(/datum/antagonist/zombie)
/**
 * This occurs when one zombie infects a living human, going into instadeath from here is kind of shit and confusing
 * We instead just transform at the end
 */
/mob/living/carbon/human/proc/zombie_infect_attempt()
	// [SURREALIS-EDIT] - VRCOMBAT
	// SURREALIS-EDIT - ORIGINAL
	/*
	var/datum/antagonist/zombie/zombie_antag = zombie_check()
	if(!zombie_antag)
		return
	if(stat >= DEAD) //do shit the natural way i guess
		return FALSE
	if(HAS_TRAIT(src, TRAIT_ZOMBIE_IMMUNE))
		return FALSE
	var/datum/status_effect/zombie_infection/infection = has_status_effect(/datum/status_effect/zombie_infection)
	if(infection)
		var/time_remaining = infection.transformation_time - world.time
		infection.transformation_time = world.time + (time_remaining * 0.8)
		return
	if(!prob(ZOMBIE_INFECTION_PROBABILITY))	//Failed the probability of infection
		return
	*/
	if(stat >= DEAD)
		zombie_check()
		return FALSE
	if(HAS_TRAIT(src, TRAIT_ZOMBIE_IMMUNE))
		return FALSE
	var/datum/status_effect/zombie_infection/infection = has_status_effect(/datum/status_effect/zombie_infection)
	if(infection)
		var/time_remaining = infection.transformation_time - world.time
		infection.transformation_time = world.time + (time_remaining * 0.8)
		return
	if(!prob(ZOMBIE_INFECTION_PROBABILITY))
		return
	var/datum/antagonist/zombie/zombie_antag = zombie_check()
	if(!zombie_antag)
		return
	// [/SURREALIS-EDIT]
	to_chat(src, span_danger("I feel horrible... REALLY horrible..."))
	mob_timers["puke"] = world.time
	vomit(1, blood = TRUE, stun = FALSE)
	src.infected = TRUE //Is this in use? Just in case it is
	apply_status_effect(/datum/status_effect/zombie_infection, 5 MINUTES, FALSE)
	return zombie_antag

/mob/living/carbon/human/proc/wake_zombie()
	var/datum/antagonist/zombie/zombie_antag = mind?.has_antag_datum(/datum/antagonist/zombie)
	if(!zombie_antag || zombie_antag.has_turned)
		return FALSE
	flash_fullscreen("redflash3")
	to_chat(src, span_danger("It hurts... Is this really the end for me?"))
	emote("scream") // heres your warning to others bro
	Knockdown(1)
	drop_all_held_items()
	zombie_antag.wake_zombie(TRUE)
	return TRUE
