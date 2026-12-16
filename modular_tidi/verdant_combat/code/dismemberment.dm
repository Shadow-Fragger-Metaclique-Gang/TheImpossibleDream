/obj/item/bodypart/proc/should_dismember(bclass, damage_dealt, mob/living/user, zone_precise, armor_block = 0, raw_damage = 0, obj/item/weapon)
	var/probability = get_dismember_probability(bclass, damage_dealt, user, zone_precise, armor_block, raw_damage, weapon)
	if(probability)
		return prob(probability)
	if(user && blade_too_dull(bclass, weapon) && prob(get_dismember_probability(bclass, damage_dealt, user, zone_precise, armor_block, raw_damage, weapon, ignore_dullness = TRUE)))
		to_chat(user, span_warning("Your blade catches on the bone."))
	return FALSE

/obj/item/bodypart/proc/blade_too_dull(bclass, obj/item/weapon)
	if(bclass == BCLASS_CHOP || !(bclass in GLOB.dismember_bclasses) || !istype(weapon, /obj/item/rogueweapon))
		return FALSE
	var/obj/item/rogueweapon/blade = weapon
	if(!blade.max_blade_int)
		return FALSE
	if(blade.blade_int / blade.max_blade_int <= 0.15)
		return TRUE
	return blade.blade_int < blade.max_blade_int * 0.95 && get_damage() < max_damage * 0.8

/obj/item/bodypart/proc/get_dismember_probability(bclass, damage_dealt, mob/living/user, zone_precise, armor_block = 0, raw_damage = 0, obj/item/weapon, ignore_dullness = FALSE)
	if(!owner || !dismemberable || (owner.status_flags & GODMODE) || HAS_TRAIT(owner, TRAIT_NODISMEMBER))
		return 0
	var/total_dam = get_damage()
	var/hard_dismember = HAS_TRAIT(src, TRAIT_HARDDISMEMBER) || HAS_TRAIT(owner, TRAIT_HARDDISMEMBER)
	var/easy_dismember = rotted || skeletonized || HAS_TRAIT(src, TRAIT_EASYDISMEMBER) || HAS_TRAIT(owner, TRAIT_EASYDISMEMBER)
	var/is_sharp = (bclass in GLOB.dismember_bclasses)
	var/is_blunt = (bclass in GLOB.fracture_bclasses)
	var/probability = 0

	if(is_sharp || is_blunt)
		var/nuforce = damage_dealt
		if(is_sharp && bclass == BCLASS_CHOP && istype(weapon, /obj/item/rogueweapon))
			nuforce *= 1.1
		if(!ignore_dullness && blade_too_dull(bclass, weapon))
			return 0
		if(user)
			if(istype(user.rmb_intent, /datum/rmb_intent/weak))
				return 0
			if(istype(user.rmb_intent, /datum/rmb_intent/strong))
				nuforce *= 1.1
		if(nuforce < 10)
			return 0
		probability = nuforce * (total_dam / max_damage)
		var/multiplied = FALSE
		if(is_sharp)
			multiplied = HAS_TRAIT(owner, TRAIT_EASYDECAPITATION) && zone_precise == BODY_ZONE_PRECISE_NECK
		else
			multiplied = HAS_TRAIT(src, TRAIT_BRITTLE) || HAS_TRAIT(owner, TRAIT_BRITTLE)
		if(hard_dismember)
			probability *= 0.25
		else if(easy_dismember)
			multiplied = TRUE
		if(multiplied)
			probability *= 1.5
	else if(bclass in GLOB.charring_bclasses)
		if(damage_dealt < max_damage * 0.4)
			return 0
		if(burn_dam < max_damage)
			return 0
		probability = (damage_dealt / max_damage) * 15
		if(hard_dismember)
			probability *= 0.25
		else if(easy_dismember)
			probability *= 1.5

	if(armor_block > 0)
		probability *= (1 - min(armor_block, 100) / 100) ** 2
	return probability

/mob/living/proc/spawn_limbgore()
	new /obj/effect/gibspawner/part(drop_location(), src)

/obj/item/bodypart/proc/bleeds_on_hit()
	return status == BODYPART_ORGANIC && !skeletonized

/obj/item/bodypart/proc/crush_sound()
	return skeletonized ? "fracturedry" : pick(dismemsound)

/obj/item/bodypart/proc/decapitation_adverb()
	var/mob/living/carbon/human/victim = owner
	if(istype(victim) && victim.job == "Jester")
		return pick("HILARIOUSLY", "HYSTERICALLY")
	if(skeletonized)
		return pick("BRUTALLY", "VIOLENTLY", "CLEANLY")
	return pick("BRUTALLY", "VIOLENTLY", "BLOODILY", "MESSILY")

/obj/item/bodypart/proc/announce_crush(mob/living/carbon/victim)
	if(skeletonized)
		victim.visible_message(span_danger("<B>[victim]'s [name] [pick("pops apart into dry splinters", "shatters into dust", "crumbles away to nothing")]!</B>"))
		return
	victim.visible_message(span_danger("<B>[victim]'s [name] EXPLODES into [pick("a shower of blood and bone", "a pile of gore", "chunks of minced meat")]!</B>"))

/obj/item/bodypart/proc/pulp(mob/living/carbon/victim)
	var/bare_bone = skeletonized
	var/turf/remains = victim.loc
	if(!bare_bone)
		victim.spawn_limbgore()
	drop_limb(destroy = TRUE)
	if(!istype(remains))
		return
	if(bare_bone)
		new /obj/effect/temp_visual/small_smoke/halfsecond(remains)
		return
	victim.add_splatter_floor(remains)

/obj/effect/gibspawner/part
	gibtypes = list(/obj/effect/decal/cleanable/blood/gibs, /obj/effect/decal/cleanable/blood/gibs/core, /obj/effect/decal/cleanable/blood/gibs, /obj/effect/decal/cleanable/blood/gibs/core, /obj/effect/decal/cleanable/blood/gibs)
	gibamounts = list(1, 1, 1, 1, 1)
	gibdirections = list(list(), list(), list(), list(), list())
	sound_vol = 20
