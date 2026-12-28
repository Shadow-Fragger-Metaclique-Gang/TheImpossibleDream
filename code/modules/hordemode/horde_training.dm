/datum/mind
	var/list/class_skills

/datum/mind/proc/note_class_skills()
	if(!current)
		return
	class_skills = list()
	for(var/skill in SSskills.all_skills)
		if(ispath(skill, /datum/skill/combat) || ispath(skill, /datum/skill/magic))
			class_skills[skill] = current.get_skill_level(skill)

/datum/mind/proc/class_skill_level(skill)
	if(!class_skills)
		note_class_skills()
	return class_skills?[skill] || 0

/proc/horde_projectile_skills()
	var/static/list/skills
	if(skills)
		return skills
	skills = list(
		/obj/projectile/bullet/reusable/arrow = /datum/skill/combat/bows,
		/obj/projectile/bullet/reusable/bolt = /datum/skill/combat/crossbows,
		/obj/projectile/bullet/sling_bullet = /datum/skill/combat/slings,
		/obj/projectile/bullet/reusable/sling_bullet = /datum/skill/combat/slings,
	)
	for(var/datum/action/cooldown/spell/projectile/cast as anything in subtypesof(/datum/action/cooldown/spell/projectile))
		if(initial(cast.projectile_type))
			skills[initial(cast.projectile_type)] ||= initial(cast.associated_skill)
		if(initial(cast.projectile_type_arc))
			skills[initial(cast.projectile_type_arc)] ||= initial(cast.associated_skill)
	for(var/obj/effect/proc_holder/spell/invoked/projectile/cast as anything in subtypesof(/obj/effect/proc_holder/spell/invoked/projectile))
		if(initial(cast.projectile_type))
			skills[initial(cast.projectile_type)] ||= initial(cast.associated_skill)
		if(initial(cast.projectile_type_arc))
			skills[initial(cast.projectile_type_arc)] ||= initial(cast.associated_skill)
	for(var/obj/effect/proc_holder/spell/aimed/cast as anything in subtypesof(/obj/effect/proc_holder/spell/aimed))
		if(initial(cast.projectile_type))
			skills[initial(cast.projectile_type)] ||= initial(cast.associated_skill)
	return skills

/proc/horde_means_skill(means)
	var/static/list/named_means = list(
		"unarmed" = /datum/skill/combat/unarmed,
		"punch" = /datum/skill/combat/unarmed,
		"claw" = /datum/skill/combat/unarmed,
		"kick" = /datum/skill/combat/unarmed,
		"grab" = /datum/skill/combat/wrestling,
		"strangling" = /datum/skill/combat/wrestling,
		"immolation" = /datum/skill/magic/holy,
		"judgement" = /datum/skill/magic/holy,
		"bone cataclysm" = /datum/skill/magic/holy,
		"Ravox's vow" = /datum/skill/magic/holy,
	)
	var/skill
	if(istext(means))
		skill = named_means[means]
	else if(ispath(means, /obj/item/clothing/gloves))
		skill = /datum/skill/combat/unarmed
	else if(ispath(means, /obj/item))
		var/obj/item/weapon = means
		skill = initial(weapon.associated_skill)
	else if(ispath(means, /obj/effect/proc_holder/spell))
		var/obj/effect/proc_holder/spell/cast = means
		skill = initial(cast.associated_skill)
	else if(ispath(means, /datum/action/cooldown/spell))
		var/datum/action/cooldown/spell/cast = means
		skill = initial(cast.associated_skill)
	else if(ispath(means, /obj/projectile))
		var/list/skills = horde_projectile_skills()
		var/shot = means
		while(shot && !skill)
			skill = skills[shot]
			shot = shot == /obj/projectile ? null : type2parent(shot)
	return (ispath(skill, /datum/skill/combat) || ispath(skill, /datum/skill/magic)) ? skill : null

/datum/controller/subsystem/horde/proc/solo_night_worth(number)
	return (budget_base + budget_per_player) * (1 + budget_growth * (number - 1)) * training_waves

/datum/controller/subsystem/horde/proc/train_fighters(datum/source, mob/living/fallen, gibbed)
	SIGNAL_HANDLER
	if(!isliving(fallen))
		return
	var/datum/damage_record/record = fallen.damage_record
	if(!length(record?.final_entries))
		return
	var/cost
	if(march_of(fallen))
		cost = unit_cost(fallen.type)
	else if(ishuman(fallen) && (fallen.ckey || fallen.mind?.key))
		cost = tier_by_night[1]
	if(!cost)
		return
	var/levels = cost / solo_night_worth(night ? night.number : max(nights, 1))
	var/total = 0
	for(var/datum/harm_entry/entry as anything in record.final_entries)
		total += entry.total()
	if(record.killer)
		train_fighter(record.killer, record, levels)
	if(total <= 0)
		return
	for(var/datum/harm_source/helper as anything in record.assists)
		var/dealt = 0
		for(var/datum/harm_entry/entry as anything in record.final_entries)
			if(entry.source == helper)
				dealt += entry.total()
		if(dealt > 0)
			train_fighter(helper, record, levels * min(dealt / total, 1))

/datum/controller/subsystem/horde/proc/train_fighter(datum/harm_source/trainee, datum/damage_record/record, levels)
	var/mob/living/carbon/human/fighter = trainee.get_mob()
	if(!ishuman(fighter) || !fighter.mind || !fighter.ckey || fighter.stat == DEAD)
		return
	var/list/by_skill = list()
	var/skilled = 0
	for(var/datum/harm_entry/entry as anything in record.final_entries)
		if(entry.source != trainee)
			continue
		var/skill = horde_means_skill(entry.means)
		if(!skill)
			continue
		var/amount = entry.total()
		by_skill[skill] += amount
		skilled += amount
	if(skilled <= 0)
		return
	for(var/skill in by_skill)
		var/earned = level_xp(fighter, skill) * levels * (by_skill[skill] / skilled) * (1 + fighter.mind.class_skill_level(skill) / 10)
		if(earned > 0)
			fighter.mind.add_sleep_experience(skill, earned)

/datum/controller/subsystem/horde/proc/level_xp(mob/living/fighter, skill)
	var/level = fighter.get_skill_level(skill)
	if(level >= SKILL_LEVEL_LEGENDARY)
		return 0
	if(level < SKILL_LEVEL_APPRENTICE)
		return level ? SKILL_EXP_APPRENTICE - SKILL_EXP_NOVICE : SKILL_EXP_NOVICE
	var/datum/sleep_adv/dreams = fighter.mind.sleep_adv
	return dreams.needed_xp_for_level(min(level + (dreams.enough_sleep_xp_to_advance(skill, 1) ? 2 : 1), SKILL_LEVEL_LEGENDARY))
