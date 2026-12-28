/datum/npc_loadout/weapon/sapper_pick
	weapons = list(
		list(/obj/item/rogueweapon/pick),
	)

/datum/npc_loadout/kit/goblin_sapper
	armor = /obj/item/clothing/suit/roguetown/armor/leather/hide/goblin
	r_hand = /obj/item/rogueweapon/pick

/datum/npc_archetype/goblin/sapper
	name = "Goblin Sapper"
	skills = list(/datum/skill/labor/mining = SKILL_LEVEL_JOURNEYMAN)
	loadouts = list(/datum/npc_loadout/kit/goblin_sapper)

/datum/npc_archetype/orc/footsoldier/sapper
	name = "Orc Sapper"
	skills = list(/datum/skill/labor/mining = SKILL_LEVEL_JOURNEYMAN)
	loadouts = list(
		/datum/npc_loadout/armor/light/hide/mixed,
		/datum/npc_loadout/kit/orc_fur_flavor/footsoldier,
		/datum/npc_loadout/weapon/sapper_pick,
	)

/datum/npc_archetype/searaider/sapper
	name = "Sea Raider Sapper"
	skills = list(/datum/skill/labor/mining = SKILL_LEVEL_JOURNEYMAN)
	loadouts = list(
		/datum/npc_loadout/armor/medium/scavenged,
		/datum/npc_loadout/kit/searaider_flavor,
		/datum/npc_loadout/weapon/sapper_pick,
	)

/datum/npc_archetype/highwayman/sapper
	name = "Highwayman Sapper"
	skills = list(/datum/skill/labor/mining = SKILL_LEVEL_JOURNEYMAN)
	loadouts = list(
		/datum/npc_loadout/armor/medium/bandit_line,
		/datum/npc_loadout/kit/bandit_flavor,
		/datum/npc_loadout/weapon/sapper_pick,
	)

/datum/npc_archetype/drow/raider/sapper
	name = "Drow Sapper"
	skills = list(/datum/skill/labor/mining = SKILL_LEVEL_JOURNEYMAN)
	loadouts = list(
		/datum/npc_loadout/armor/light/drow,
		/datum/npc_loadout/kit/drow_flavor,
		/datum/npc_loadout/weapon/sapper_pick,
	)

/datum/npc_archetype/skeleton/easy/sapper
	name = "Skeleton Sapper"
	skills = list(/datum/skill/labor/mining = SKILL_LEVEL_JOURNEYMAN)
	loadouts = list(
		/datum/npc_loadout/armor/medium/aalloy,
		/datum/npc_loadout/kit/skeleton_amulet,
		/datum/npc_loadout/kit/skeleton_tabard,
		/datum/npc_loadout/weapon/sapper_pick,
	)

/mob/living/carbon/human/species/goblin/npc/ambush/sapper
	npc_archetype = /datum/npc_archetype/goblin/sapper

/mob/living/carbon/human/species/orc/npc/footsoldier/sapper
	npc_archetype = /datum/npc_archetype/orc/footsoldier/sapper

/mob/living/carbon/human/species/human/northern/searaider/ambush/sapper
	npc_archetype = /datum/npc_archetype/searaider/sapper

/mob/living/carbon/human/species/human/northern/highwayman/ambush/sapper
	npc_archetype = /datum/npc_archetype/highwayman/sapper

/mob/living/carbon/human/species/elf/dark/drowraider/ambush/sapper
	npc_archetype = /datum/npc_archetype/drow/raider/sapper

/mob/living/carbon/human/species/skeleton/npc/easy/sapper
	npc_archetype = /datum/npc_archetype/skeleton/easy/sapper

/mob/living/carbon/human/proc/npc_mining_pick()
	for(var/obj/item/rogueweapon/pick/tool in held_items)
		return tool

/mob/living/carbon/human/rock_digger()
	return npc_mining_pick() && get_skill_level(/datum/skill/labor/mining) >= SKILL_LEVEL_APPRENTICE

/mob/living/carbon/human/digs_rock()
	return ai_root?.short_sighted && (!npc_aggroed() || SShorde.covered(src)) && rock_digger()

/mob/living/carbon/human/breach_pace()
	return 1

/mob/living/carbon/human/dig_rock(turf/closed/mineral/rock)
	var/obj/item/rogueweapon/pick/tool = npc_mining_pick()
	if(!tool)
		return
	if(get_active_held_item() != tool)
		swap_hand()
	for(var/datum/intent/swing as anything in possible_a_intents)
		if(swing.blade_class == BCLASS_PICK)
			a_intent = swing
			used_intent = swing
			break
	resolveAdjacentClick(rock, tool)
