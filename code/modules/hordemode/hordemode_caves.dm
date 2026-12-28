/area/rogue/under/strata/horde
	rock_look = /datum/rock_look/earth
	cave_mouths = 5
	cave_apart = list(
		/mob/living/carbon/human/species/skeleton/npc/fallen = 10,
		/obj/random/spider/strong = 40,
	)
	cave_bedrock = 1
	cave_biomes = list(
		/datum/cave_biome/hollows,
		/datum/cave_biome/weeping,
		/datum/cave_biome/fungal,
		/datum/cave_biome/silk,
		/datum/cave_biome/ember,
		/datum/cave_biome/underdark,
	)
	cave_mix = list(
		list(0, 0, 1, 1, 3, 9),
		list(2, 3, 4, 4, 1, 1),
		list(6, 4, 3, 2, 0, 0),
	)
	cave_finds = list(
		/datum/cave_scene/stash = 35,
	)

/datum/cave_scene/stash
	dead_end = TRUE
	far = 70
	reach = 2
	soil = TRUE
	heart = list(
		/obj/structure/closet/dirthole/closed/loot/stash = 1,
		/mob/living/carbon/human/species/skeleton/npc/supereasy/fallen = 2,
		/mob/living/carbon/human/species/skeleton/npc/easy/fallen = 1,
	)
	fill = list(
		/obj/item/natural/stone = 15,
	)

/obj/structure/closet/dirthole/closed/loot/stash
	var/wake_chance = 10
	var/wake_reach = 3
	var/list/chests = list(
		/obj/structure/closet/crate/chest/coffinlootbox = 3,
		/obj/structure/closet/crate/chest/coffinlootbox_middle = 2,
		/obj/structure/closet/crate/chest/coffinlootbox_high = 1,
	)

/obj/structure/closet/dirthole/closed/loot/stash/open(mob/living/user)
	if(!hole_looted)
		hole_looted = TRUE
		var/chest = pickweight(chests)
		new chest(mastert || get_turf(src))
		if(prob(wake_chance))
			for(var/mob/living/carbon/human/species/skeleton/npc/sleeper in range(wake_reach, src))
				sleeper.rise_again(user)
	return ..()

/datum/controller/subsystem/horde/proc/rouse_fallen()
	for(var/mob/living/intruder in GLOB.player_list)
		var/area/here = get_area(intruder)
		if(intruder.stat == DEAD || !here?.ambush_in_dark)
			continue
		for(var/mob/living/carbon/human/species/skeleton/npc/fallen/sleeper in range(fallen_reach, get_turf(intruder)))
			if(can_see(sleeper, intruder, fallen_reach))
				sleeper.disturb(intruder)

/datum/cave_scene/ossuary
	heart = list(
		/mob/living/carbon/human/species/skeleton/npc/fallen = 5,
	)
	fill = list(
		/mob/living/carbon/human/species/skeleton/npc/fallen = 10,
		/obj/item/natural/stone = 12,
	)

/datum/cave_scene/rockfall
	heart = list(
		/obj/structure/roguerock = 3,
		/obj/item/natural/rock = 2,
	)
	fill = list(
		/obj/structure/roguerock = 8,
		/obj/item/natural/stone = 25,
	)

/datum/cave_scene/stinger_bed
	min_clear = 4
	reach = 2
	heart = list(
		/obj/structure/glowshroom = 6,
	)
	fill = list(
		/obj/structure/glowshroom = 45,
	)

/datum/cave_scene/drip_garden
	heart = list(
		/obj/structure/flora/rogueshroom = 2,
	)
	fill = list(
		/obj/structure/flora/tinymushrooms = 35,
	)

/datum/cave_scene/grove
	min_clear = 4
	reach = 4
	heart = list(
		/obj/structure/flora/mushroomcluster = 3,
		/obj/structure/flora/rogueshroom = 4,
	)
	fill = list(
		/obj/structure/flora/rogueshroom = 6,
		/obj/structure/flora/tinymushrooms = 40,
	)

/datum/cave_scene/fairy_ring
	heart = list(
		/obj/structure/flora/mushroomcluster/cute = 1,
	)
	rim_chance = 85
	rim = list(
		/obj/structure/flora/tinymushrooms/cute = 1,
	)

/datum/cave_scene/nest
	min_clear = 4
	reach = 6
	heart = list(
		/obj/structure/spider/cocoon = 3,
		/mob/living/simple_animal/hostile/retaliate/rogue/mirespider = 4,
		/mob/living/carbon/human/species/skeleton/npc/fallen = 2,
	)
	fill = list(
		/obj/structure/spider/stickyweb = 40,
		/mob/living/simple_animal/hostile/retaliate/rogue/mirespider = 6,
		/mob/living/carbon/human/species/skeleton/npc/fallen = 4,
	)

/datum/cave_scene/corpse_garden
	heart = list(
		/mob/living/carbon/human/species/skeleton/npc/fallen = 3,
		/obj/structure/flora/rogueshroom/happy = 3,
	)
	fill = list(
		/mob/living/carbon/human/species/skeleton/npc/fallen = 6,
		/obj/structure/flora/tinymushrooms = 20,
	)

/datum/cave_biome/hollows
	area_type = /area/rogue/under/cave/horde
	patch_type = /turf/open/floor/rogue/dirt
	patch_cover = 45
	scatter = list(
		/obj/item/natural/stone = 30,
		/obj/structure/flora/roguegrass = 30,
		/obj/structure/flora/tinymushrooms = 10,
		/mob/living/carbon/human/species/skeleton/npc/fallen = 4,
		/obj/structure/flora/roguegrass/herb/random = 4,
	)
	bulk = list(
		/obj/structure/roguerock = 30,
		/obj/item/natural/rock = 14,
		/obj/structure/flora/rogueshroom = 8,
		/obj/structure/glowshroom = 3,
	)
	fringe_chance = 2
	fringe = list(
		/obj/effect/decal/cleanable/dirt/cobweb = 3,
		/obj/structure/fluff/walldeco/vinez = 2,
	)
	scene_chance = 25
	scenes = list(
		/datum/cave_scene/ossuary = 3,
		/datum/cave_scene/rockfall = 2,
	)

/datum/cave_biome/weeping
	area_type = /area/rogue/under/cavewet/horde
	floor_type = /turf/open/floor/rogue/dirt
	patch_type = /turf/open/floor/rogue/stone/naturalstone
	pool = "w"
	pool_cover = 12
	scatter_chance = 16
	scatter = list(
		/obj/structure/flora/roguegrass = 50,
		/obj/structure/flora/tinymushrooms = 18,
		/obj/item/natural/stone = 14,
		/obj/structure/flora/roguegrass/herb/random = 8,
	)
	bulk = list(
		/obj/structure/flora/rogueshroom = 20,
		/obj/structure/roguerock = 20,
		/obj/structure/glowshroom = 6,
	)
	fringe_chance = 4
	fringe = list(
		/obj/structure/fluff/walldeco/vinez = 5,
		/obj/effect/decal/cleanable/dirt/cobweb = 1,
	)
	shore_chance = 30
	shore = list(
		/obj/structure/flora/tinymushrooms = 6,
		/obj/item/natural/stone = 3,
	)
	scene_chance = 25
	scenes = list(
		/datum/cave_scene/stinger_bed = 2,
		/datum/cave_scene/drip_garden = 3,
	)

/datum/cave_biome/fungal
	area_type = /area/rogue/under/cave/horde/fungal
	floor_type = /turf/open/floor/rogue/dirt/earth
	soil_type = /turf/open/floor/rogue/dirt/earth
	bank_type = /turf/open/floor/rogue/dirt/earth/bank
	patch_type = /turf/open/floor/rogue/stone/naturalstone
	patch_cover = 30
	pool = "a"
	pool_cover = 4
	scatter_chance = 24
	scatter = list(
		/obj/structure/flora/tinymushrooms = 50,
		/obj/structure/flora/roguegrass = 30,
		/obj/structure/flora/roguegrass/herb/random = 6,
		/obj/item/natural/stone = 6,
	)
	bulk_chance = 9
	bulk = list(
		/obj/structure/flora/rogueshroom = 50,
		/obj/structure/flora/mushroomcluster = 22,
		/obj/structure/flora/rogueshroom/happy/random = 5,
	)
	fringe_chance = 4
	fringe = list(
		/obj/structure/fluff/walldeco/vinez = 5,
		/obj/structure/fluff/walldeco/vinez/glow = 1,
	)
	scene_chance = 35
	scenes = list(
		/datum/cave_scene/grove = 3,
		/datum/cave_scene/fairy_ring = 2,
	)

/datum/cave_biome/silk
	area_type = /area/rogue/under/cave/spider/horde
	patch_type = /turf/open/floor/rogue/dirt
	patch_cover = 35
	scatter_chance = 22
	scatter = list(
		/obj/structure/spider/stickyweb/solo = 60,
		/mob/living/simple_animal/hostile/retaliate/rogue/mirespider = 5,
		/obj/random/spider/strong = 1,
		/obj/structure/flora/roguegrass = 16,
		/mob/living/carbon/human/species/skeleton/npc/fallen = 10,
		/obj/item/natural/stone = 10,
	)
	bulk = list(
		/obj/structure/roguerock = 30,
		/obj/structure/flora/rogueshroom = 10,
	)
	fringe_chance = 12
	fringe = list(
		/obj/effect/decal/cleanable/dirt/cobweb = 1,
	)
	scene_chance = 30
	scenes = list(
		/datum/cave_scene/nest = 3,
		/datum/cave_scene/ossuary = 1,
	)

/datum/cave_biome/ember
	area_type = /area/rogue/under/cavelava/horde
	floor_type = /turf/open/floor/rogue/volcanic
	soil_type = /turf/open/floor/rogue/dirt/earth
	bank_type = /turf/open/floor/rogue/dirt/earth/bank
	patch_type = /turf/open/floor/rogue/stone/naturalstone
	patch_cover = 35
	pool = "l"
	pool_cover = 9
	scatter = list(
		/obj/item/natural/stone = 40,
		/obj/structure/flora/roguegrass/thorn_bush = 20,
		/mob/living/carbon/human/species/skeleton/npc/fallen = 10,
	)
	bulk = list(
		/obj/structure/roguerock = 30,
		/obj/item/natural/rock = 10,
	)
	fringe_chance = 1.5
	fringe = list(
		/obj/structure/fluff/walldeco/vinez/red = 4,
		/obj/structure/fluff/walldeco/vinez/glow/red = 1,
	)
	shore_chance = 15
	shore = list(
		/obj/item/natural/stone = 1,
	)
	scene_chance = 20
	scenes = list(
		/datum/cave_scene/rockfall = 3,
		/datum/cave_scene/ossuary = 2,
	)

/datum/cave_biome/underdark
	area_type = /area/rogue/under/underdark/horde
	patch_type = /turf/open/floor/rogue/dirt/earth
	soil_type = /turf/open/floor/rogue/dirt/earth
	bank_type = /turf/open/floor/rogue/dirt/earth/bank
	patch_cover = 50
	pool = "a"
	pool_cover = 4
	scatter_chance = 20
	scatter = list(
		/obj/structure/flora/tinymushrooms = 40,
		/obj/structure/flora/roguegrass = 24,
		/obj/structure/flora/roguegrass/thorn_bush = 8,
		/obj/item/natural/stone = 8,
		/obj/structure/flora/roguegrass/herb/random = 5,
		/obj/structure/zizo_bane = 3,
	)
	bulk_chance = 8
	bulk = list(
		/obj/structure/flora/rogueshroom = 26,
		/obj/structure/flora/mushroomcluster = 26,
		/obj/structure/flora/rogueshroom/happy/random = 12,
		/obj/structure/roguerock = 16,
	)
	fringe_chance = 3
	fringe = list(
		/obj/structure/fluff/walldeco/vinez/blue = 5,
		/obj/structure/fluff/walldeco/vinez/glow/blue = 1,
		/obj/effect/decal/cleanable/dirt/cobweb = 1,
	)
	shore_chance = 10
	shore = list(
		/obj/item/natural/stone = 3,
		/mob/living/carbon/human/species/skeleton/npc/fallen = 2,
	)
	scene_chance = 25
	scenes = list(
		/datum/cave_scene/corpse_garden = 3,
		/datum/cave_scene/ossuary = 2,
	)

/area/rogue/under/cave/horde
	name = "The Hollows"
	rock_look = /datum/rock_look/earth
	first_time_text = "THE HOLLOWS"
	warden_area = FALSE
	loot_budget = 0
	ambush_in_dark = TRUE
	ambush_factions = list(
		QUEST_FACTION_FOREST_GOBLIN = 45,
		QUEST_FACTION_STRAY_DEADITE = 25,
	)
	ambush_mobs = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat = 35,
		/mob/living/simple_animal/hostile/retaliate/rogue/mole = 10,
	)

/area/rogue/under/cave/horde/fungal
	name = "The Fungal Warrens"
	first_time_text = "THE FUNGAL WARRENS"
	ambush_factions = list(
		QUEST_FACTION_MOON_GOBLIN = 50,
	)
	ambush_mobs = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/ooze_blob = 25,
		/mob/living/simple_animal/hostile/retaliate/rogue/mole = 15,
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat = 10,
	)
	area_sniff_message = "You smell mushrooms."

/area/rogue/under/cavewet/horde
	name = "The Weeping Caves"
	rock_look = /datum/rock_look/earth
	first_time_text = "THE WEEPING CAVES"
	warden_area = FALSE
	loot_budget = 0
	detail_text = null
	deathsight_message = "dripping caverns"
	area_sniff_message = "You smell wet stone."
	threat_region = ""
	ambush_in_dark = TRUE
	ambush_factions = list(
		QUEST_FACTION_SEA_GOBLIN = 30,
	)
	ambush_mobs = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/ooze_blob = 25,
		/mob/living/simple_animal/hostile/retaliate/rogue/mossback = 25,
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat = 20,
	)

/area/rogue/under/cave/spider/horde
	name = "The Silken Dark"
	rock_look = /datum/rock_look/earth
	first_time_text = "THE SILKEN DARK"
	warden_area = FALSE
	loot_budget = 0
	ambush_in_dark = TRUE
	ambush_factions = list(
		QUEST_FACTION_MIRESPIDER = 60,
	)
	ambush_mobs = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/mirespider = 40,
	)

/area/rogue/under/cavelava/horde
	name = "The Ember Veins"
	rock_look = /datum/rock_look/earth
	first_time_text = "THE EMBER VEINS"
	warden_area = FALSE
	loot_budget = 0
	threat_region = ""
	ambush_in_dark = TRUE
	ambush_factions = list(
		QUEST_FACTION_HELL_GOBLIN = 60,
		QUEST_FACTION_EARTH_ELEMENTAL = 40,
	)
	ambush_mobs = null

/area/rogue/under/underdark/horde
	name = "The Underdark"
	rock_look = /datum/rock_look/earth
	loot_budget = 0
	detail_text = null
	threat_region = ""
	ambush_in_dark = TRUE
	ambush_factions = list(
		QUEST_FACTION_DROW = 30,
		QUEST_FACTION_MIRESPIDER = 25,
		QUEST_FACTION_MOON_GOBLIN = 25,
		QUEST_FACTION_LICH_DEADITE = 10,
		QUEST_FACTION_MINOTAUR = 10,
	)
