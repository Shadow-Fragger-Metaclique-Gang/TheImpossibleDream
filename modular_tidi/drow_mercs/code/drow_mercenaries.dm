/datum/advclass/mercenary/anthrax
	name = "Crocs de l'araignée Cavalier"
	tutorial = "The Crocs de l'araignée, translated literally to mean \"Spider's Teeth\", is a renowned collective of blades, \
	whips, and riders for hire often employed in the vast drow undercity complexes and occasionally the surface above. \
	Infamous for their battlefrenzy, sadism, and mastery over arachnid cavalry, a member of the Spider's Teeth stands among some of the \
	fiercest if cruelest warriors in Psydonia. Dark elves ultimately are only truly aligned to themselves and their own interests; \
	this trait makes them surprisingly pragmatic and straightforward mercenaries, as a drow can be counted on to do any job so long as the \
	price is right and it serves whatever higher ambition they might have."
	outfit = /datum/outfit/job/roguetown/mercenary/crocs
	cmode_music = 'modular_tidi/drow_mercs/sounds/combat_delf.ogg'
	extra_context = "Choose from the drow arsenal, then choose a summonable drider or an Athletics bonus. Female drow gain Nutcracker and Bedbreaker; males lose one Strength and Fortune and gain one Speed and Willpower."

/datum/advclass/mercenary/anthrax_assassin
	name = "Crocs de l'araignée Assassin"
	tutorial = "The Crocs de l'araignée, translated literally to mean \"Spider's Teeth\", is a renowned collective of blades, whips, and riders for hire often employed in the vast drow undercity complexes and occasionally the surface above. Infamous for their battlefrenzy, sadism, and mastery over arachnid cavalry, a member of the Spider's Teeth stands among some of the fiercest if cruelest warriors in Psydonia. Dark elves ultimately are only truly aligned to themselves and their own interests; this trait makes them surprisingly pragmatic and straightforward mercenaries, as a drow can be counted on to do any job so long as the price is right and it serves whatever higher ambition they might have."
	outfit = /datum/outfit/job/roguetown/mercenary/crocsass
	cmode_music = 'modular_tidi/drow_mercs/sounds/combat_delf.ogg'
	extra_context = "Choose a bow, crossbow, or paired drow weapons, then a summonable drider or an Athletics bonus. Female drow gain Nutcracker and Bedbreaker; males lose one Strength and Fortune and gain one Speed and Willpower."
	subclass_stats = list(
		STATKEY_WIL = 2,
		STATKEY_PER = 1,
		STATKEY_INT = 1,
		STATKEY_SPD = 2,
		STATKEY_STR = -1
	)

/datum/outfit/job/roguetown/mercenary/crocs/pre_equip(mob/living/carbon/human/H)
	..()
	H.faction |= FACTION_SPIDER_LOWERS
	if(H.mind)
		var/weapons = list("Sabre","Shotel","Aruval","Hooksword","Falx","Greatsabre","Thrusting Longsword","Kriegmesser","Whip","Urumi","Bardiche","Spined Greatflail - 12 STR MIN","Hefty Greatflail - 12 STR MIN")
		var/weapon_choice = input(H, "Choose your weapon.", "How do you kill?") as anything in weapons
		switch(weapon_choice)
			if("Sabre")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/sabre/stalker
			if("Shotel")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/long/shotel/stalker
			if("Aruval")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/long/rhomphaia/stalker
			if("Hooksword")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/sabre/hook/stalker
			if("Falx")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/falx/stalker
			if("Greatsabre")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/long/elf/stalker
			if("Thrusting Longsword")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/long/stalker
			if("Kriegmesser")
				H.adjust_skillrank_up_to(/datum/skill/combat/swords, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				beltr = /obj/item/rogueweapon/scabbard/sword
				r_hand = /obj/item/rogueweapon/sword/long/kriegmesser/stalker
			if("Whip")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				r_hand = /obj/item/rogueweapon/whip/spiderwhip
			if("Urumi")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield
				r_hand = /obj/item/rogueweapon/whip/urumi/spider
			if("Bardiche")
				H.adjust_skillrank_up_to(/datum/skill/combat/polearms, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/shield/tower/spidershield//intentionally not the gwstrap, the bardiche pairs well with shield, much the same as nomad spear
				r_hand = /obj/item/rogueweapon/halberd/bardiche/stalker
			if("Spined Greatflail - 12 STR MIN")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/scabbard/gwstrap
				r_hand = /obj/item/rogueweapon/flail/peasantwarflail/stalker
			if("Hefty Greatflail - 12 STR MIN")
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
				backr = /obj/item/rogueweapon/scabbard/gwstrap
				r_hand = /obj/item/rogueweapon/flail/peasantwarflail/stalker/alt
		var/riding = list("I'm a spider-rider", "I'm a foot-soldier")
		var/ridingchoice = input(H, "Choose your training.", "MOUNT OR FOOT") as anything in riding
		switch(ridingchoice)
			if("I'm a spider-rider")
				apply_virtue(H, new /datum/virtue/utility/riding)
			if("I'm a foot-soldier")
				H.adjust_skillrank_up_to(/datum/skill/misc/athletics, SKILL_LEVEL_EXPERT, TRUE)
		var/helmets = list("Full Chain Coif + Mantle", "Smiling Bascinet", "Winged Armet")
		var/helmet_choice = input(H, "How do you dress?", "Get dressed.") as anything in helmets
		switch(helmet_choice)
			if("Full Chain Coif + Mantle")
				head = /obj/item/clothing/neck/roguetown/chaincoif/full/black
			if("Smiling Bascinet")
				head = /obj/item/clothing/head/roguetown/helmet/bascinet/pigface/shadowplate
			if("Winged Armet")
				head = /obj/item/clothing/head/roguetown/helmet/heavy/knight/shadowplate

	shoes = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
	belt = /obj/item/storage/belt/rogue/leather/black
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants/shadowpants/maille
	backl = /obj/item/storage/backpack/rogue/satchel/black
	backpack_contents = list(
		/obj/item/roguekey/mercenary = 1,
		/obj/item/storage/belt/rogue/pouch/coins/poor = 1,
		/obj/item/rogueweapon/huntingknife/idagger/steel/corroded/dirk = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1
		)
	armor = /obj/item/clothing/suit/roguetown/armor/plate/fluted/shadowplate
	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/shadowrobe
	gloves = /obj/item/clothing/gloves/roguetown/plate/shadowgauntlets
	wrists = /obj/item/clothing/wrists/roguetown/bracers/leather/heavy
	mask = /obj/item/clothing/mask/rogue/facemask/shadowfacemask
	neck = /obj/item/clothing/neck/roguetown/chaincoif/chainmantle
	beltl = /obj/item/rope/chain


	if(H.gender == FEMALE)
		ADD_TRAIT(H, TRAIT_DEATHBYSNUSNU, TRAIT_GENERIC)
		ADD_TRAIT(H, TRAIT_NUTCRACKER, TRAIT_GENERIC) // female drow have a certain stereotype

	if(H.gender == MALE)
		H.change_stat(STATKEY_STR, -1)
		H.change_stat(STATKEY_LCK, -1)//you dont want to be a male underdwelling drow
		H.change_stat(STATKEY_WIL, 1)//more likely to have been beaten = more pain tolerance
		H.change_stat(STATKEY_SPD, 1)

	if(H.age == AGE_MIDDLEAGED)
		ADD_TRAIT(H, TRAIT_GOODLOVER, TRAIT_GENERIC) // YEARS of experience

	if(H.age == AGE_OLD)
		ADD_TRAIT(H, TRAIT_GOODLOVER, TRAIT_GENERIC) // YEARS of experience
		ADD_TRAIT(H, TRAIT_BEAUTIFUL, TRAIT_GENERIC) // no comment
		H.adjust_skillrank_up_to(/datum/skill/misc/riding, SKILL_LEVEL_MASTER, TRUE)//sex joke


	H.merctype = 15

/datum/outfit/job/roguetown/mercenary/crocsass/pre_equip(mob/living/carbon/human/H)
	..()
	H.faction |= FACTION_SPIDER_LOWERS
	if(H.mind)
		var/weapons = list("Slurbow","Shortbow","Dual Daggers","Dual Sabres","Dual Hookswords","Dual Falx","Dual Shotel","Dual Whips - 10 STR Min", "Dual Urumi")
		var/weapon_choice = input(H, "Choose your weapon.", "How do you kill?") as anything in weapons
		switch(weapon_choice)
			if("Slurbow")
				H.adjust_skillrank_up_to(/datum/skill/combat/crossbows, SKILL_LEVEL_EXPERT, TRUE)
				r_hand = /obj/item/gun/ballistic/revolver/grenadelauncher/crossbow/slurbow/stalker
				beltl = /obj/item/rogueweapon/sword/falx/stalker//backup
				beltr =  /obj/item/quiver/bolt/light
			if("Shortbow")
				H.adjust_skillrank_up_to(/datum/skill/combat/bows, SKILL_LEVEL_EXPERT, TRUE)
				r_hand = /obj/item/rogueweapon/sword/falx/stalker//backup
				backr = /obj/item/gun/ballistic/revolver/grenadelauncher/bow
				beltr = /obj/item/quiver/poisonarrows
			if("Dual Daggers")
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				beltl = /obj/item/rogueweapon/scabbard/sheath
				r_hand = /obj/item/rogueweapon/huntingknife/idagger/steel/corroded/dirk
			if("Dual Hookswords")
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				backr = /obj/item/rogueweapon/scabbard/sword
				beltl = /obj/item/rogueweapon/scabbard/sword
				beltr = /obj/item/rogueweapon/sword/sabre/hook/stalker
				r_hand = /obj/item/rogueweapon/sword/sabre/hook/stalker
			if("Dual Falx")
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				backr = /obj/item/rogueweapon/scabbard/sword
				beltl = /obj/item/rogueweapon/scabbard/sword
				beltr = /obj/item/rogueweapon/sword/falx/stalker
				r_hand = /obj/item/rogueweapon/sword/falx/stalker
			if("Dual Sabers")
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				backr = /obj/item/rogueweapon/scabbard/sword
				beltl = /obj/item/rogueweapon/scabbard/sword
				beltr = /obj/item/rogueweapon/sword/sabre/stalker
				r_hand = /obj/item/rogueweapon/sword/sabre/stalker
			if("Dual Shotel")
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				backr = /obj/item/rogueweapon/scabbard/sword
				beltl = /obj/item/rogueweapon/scabbard/sword
				beltr = /obj/item/rogueweapon/sword/long/shotel/stalker
				r_hand = /obj/item/rogueweapon/sword/long/shotel/stalker
			if("Dual Whips - 10 STR Min")//hilarious
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
				beltr = /obj/item/rogueweapon/whip/spiderwhip
				beltl = /obj/item/rogueweapon/whip/spiderwhip
			if("Dual Urumi")
				ADD_TRAIT(H, TRAIT_DUALWIELDER, TRAIT_GENERIC)
				H.adjust_skillrank_up_to(/datum/skill/combat/whipsflails, SKILL_LEVEL_JOURNEYMAN, TRUE)
				beltr = /obj/item/rogueweapon/whip/urumi/spider
				beltl = /obj/item/rogueweapon/whip/urumi/spider
		var/riding = list("I'm a spider-rider", "I'm a foot-soldier")
		var/ridingchoice = input(H, "Choose your training.", "MOUNT OR FOOT") as anything in riding
		switch(ridingchoice)
			if("I'm a spider-rider")
				apply_virtue(H, new /datum/virtue/utility/riding)
			if("I'm a foot-soldier")
				H.adjust_skillrank_up_to(/datum/skill/misc/athletics, SKILL_LEVEL_EXPERT, TRUE)
		var/helmets = list("Full Chain Coif + Mantle", "Smiling Bascinet")
		var/helmet_choice = input(H, "How do you dress?", "Get dressed.") as anything in helmets
		switch(helmet_choice)
			if("Full Chain Coif + Mantle")
				head = /obj/item/clothing/neck/roguetown/chaincoif/full/black
			if("Smiling Bascinet")
				head = /obj/item/clothing/head/roguetown/helmet/bascinet/pigface/shadowplate

	shirt = /obj/item/clothing/suit/roguetown/armor/gambeson/heavy/shadowrobe
	armor = /obj/item/clothing/suit/roguetown/armor/leather/heavy/coat/shadowvest
	cloak = /obj/item/clothing/cloak/half/shadowcloak
	gloves = /obj/item/clothing/gloves/roguetown/fingerless/shadowgloves/elflock
	wrists = /obj/item/clothing/wrists/roguetown/bracers/leather/heavy
	mask = /obj/item/clothing/mask/rogue/shepherd/shadowmask/delf
	neck = /obj/item/clothing/neck/roguetown/chaincoif/chainmantle
	backl = /obj/item/storage/backpack/rogue/satchel/black
	backpack_contents = list(
		/obj/item/roguekey/mercenary = 1,
		/obj/item/storage/belt/rogue/pouch/coins/poor = 1,
		/obj/item/rogueweapon/huntingknife/idagger/steel/corroded/dirk = 1,
		/obj/item/rogueweapon/scabbard/sheath = 1,
		/obj/item/lockpick = 1
		)
	shoes = /obj/item/clothing/shoes/roguetown/boots/leather/reinforced
	belt = /obj/item/storage/belt/rogue/leather/black
	pants = /obj/item/clothing/under/roguetown/heavy_leather_pants/shadowpants

	if(H.gender == FEMALE)
		ADD_TRAIT(H, TRAIT_DEATHBYSNUSNU, TRAIT_GENERIC)
		ADD_TRAIT(H, TRAIT_NUTCRACKER, TRAIT_GENERIC) // female drow have a certain stereotype

	if(H.gender == MALE)
		H.change_stat(STATKEY_STR, -1)
		H.change_stat(STATKEY_LCK, -1)//you dont want to be a male underdwelling drow
		H.change_stat(STATKEY_WIL, 1)//more likely to have been beaten = more pain tolerance
		H.change_stat(STATKEY_SPD, 1)

	if(H.age == AGE_MIDDLEAGED)
		ADD_TRAIT(H, TRAIT_GOODLOVER, TRAIT_GENERIC) // YEARS of experience

	if(H.age == AGE_OLD)
		ADD_TRAIT(H, TRAIT_GOODLOVER, TRAIT_GENERIC) // YEARS of experience
		ADD_TRAIT(H, TRAIT_BEAUTIFUL, TRAIT_GENERIC) // no comment
		H.adjust_skillrank_up_to(/datum/skill/misc/riding, SKILL_LEVEL_MASTER, TRUE)//sex joke

	H.merctype = 15
