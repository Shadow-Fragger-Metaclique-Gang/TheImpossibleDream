/datum/horde_theme
	var/name = "horde"
	var/announcement = "The horde stirs in the wood."
	var/weight = 10
	var/list/units = list()
	var/group_min = 2
	var/group_max = 4
	var/kinship = 60

/datum/horde_theme/proc/roll_units(datum/horde_night/night)
	return units.Copy()

/datum/horde_theme/proc/all_units()
	return units

/datum/horde_theme/deadites
	name = "Deadites"
	announcement = "The stench of rot rolls out of the trees. The dead are walking."
	group_min = 2
	group_max = 5
	units = list(
		/mob/living/carbon/human/species/npc/deadite = 30,
		/mob/living/simple_animal/hostile/retaliate/rogue/mudcrab/cabbit/undead = 8,
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat/undead = 8,
		/mob/living/simple_animal/hostile/retaliate/rogue/fox/undead = 8,
		/mob/living/simple_animal/hostile/retaliate/rogue/wolf_undead = 8,
		/mob/living/simple_animal/hostile/retaliate/rogue/saiga/undead = 3,
		/mob/living/simple_animal/hostile/retaliate/rogue/boar/undead = 3,
		/mob/living/simple_animal/hostile/retaliate/rogue/troll/undead = 3,
	)

/datum/horde_theme/deadites/roll_units(datum/horde_night/night)
	if(night.number == 1)
		return list(/mob/living/carbon/human/species/npc/deadite = 1)
	return ..()

/datum/horde_theme/skeletons
	name = "Skeletons"
	announcement = "Bones rattle somewhere past the treeline."
	units = list(
		/mob/living/carbon/human/species/skeleton/npc/supereasy = 10,
		/mob/living/carbon/human/species/skeleton/npc/easy = 10,
		/mob/living/carbon/human/species/skeleton/npc/medium = 8,
		/mob/living/carbon/human/species/skeleton/npc/pirate = 6,
		/mob/living/carbon/human/species/skeleton/npc/archer = 6,
		/mob/living/carbon/human/species/skeleton/npc/bogguard = 4,
		/mob/living/carbon/human/species/skeleton/npc/bogguard/archer = 3,
		/mob/living/carbon/human/species/skeleton/npc/hard = 4,
		/mob/living/carbon/human/species/dwarfskeleton/ambush = 2,
	)

/datum/horde_theme/undead
	name = "Undead"
	announcement = "Graves split open across the wood. Every kind of dead thing is coming."
	units = list(
		/mob/living/carbon/human/species/npc/deadite = 15,
		/mob/living/carbon/human/species/skeleton/npc/supereasy = 8,
		/mob/living/carbon/human/species/skeleton/npc/easy = 8,
		/mob/living/carbon/human/species/skeleton/npc/medium = 6,
		/mob/living/carbon/human/species/skeleton/npc/archer = 4,
		/mob/living/carbon/human/species/skeleton/npc/hard = 3,
		/mob/living/simple_animal/hostile/rogue/dragger = 6,
		/mob/living/simple_animal/hostile/rogue/haunt = 4,
		/mob/living/simple_animal/hostile/retaliate/rogue/wolf_undead = 5,
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat/undead = 5,
	)

/datum/horde_theme/troops
	name = "Conventional Troops"
	group_min = 2
	group_max = 5
	var/list/companies = list(
		"sea raiders" = list(
			/mob/living/carbon/human/species/human/northern/searaider/ambush = 10,
			/mob/living/carbon/human/species/human/northern/searaider/archer/ambush = 5,
			/mob/living/carbon/human/species/human/northern/searaider/huscarl/ambush = 2,
		),
		"highwaymen" = list(
			/mob/living/carbon/human/species/human/northern/highwayman/ambush = 10,
			/mob/living/carbon/human/species/human/northern/highwayman/light = 6,
			/mob/living/carbon/human/species/human/northern/highwayman/archer = 5,
			/mob/living/carbon/human/species/human/northern/highwayman/crossbowman = 4,
			/mob/living/carbon/human/species/human/northern/highwayman/bulwark = 4,
			/mob/living/carbon/human/species/human/northern/highwayman/mount_reaver = 2,
			/mob/living/carbon/human/species/human/northern/highwayman/road_knight = 2,
			/mob/living/carbon/human/species/human/northern/highwayman/sharpshooter = 2,
		),
		"drow" = list(
			/mob/living/carbon/human/species/elf/dark/drowraider/ambush = 10,
			/mob/living/carbon/human/species/elf/dark/drowraider/archer/ambush = 5,
			/mob/living/carbon/human/species/elf/dark/drowraider/drider/ambush = 1,
		),
	)
	var/list/company_announcements = list(
		"sea raiders" = "Horns sound from the coast road. Sea raiders have come for plunder.",
		"highwaymen" = "Torches bob between the trees. The highwaymen want everything you have.",
		"drow" = "Pale shapes slip out of the deep places. The drow are hunting tonight.",
	)

/datum/horde_theme/troops/roll_units(datum/horde_night/night)
	var/company = SShorde.pick_warband(companies, night.tier_cap)
	night.flavor = company_announcements[company]
	var/list/roster = companies[company]
	return roster.Copy()

/datum/horde_theme/troops/all_units()
	. = list()
	for(var/company in companies)
		. += companies[company]

/datum/horde_theme/greenskins
	name = "Greenskins"
	announcement = "War drums thud in the dark. The greenskins are coming."
	group_min = 3
	group_max = 6
	units = list(
		/mob/living/carbon/human/species/goblin/npc/ambush = 30,
		/mob/living/carbon/human/species/goblin/npc/archer = 10,
		/mob/living/carbon/human/species/hobgoblin/npc/ambush = 10,
		/mob/living/carbon/human/species/orc/npc/footsoldier = 8,
		/mob/living/carbon/human/species/orc/npc/archer = 5,
		/mob/living/carbon/human/species/orc/npc/marauder = 4,
		/mob/living/carbon/human/species/orc/npc/berserker = 4,
		/mob/living/carbon/human/species/orc/npc/warlord = 1,
		/mob/living/carbon/human/species/orc/npc/juggernaut = 1,
		/mob/living/simple_animal/hostile/retaliate/rogue/troll = 3,
		/mob/living/simple_animal/hostile/retaliate/rogue/troll/bog = 2,
		/mob/living/simple_animal/hostile/retaliate/rogue/troll/cave = 1,
	)

/datum/horde_theme/wildlife
	name = "Wildlife"
	announcement = "The forest itself has turned hungry. Every beast in the wood is on the move."
	kinship = 80
	units = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat = 12,
		/mob/living/simple_animal/hostile/retaliate/rogue/wolf = 12,
		/mob/living/simple_animal/hostile/retaliate/rogue/mole = 6,
		/mob/living/simple_animal/hostile/retaliate/rogue/mossback = 6,
		/mob/living/simple_animal/hostile/retaliate/rogue/direbear = 3,
		/mob/living/simple_animal/hostile/retaliate/rogue/spider = 8,
		/mob/living/simple_animal/hostile/retaliate/rogue/spider/mutated = 4,
		/mob/living/simple_animal/hostile/retaliate/rogue/mirespider = 8,
		/mob/living/simple_animal/hostile/rogue/mirespider_paralytic = 2,
		/mob/living/simple_animal/hostile/rogue/mirespider_lurker = 2,
		/mob/living/simple_animal/hostile/rogue/mirespider_lurker/mushroom = 1,
	)

/datum/horde_theme/magical
	name = "Magical Creatures"
	group_min = 2
	group_max = 4
	var/list/courts = list(
		"elementals" = list(
			/mob/living/simple_animal/hostile/retaliate/rogue/elemental/crawler = 10,
			/mob/living/simple_animal/hostile/retaliate/rogue/elemental/warden = 5,
			/mob/living/simple_animal/hostile/retaliate/rogue/elemental/behemoth = 1,
		),
		"fae" = list(
			/mob/living/simple_animal/hostile/retaliate/rogue/fae/sprite = 10,
			/mob/living/simple_animal/hostile/retaliate/rogue/fae/glimmerwing = 5,
			/mob/living/simple_animal/hostile/retaliate/rogue/fae/dryad = 2,
			/mob/living/simple_animal/hostile/retaliate/rogue/fae/sylph = 1,
		),
		"infernals" = list(
			/mob/living/simple_animal/hostile/retaliate/rogue/infernal/imp = 10,
			/mob/living/simple_animal/hostile/retaliate/rogue/infernal/hellhound = 6,
			/mob/living/simple_animal/hostile/retaliate/rogue/infernal/watcher = 2,
			/mob/living/simple_animal/hostile/retaliate/rogue/infernal/fiend = 1,
		),
	)
	var/list/court_announcements = list(
		"elementals" = "The ground groans and the stones begin to walk.",
		"fae" = "Laughter drifts through the trees, bright and cruel. The fae have come to play.",
		"infernals" = "The air reeks of brimstone. Something has torn the veil open.",
	)

/datum/horde_theme/magical/roll_units(datum/horde_night/night)
	var/court = SShorde.pick_warband(courts, night.tier_cap)
	night.flavor = court_announcements[court]
	var/list/roster = courts[court]
	return roster.Copy()

/datum/horde_theme/magical/all_units()
	. = list()
	for(var/court in courts)
		. += courts[court]

/datum/horde_mutator
	var/name = "mutator"
	var/announcement
	var/weight = 10
	var/list/themes
	var/min_history = 0
	var/budget_mult = 1
	var/cap_mult = 1
	var/cost_mult = 1
	var/tier_cap_mult = 1
	var/tier_bias = 0
	var/tier_floor = 0
	var/group_min
	var/group_max
	var/kinship
	var/spawn_gap = 0
	var/calm = FALSE
	var/replaces_theme = FALSE
	var/list/units
	var/list/rear_units

/datum/horde_mutator/proc/compatible(datum/horde_theme/theme, list/history)
	if(length(history) < min_history)
		return FALSE
	return !themes || is_type_in_list(theme, themes)

/datum/horde_mutator/proc/roll_units(datum/horde_night/night, list/history)
	if(units)
		return units.Copy()
	return null

/datum/horde_mutator/restless_dead
	name = "Restless Dead"
	announcement = "So many of them. The dead are coming in droves."
	weight = 20
	themes = list(/datum/horde_theme/deadites, /datum/horde_theme/undead)
	cap_mult = 1.75
	cost_mult = 0.6
	tier_bias = -1
	group_min = 4
	group_max = 7
	units = list(
		/mob/living/carbon/human/species/npc/deadite = 20,
		/mob/living/simple_animal/hostile/retaliate/rogue/mudcrab/cabbit/undead = 5,
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat/undead = 5,
	)

/datum/horde_mutator/pack_attack
	name = "Pack Attack"
	announcement = "Howls answer howls in every direction. The packs are hunting together."
	weight = 20
	themes = list(/datum/horde_theme/wildlife)
	tier_cap_mult = 1.4
	group_min = 3
	group_max = 6
	kinship = 100
	units = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/wolf = 10,
		/mob/living/simple_animal/hostile/retaliate/rogue/wolf/dire = 3,
		/mob/living/simple_animal/hostile/retaliate/rogue/direbear = 3,
	)

/datum/horde_mutator/heavy_assault
	name = "Heavy Assault"
	announcement = "Fewer of them tonight, but the ground shakes under their tread."
	min_history = 2
	budget_mult = 1.15
	cap_mult = 0.6
	tier_cap_mult = 1.8
	tier_bias = 2
	tier_floor = 0.4
	group_min = 1
	group_max = 2

/datum/horde_mutator/lich_hunt
	name = "Lich Hunt"
	announcement = "Shields lock and bowstrings creak. Someone is commanding the dead."
	weight = 20
	themes = list(/datum/horde_theme/skeletons)
	group_min = 5
	group_max = 8
	kinship = 0
	units = list(
		/mob/living/carbon/human/species/skeleton/npc/easy = 10,
		/mob/living/carbon/human/species/skeleton/npc/medium = 8,
		/mob/living/carbon/human/species/skeleton/npc/pirate = 5,
		/mob/living/carbon/human/species/skeleton/npc/hard = 4,
		/mob/living/carbon/human/species/skeleton/npc/archer = 8,
		/mob/living/carbon/human/species/skeleton/npc/bogguard/archer = 4,
	)
	rear_units = list(
		/mob/living/carbon/human/species/skeleton/npc/archer,
		/mob/living/carbon/human/species/skeleton/npc/bogguard/archer,
	)

/datum/horde_mutator/reckoning
	name = "The Reckoning"
	announcement = "Everything you have faced before is coming back at once, and it has brought its best."
	weight = 6
	min_history = 2
	replaces_theme = TRUE
	tier_cap_mult = 1.5
	tier_bias = 1
	tier_floor = 0.35

/datum/horde_mutator/reckoning/roll_units(datum/horde_night/night, list/history)
	. = list()
	for(var/datum/horde_night/past as anything in history)
		for(var/unit in past.roster)
			.[unit] = max(.[unit], past.roster[unit])

/datum/horde_mutator/eerie_evening
	name = "Eerie Evening"
	announcement = "The wood is quiet. Too quiet."
	budget_mult = 0.35
	cap_mult = 0.5
	group_min = 1
	group_max = 2
	spawn_gap = 90 SECONDS
	calm = TRUE
