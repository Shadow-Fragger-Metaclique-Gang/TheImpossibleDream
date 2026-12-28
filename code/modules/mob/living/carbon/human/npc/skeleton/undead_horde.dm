/mob/living/carbon/human/species/skeleton/conjured/undead/horde
	undead_job = "Undead Horde"

/mob/living/carbon/human/species/skeleton/conjured/undead/formation
	undead_job = "Undead Formation"

/mob/living/carbon/human/species/skeleton/conjured/undead/formation/heeds_orders()
	return TRUE

/mob/living/carbon/human/species/skeleton/conjured/undead/formation/proc/serve(mob/living/master)
	summoner_ref = WEAKREF(master)
	set_summoned_by(master)
	var/mob/living/soul = master.mind?.current || master
	summoner = soul.real_name
	faction = soul.faction.Copy()
	faction |= "[soul.real_name]_faction"
	if(master.mind?.has_antag_datum(/datum/antagonist/lich))
		faction |= FACTION_UNDEAD

/datum/outfit/job/roguetown/undead_formation/pre_equip(mob/living/carbon/human/H, visualsOnly)
	. = ..()
	H.STASTR = 9
	H.STASPD = 8
	H.STACON = 9
	H.STAINT = 1
	for(var/skill in GLOB.npc_melee_skills)
		H.adjust_skillrank_up_to(skill, SKILL_LEVEL_APPRENTICE, TRUE)
	for(var/skill in GLOB.npc_brawl_skills + GLOB.npc_survival_skills)
		H.adjust_skillrank_up_to(skill, SKILL_LEVEL_NOVICE, TRUE)
	pants = /obj/item/clothing/under/roguetown/loincloth/brown

/datum/outfit/job/roguetown/undead_formation/axe/pre_equip(mob/living/carbon/human/H, visualsOnly)
	. = ..()
	r_hand = /obj/item/rogueweapon/stoneaxe/woodcut

/datum/outfit/job/roguetown/undead_formation/spear/pre_equip(mob/living/carbon/human/H, visualsOnly)
	. = ..()
	r_hand = /obj/item/rogueweapon/spear/aalloy

/datum/outfit/job/roguetown/undead_formation/guard/pre_equip(mob/living/carbon/human/H, visualsOnly)
	. = ..()
	H.STACON = 12
	r_hand = /obj/item/rogueweapon/sword/sabre/alloy
	shirt = /obj/item/clothing/suit/roguetown/armor/chainmail/aalloy
	head = /obj/item/clothing/head/roguetown/helmet/kettle/aalloy

/datum/outfit/job/roguetown/undead_horde/pre_equip(mob/living/carbon/human/H, visualsOnly)
	. = ..()
	H.STASTR = 10
	H.STASPD = 10
	H.STACON = 10
	H.STAWIL = 10
	H.STAPER = 10
	H.STAINT = 10
	H.STALUC = 10
	H.adjust_skillrank_up_to(/datum/skill/combat/unarmed, SKILL_LEVEL_JOURNEYMAN, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/combat/wrestling, SKILL_LEVEL_JOURNEYMAN, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/misc/swimming, SKILL_LEVEL_JOURNEYMAN, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/misc/climbing, SKILL_LEVEL_JOURNEYMAN, TRUE)
	shirt = /obj/item/clothing/suit/roguetown/armor/chainmail/aalloy
	pants = /obj/item/clothing/under/roguetown/chainlegs/kilt/aalloy
	shoes = /obj/item/clothing/shoes/roguetown/boots/aalloy
	gloves = /obj/item/clothing/gloves/roguetown/chain/aalloy
	wrists = /obj/item/clothing/wrists/roguetown/bracers/aalloy
	neck = /obj/item/clothing/neck/roguetown/chaincoif/iron/aalloy
	head = /obj/item/clothing/head/roguetown/helmet/kettle/aalloy

/datum/outfit/job/roguetown/undead_horde/khopesh/pre_equip(mob/living/carbon/human/H, visualsOnly)
	. = ..()
	H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_JOURNEYMAN, TRUE)
	r_hand = /obj/item/rogueweapon/sword/sabre/alloy
	l_hand = /obj/item/rogueweapon/shield/tower/metal/alloy

/datum/outfit/job/roguetown/undead_horde/greatsword/pre_equip(mob/living/carbon/human/H, visualsOnly)
	. = ..()
	H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
	r_hand = /obj/item/rogueweapon/greatsword/aalloy

/datum/outfit/job/roguetown/undead_horde/bardiche/pre_equip(mob/living/carbon/human/H, visualsOnly)
	. = ..()
	H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_JOURNEYMAN, TRUE)
	r_hand = /obj/item/rogueweapon/halberd/bardiche/aalloy

/datum/outfit/job/roguetown/undead_horde/spear/pre_equip(mob/living/carbon/human/H, visualsOnly)
	. = ..()
	H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_JOURNEYMAN, TRUE)
	r_hand = /obj/item/rogueweapon/spear/aalloy

/datum/outfit/job/roguetown/undead_horde/mace/pre_equip(mob/living/carbon/human/H, visualsOnly)
	. = ..()
	H.adjust_skillrank_up_to(/datum/skill/combat/maces, SKILL_LEVEL_JOURNEYMAN, TRUE)
	H.adjust_skillrank_up_to(/datum/skill/combat/shields, SKILL_LEVEL_JOURNEYMAN, TRUE)
	r_hand = /obj/item/rogueweapon/mace/alloy
	l_hand = /obj/item/rogueweapon/shield/tower/metal/alloy

/datum/outfit/job/roguetown/undead_horde/crossbow/pre_equip(mob/living/carbon/human/H, visualsOnly)
	. = ..()
	H.STAPER = 12
	H.adjust_skillrank_up_to(/datum/skill/combat/crossbows, SKILL_LEVEL_JOURNEYMAN, TRUE)
	H.upgrade_ai_tree(/datum/behavior_tree/node/selector/human_npc_tree/archer)
	backr = /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/aalloy
	backl = /obj/item/quiver/bolt/conjured
