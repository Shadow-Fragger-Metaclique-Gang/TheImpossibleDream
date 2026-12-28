/datum/npc_archetype/hired
	abstract_type = /datum/npc_archetype/hired
	category = FACTION_STATION
	body = /datum/npc_body/northern_commoner/soldier
	survival = SKILL_LEVEL_JOURNEYMAN

/datum/npc_archetype/hired/man_at_arms
	name = "Hired Man-at-Arms"
	job = "Man-at-Arms"
	statpack = /datum/npc_statpack/line/t2
	armor_training = ARMOR_CLASS_MEDIUM
	melee = SKILL_LEVEL_JOURNEYMAN
	brawl = SKILL_LEVEL_APPRENTICE
	athletics = SKILL_LEVEL_JOURNEYMAN
	loadouts = list(
		/datum/npc_loadout/armor/medium/hired_man_at_arms,
		/datum/npc_loadout/weapon/hired_man_at_arms,
	)

/datum/npc_archetype/hired/bowman
	name = "Hired Bowman"
	job = "Bowman"
	statpack = /datum/npc_statpack/marksman/t2
	armor_training = ARMOR_CLASS_MEDIUM
	melee = SKILL_LEVEL_APPRENTICE
	brawl = SKILL_LEVEL_APPRENTICE
	athletics = SKILL_LEVEL_JOURNEYMAN
	skills = list(/datum/skill/combat/bows = SKILL_LEVEL_EXPERT)
	loadouts = list(
		/datum/npc_loadout/armor/medium/hired_man_at_arms,
		/datum/npc_loadout/weapon/hired_bowman,
	)
	bt_tree = /datum/behavior_tree/node/selector/human_npc_tree/archer

/datum/npc_archetype/hired/crossbowman
	name = "Hired Crossbowman"
	job = "Crossbowman"
	statpack = /datum/npc_statpack/marksman/t2
	armor_training = ARMOR_CLASS_MEDIUM
	melee = SKILL_LEVEL_APPRENTICE
	brawl = SKILL_LEVEL_APPRENTICE
	athletics = SKILL_LEVEL_JOURNEYMAN
	skills = list(/datum/skill/combat/crossbows = SKILL_LEVEL_EXPERT)
	loadouts = list(
		/datum/npc_loadout/armor/medium/hired_man_at_arms,
		/datum/npc_loadout/weapon/hired_crossbowman,
	)
	bt_tree = /datum/behavior_tree/node/selector/human_npc_tree/archer

/datum/npc_archetype/hired/knight
	name = "Hired Knight"
	job = "Knight"
	statpack = /datum/npc_statpack/line/t4
	armor_training = ARMOR_CLASS_HEAVY
	melee = SKILL_LEVEL_EXPERT
	brawl = SKILL_LEVEL_JOURNEYMAN
	athletics = SKILL_LEVEL_EXPERT
	loadouts = list(
		/datum/npc_loadout/armor/heavy/hired_knight,
		/datum/npc_loadout/weapon/hired_knight,
	)

/datum/npc_loadout/armor/medium/hired_man_at_arms
	head = list(
		/obj/item/clothing/head/roguetown/helmet,
		/obj/item/clothing/head/roguetown/helmet/kettle,
		/obj/item/clothing/head/roguetown/helmet/bascinet,
		/obj/item/clothing/head/roguetown/helmet/sallet,
		/obj/item/clothing/head/roguetown/helmet/skullcap,
	)
	neck = /obj/item/clothing/neck/roguetown/gorget
	cloak = /obj/item/clothing/cloak/tabard/stabard/mercenary
	armor = list(
		/obj/item/clothing/suit/roguetown/armor/brigandine/light,
		/obj/item/clothing/suit/roguetown/armor/plate/scale,
		/obj/item/clothing/suit/roguetown/armor/chainmail/hauberk,
		/obj/item/clothing/suit/roguetown/armor/plate/cuirass,
	)
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson
	wrists = /obj/item/clothing/wrists/roguetown/bracers
	gloves = /obj/item/clothing/gloves/roguetown/plate/iron
	pants = list(
		/obj/item/clothing/under/roguetown/brigandinelegs,
		/obj/item/clothing/under/roguetown/chainlegs,
	)
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
	belt = /obj/item/storage/belt/rogue/leather

/datum/npc_loadout/armor/heavy/hired_knight
	head = list(
		/obj/item/clothing/head/roguetown/helmet/heavy/knight,
		/obj/item/clothing/head/roguetown/helmet/heavy/knight/armet,
		/obj/item/clothing/head/roguetown/helmet/heavy/bucket,
		/obj/item/clothing/head/roguetown/helmet/heavy/guard,
		/obj/item/clothing/head/roguetown/helmet/bascinet/pigface,
		/obj/item/clothing/head/roguetown/helmet/sallet/visored,
	)
	neck = /obj/item/clothing/neck/roguetown/bevor
	cloak = /obj/item/clothing/cloak/tabard/stabard/surcoat
	armor = list(
		/obj/item/clothing/suit/roguetown/armor/plate/full,
		/obj/item/clothing/suit/roguetown/armor/brigandine/heavy,
		/obj/item/clothing/suit/roguetown/armor/plate/cuirass/fluted,
	)
	shirt = /obj/item/clothing/suit/roguetown/armor/chainmail
	wrists = /obj/item/clothing/wrists/roguetown/bracers
	gloves = /obj/item/clothing/gloves/roguetown/plate
	pants = list(
		/obj/item/clothing/under/roguetown/platelegs,
		/obj/item/clothing/under/roguetown/chainlegs,
	)
	shoes = /obj/item/clothing/shoes/roguetown/boots/armor
	belt = /obj/item/storage/belt/rogue/leather/steel

/datum/npc_loadout/weapon/hired_man_at_arms
	weapons = list(
		list(/obj/item/rogueweapon/sword, /obj/item/rogueweapon/shield/iron),
		list(/obj/item/rogueweapon/mace/warhammer, /obj/item/rogueweapon/shield/iron),
		list(/obj/item/rogueweapon/stoneaxe/woodcut/steel, /obj/item/rogueweapon/shield/iron),
		list(/obj/item/rogueweapon/flail, /obj/item/rogueweapon/shield/heater),
		list(/obj/item/rogueweapon/mace, /obj/item/rogueweapon/shield/heater),
		list(/obj/item/rogueweapon/spear),
		list(/obj/item/rogueweapon/halberd),
		list(/obj/item/rogueweapon/greataxe),
	)

/datum/npc_loadout/weapon/hired_bowman
	r_hand = /obj/item/rogueweapon/sword
	backr = /obj/item/gun/ballistic/revolver/grenadelauncher/bow
	backl = /obj/item/quiver/npc

/datum/npc_loadout/weapon/hired_crossbowman
	r_hand = /obj/item/rogueweapon/sword
	backr = /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow
	backl = /obj/item/quiver/bolt/npc

/datum/npc_loadout/weapon/hired_knight
	weapons = list(
		list(/obj/item/rogueweapon/sword/long, /obj/item/rogueweapon/shield/tower/metal),
		list(/obj/item/rogueweapon/sword/sabre, /obj/item/rogueweapon/shield/tower/metal),
		list(/obj/item/rogueweapon/flail/sflail, /obj/item/rogueweapon/shield/tower/metal),
		list(/obj/item/rogueweapon/mace/warhammer/steel, /obj/item/rogueweapon/shield/tower/metal),
		list(/obj/item/rogueweapon/stoneaxe/battle, /obj/item/rogueweapon/shield/tower/metal),
		list(/obj/item/rogueweapon/greatsword/zwei),
		list(/obj/item/rogueweapon/mace/goden/steel),
		list(/obj/item/rogueweapon/eaglebeak/lucerne),
		list(/obj/item/rogueweapon/halberd),
		list(/obj/item/rogueweapon/estoc),
	)
