/datum/horde_theme
	var/name = "horde"
	var/announcement = "The horde stirs in the wood."
	var/weight = 10
	var/list/units = list()
	var/list/warbands
	var/list/warband_announcements
	var/list/mutator_omens
	var/list/breachers
	var/min_history = 0
	var/group_min = 2
	var/group_max = 4
	var/kinship = 60

/datum/horde_theme/proc/roll_units(datum/horde_night/night)
	if(!warbands)
		return units.Copy()
	if(!warbands[night.warband])
		night.warband = SShorde.pick_warband(warbands, night.tier_cap)
	night.flavor = warband_announcements[night.warband]
	var/list/roster = warbands[night.warband]
	return roster.Copy()

/datum/horde_theme/proc/breacher_units(datum/horde_night/night)
	return warbands ? breachers?[night.warband] : breachers

/datum/horde_theme/proc/all_units()
	if(!warbands)
		return units
	. = list()
	for(var/warband in warbands)
		. += warbands[warband]

/datum/horde_theme/proc/rosters()
	if(!warbands)
		return list(all_units())
	. = list()
	for(var/warband in warbands)
		. += list(warbands[warband])

/datum/horde_theme/proc/ready(list/history)
	return length(history) >= min_history

/datum/horde_theme/proc/suits(datum/horde_mutator/mutator, tier_cap, list/history)
	for(var/list/roster as anything in rosters())
		if(mutator.compatible(roster, tier_cap, history))
			return TRUE
	return FALSE

/datum/horde_theme/proc/vote_groups()
	. = list()
	if(!warbands)
		. += list(unit_rows(null))
		return
	for(var/warband in warbands)
		. += list(unit_rows(warband))

/datum/horde_theme/proc/unit_rows(warband)
	var/list/first_nights = list()
	var/list/order = list()
	var/datum/horde_night/probe = new
	probe.warband = warband
	probe.tier_bias = 0
	var/nights = min(length(SShorde.tier_by_night), SShorde.nights_to_win)
	for(var/number in 1 to nights)
		probe.number = number
		probe.tier_cap = SShorde.tier_cap_for(number)
		probe.roster = roll_units(probe)
		probe.build_weights()
		order |= probe.roster
		for(var/unit in probe.weights)
			if(!first_nights[unit])
				first_nights[unit] = number
	var/list/rows = list()
	for(var/number in 1 to nights + 1)
		for(var/unit in order)
			var/first = first_nights[unit]
			if(number <= nights ? first == number : !first)
				rows += list(list("name" = SShorde.unit_name(unit), "night" = first))
	return list("title" = warband, "note" = null, "units" = rows)

/datum/horde_theme/deadites
	name = "Deadites"
	announcement = "The stench of rot rolls out of the trees. The dead are walking."
	breachers = list(/mob/living/simple_animal/hostile/retaliate/rogue/troll/undead = 1)
	mutator_omens = list(/datum/horde_mutator/swarm = "So many of them. The dead are coming in droves.")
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
	breachers = list(/mob/living/carbon/human/species/skeleton/npc/easy/sapper = 1)
	mutator_omens = list(/datum/horde_mutator/battle_line = "Shields lock and bowstrings creak. Someone is commanding the dead.")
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
	breachers = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/troll/undead = 1,
		/mob/living/carbon/human/species/skeleton/npc/easy/sapper = 1,
	)
	mutator_omens = list(/datum/horde_mutator/swarm = "So many of them. The dead are coming in droves.")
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
	breachers = list(
		"sea raiders" = list(/mob/living/carbon/human/species/human/northern/searaider/ambush/sapper = 1),
		"highwaymen" = list(/mob/living/carbon/human/species/human/northern/highwayman/ambush/sapper = 1),
		"drow" = list(/mob/living/carbon/human/species/elf/dark/drowraider/ambush/sapper = 1),
	)
	warbands = list(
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
	warband_announcements = list(
		"sea raiders" = "Horns sound from the coast road. Sea raiders have come for plunder.",
		"highwaymen" = "Torches bob between the trees. The highwaymen want everything you have.",
		"drow" = "Pale shapes slip out of the deep places. The drow are hunting tonight.",
	)

/datum/horde_theme/greenskins
	name = "Greenskins"
	announcement = "War drums thud in the dark. The greenskins are coming."
	group_min = 3
	group_max = 6
	breachers = list(
		/mob/living/carbon/human/species/goblin/npc/ambush/sapper = 3,
		/mob/living/carbon/human/species/orc/npc/footsoldier/sapper = 1,
	)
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
	mutator_omens = list(/datum/horde_mutator/great_waves = "Howls answer howls in every direction. The packs are hunting together.")
	kinship = 80
	breachers = list(/mob/living/simple_animal/hostile/retaliate/rogue/mole = 1)
	units = list(
		/mob/living/simple_animal/hostile/retaliate/rogue/bigrat = 12,
		/mob/living/simple_animal/hostile/retaliate/rogue/wolf = 12,
		/mob/living/simple_animal/hostile/retaliate/rogue/wolf/dire = 2,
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
	breachers = list(
		"elementals" = list(/mob/living/simple_animal/hostile/retaliate/rogue/minotaur = 1),
		"fae" = list(/mob/living/simple_animal/hostile/retaliate/rogue/minotaur = 1),
		"infernals" = list(/mob/living/simple_animal/hostile/retaliate/rogue/minotaur = 1),
	)
	warbands = list(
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
	warband_announcements = list(
		"elementals" = "The ground groans and the stones begin to walk.",
		"fae" = "Laughter drifts through the trees, bright and cruel. The fae have come to play.",
		"infernals" = "The air reeks of brimstone. Something has torn the veil open.",
	)

/datum/horde_theme/reckoning
	name = "The Reckoning"
	announcement = "Everything you have faced before is coming back at once."
	weight = 6
	min_history = 2
	group_max = 5

/datum/horde_theme/reckoning/all_units()
	. = list()
	for(var/datum/horde_night/past as anything in SShorde.history)
		for(var/unit in past.roster)
			.[unit] = max(.[unit], past.roster[unit])
	if(length(.))
		return
	for(var/datum/horde_theme/theme as anything in SShorde.themes)
		if(theme != src)
			. |= theme.all_units()

/datum/horde_theme/reckoning/roll_units(datum/horde_night/night)
	return all_units()

/datum/horde_theme/reckoning/breacher_units(datum/horde_night/night)
	. = list()
	for(var/datum/horde_night/past as anything in SShorde.history)
		var/list/sent = past.theme == src ? null : past.theme.breacher_units(past)
		for(var/unit in sent)
			.[unit] = max(.[unit], sent[unit])
	if(!length(.))
		.[/mob/living/simple_animal/hostile/retaliate/rogue/troll] = 1

/datum/horde_theme/reckoning/vote_groups()
	return list(list("title" = null, "note" = "Uses every unit from earlier horde nights. Available from horde night [min_history + 1].", "units" = list()))

/datum/horde_mutator
	var/name = "mutator"
	var/announcement
	var/weight = 10
	var/min_history = 0
	var/budget_mult = 1
	var/cap_mult = 1
	var/cost_mult = 1
	var/tier_cap_mult = 1
	var/tier_bias = 0
	var/tier_floor = 0
	var/group_mult = 1
	var/kinship
	var/spawn_gap = 0
	var/gap_mult = 1
	var/relax_mult = 1
	var/ranks = FALSE
	var/one_front = FALSE
	var/encircles = FALSE

/datum/horde_mutator/proc/compatible(list/units, tier_cap, list/history)
	return length(history) >= min_history

/datum/horde_mutator/proc/omen(datum/horde_night/night)
	return night.theme.mutator_omens?[type] || announcement

/proc/horde_change(mult, more, less, base)
	if(mult >= 2)
		return "[mult] times as [base]"
	if(mult > 1)
		return "[round((mult - 1) * 100, 1)]% [more]"
	return "[round((1 - mult) * 100, 1)]% [less]"

/datum/horde_mutator/proc/effects()
	. = list()
	if(tier_cap_mult != 1)
		. += "Unit strength limit: [horde_change(tier_cap_mult, "higher", "lower", "high")]"
	if(tier_bias > 0)
		. += "Stronger units spawn more often."
	else if(tier_bias < 0)
		. += "Weaker units spawn more often."
	if(tier_floor)
		. += "Units below [round(tier_floor * 100, 1)]% of the strength limit do not spawn."
	if(budget_mult != 1)
		. += "The threat budget is [horde_change(budget_mult, "larger", "smaller", "large")]. This influences how many units spawn in total throughout the night."
	if(cost_mult != 1)
		. += "Each unit costs [horde_change(cost_mult, "more", "less", "much")] of the threat budget. Lower costs allow larger groups to spawn at once."
	if(cap_mult != 1)
		. += "Limit on living enemies: [horde_change(cap_mult, "higher", "lower", "high")]"
	if(group_mult != 1)
		. += "Groups are [horde_change(group_mult, "larger", "smaller", "large")]."
	if(!isnull(kinship))
		if(kinship >= 100)
			. += "Every unit in a group is the same kind."
		else if(kinship <= 0)
			. += "Every unit in a group is picked separately."
		else
			. += "Every unit in a group has a [kinship]% chance to be the same kind as the first."
	if(spawn_gap)
		. += "Groups spawn at least [spawn_gap / 10] seconds apart."
	if(gap_mult != 1)
		. += "The wait between groups is [horde_change(gap_mult, "longer", "shorter", "long")]."
	if(relax_mult != 1)
		. += "The rest after each wave is [horde_change(relax_mult, "longer", "shorter", "long")]."
	if(ranks)
		. += "Spawns waves consisting of staggered ranks of melee and ranged units."
	if(one_front)
		. += "At nightfall, one cardinal direction is chosen and all groups spawn on that edge of the map."
	if(encircles)
		. += "Instead of spawning horde mobs at the edge of the map, the game uses a Left 4 Dead style spawn system in which groups spawn within a certain distance of players while out of sight."
	if(min_history)
		. += "Available from horde night [min_history + 1]."

/datum/horde_mutator/swarm
	name = "Swarm"
	announcement = "The weakest of them are coming tonight, in far greater numbers."
	cap_mult = 1.75
	cost_mult = 0.6
	tier_cap_mult = 0.6
	tier_bias = -1
	group_mult = 1.5

/datum/horde_mutator/great_waves
	name = "Great Waves"
	announcement = "They are gathering in great masses before they come."
	group_mult = 3
	kinship = 100
	spawn_gap = 60 SECONDS

/datum/horde_mutator/battle_line
	name = "Battle Line"
	announcement = "They are forming ranks, with the strong in front and the shooters behind."
	group_mult = 2
	kinship = 0
	ranks = TRUE

/datum/horde_mutator/battle_line/effects()
	. = ..()
	. += "Requires a theme with melee and ranged units."

/datum/horde_mutator/battle_line/compatible(list/units, tier_cap, list/history)
	if(!..())
		return FALSE
	var/front = FALSE
	var/rear = FALSE
	for(var/unit in units)
		if(SShorde.unit_cost(unit) > tier_cap * tier_cap_mult)
			continue
		if(SShorde.ranged_units[unit])
			rear = TRUE
		else
			front = TRUE
	return front && rear

/datum/horde_mutator/heavy_assault
	name = "Heavy Assault"
	announcement = "Fewer of them tonight, but the ground shakes under their tread."
	min_history = 2
	budget_mult = 1.15
	cap_mult = 0.6
	tier_cap_mult = 1.8
	tier_bias = 2
	tier_floor = 0.4
	group_mult = 0.4

/datum/horde_mutator/eerie_evening
	name = "Eerie Evening"
	announcement = "The wood is quiet. Too quiet."
	budget_mult = 0.35
	cap_mult = 0.5
	group_mult = 0.4
	spawn_gap = 90 SECONDS
	relax_mult = 2

/datum/horde_mutator/relentless
	name = "Relentless"
	announcement = "They will not let you rest tonight."
	gap_mult = 0.5
	relax_mult = 0.4

/datum/horde_mutator/one_front
	name = "One Front"
	announcement = "They are all coming from the same side of the wood."
	one_front = TRUE

/datum/horde_mutator/one_front/omen(datum/horde_night/night)
	var/side = night.front_side()
	return side ? "They are all coming from the [dir2text(side)]." : announcement

/datum/horde_mutator/encircled
	name = "Encircled"
	announcement = "They are already in the wood, on every side of you."
	encircles = TRUE
