#define HORDE_TRAIT "horde"
#define HORDE_FACTION "horde"

#define HORDE_L4D_SPAWNING FALSE

SUBSYSTEM_DEF(horde)
	name = "Horde"
	wait = 2 SECONDS
	runlevels = RUNLEVEL_GAME
	var/enabled = FALSE
	var/l4d_spawning = HORDE_L4D_SPAWNING
	var/edge_band = 6
	var/list/turf/edge_turfs = list()
	var/list/turf/objectives = list()
	var/list/datum/horde_march/marches = list()
	var/march_leg = 24
	var/stuck_grace = 15 SECONDS
	var/breach_delay = 45 SECONDS
	var/breach_notice = 6 SECONDS
	var/cover_range = 7
	var/list/shut_out_since = list()
	var/list/mob/living/breach_leads = list()
	var/list/turf/breach_sites = list()
	var/spawn_distance = 10
	var/spawn_reach = 50
	var/ambush_reach = 18
	var/fallen_reach = 4
	var/sight_reach = 18
	var/alert_range = 10
	var/alert_quiet = 5 MINUTES
	var/list/last_alerts = list()
	var/yard = 4
	var/spawn_clearance = 14
	var/rank_depth = 6
	var/shore_reach = 12
	var/search_spread = 4
	var/sight_range = 8
	var/list/datum/horde_building/buildings = list()
	var/list/turf/patrol_turfs
	var/list/mob/living/guards = list()
	var/building_limit = 4000
	var/list/mob/living/occupants_by_objective = list()
	var/forest_z
	var/forest_min_x
	var/forest_min_y
	var/forest_max_x
	var/forest_max_y
	var/last_tod
	var/datum/horde_night/night
	var/datum/horde_night/upcoming
	var/list/datum/horde_night/history = list()
	var/ai_paused = FALSE
	var/spawning_paused_at = 0
	var/nights = 0
	var/budget_base = 50
	var/budget_per_player = 45
	var/budget_growth = 0.35
	var/cap_base = 4
	var/cap_per_player = 3
	var/cap_growth = 1
	var/cap_max = 45
	var/haven_margin = 10
	var/ambush_base = 10
	var/ambush_growth = 2
	var/ambush_max = 20
	var/ambush_wave = 3
	var/ambush_alive_max = 40
	var/list/tier_by_night = list(10, 15, 20, 25, 30, 40, 50, 80)
	var/mammon_per_tier = 0.5
	var/assist_share = 0.5
	var/training_waves = 3
	var/growth_rate = 0.06
	var/list/datum/horde_purse/purses = list()
	var/tier_bias_growth = 0.25
	var/tier_bias_max = 1.5
	var/mutator_chance = 35
	var/gap_min = 8 SECONDS
	var/gap_max = 20 SECONDS
	var/relax_min = 30 SECONDS
	var/relax_max = 45 SECONDS
	var/peak_max = 90 SECONDS
	var/intensity_high = 70
	var/intensity_low = 35
	var/intensity_per_damage = 1.5
	var/intensity_per_foe = 2
	var/intensity_decay = 5
	var/foe_range = 3
	var/remnant_fraction = 0.25
	var/list/intensity = list()
	var/list/last_damage = list()
	var/list/cost_overrides = list(
		/mob/living/carbon/human/species/npc/deadite = THREAT_LOW,
		/mob/living/carbon/human/species/goblin/npc/archer = THREAT_TRASH,
		/mob/living/simple_animal/hostile/rogue/haunt = THREAT_LOW,
	)
	var/list/ranged_units = list(
		/mob/living/carbon/human/species/goblin/npc/archer = TRUE,
		/mob/living/carbon/human/species/orc/npc/archer = TRUE,
		/mob/living/carbon/human/species/skeleton/npc/archer = TRUE,
		/mob/living/carbon/human/species/skeleton/npc/bogguard/archer = TRUE,
		/mob/living/carbon/human/species/human/northern/searaider/archer/ambush = TRUE,
		/mob/living/carbon/human/species/human/northern/highwayman/archer = TRUE,
		/mob/living/carbon/human/species/human/northern/highwayman/crossbowman = TRUE,
		/mob/living/carbon/human/species/human/northern/highwayman/sharpshooter = TRUE,
		/mob/living/carbon/human/species/elf/dark/drowraider/archer/ambush = TRUE,
		/mob/living/simple_animal/hostile/retaliate/rogue/infernal/imp = TRUE,
		/mob/living/simple_animal/hostile/retaliate/rogue/infernal/watcher = TRUE,
		/mob/living/simple_animal/hostile/retaliate/rogue/fae/sylph = TRUE,
		/mob/living/simple_animal/hostile/rogue/mirespider_lurker = TRUE,
		/mob/living/simple_animal/hostile/rogue/mirespider_lurker/mushroom = TRUE,
	)
	var/list/datum/horde_theme/themes = list()
	var/list/datum/horde_mutator/mutators = list()
	var/list/datum/horde_theme/barred_themes = list()
	var/list/datum/horde_mutator/barred_mutators = list()
	var/quiet_nights = 0
	var/datum/horde_lobby/lobby
	var/lobby_wait = 180 SECONDS
	var/defended = FALSE
	var/overrun = FALSE
	var/survived = FALSE
	var/nights_to_win = 8

/datum/horde_march
	var/mob/living/marcher
	var/turf/objective
	var/turf/waypoint
	var/turf/last_turf
	var/turf/exit
	var/still_since = 0
	var/mob/living/quarry
	var/ambusher = FALSE
	var/mob/living/prey

/datum/horde_building
	var/list/turf/rooms = list()
	var/list/storeys = list()
	var/list/floors = list()
	var/lowest_z
	var/ground_z
	var/list/balcony_turfs
	var/min_x
	var/min_y
	var/width
	var/height
	var/list/reach

/datum/horde_building/New(turf/objective, margin, limit)
	var/list/footprint = flood_building(objective, limit)
	if(!footprint)
		stack_trace("[AREACOORD(objective)] is not inside a roofed building of at most [limit] tiles, so the horde uses its area instead")
		footprint = list()
		for(var/turf/room in objective.loc)
			footprint += room
	var/low_x = objective.x
	var/low_y = objective.y
	var/high_x = objective.x
	var/high_y = objective.y
	lowest_z = objective.z
	ground_z = objective.z
	for(var/turf/room as anything in footprint)
		storeys |= room.z
		lowest_z = min(lowest_z, room.z)
		if(istype(room, /turf/open/floor))
			rooms += room
		low_x = min(low_x, room.x)
		low_y = min(low_y, room.y)
		high_x = max(high_x, room.x)
		high_y = max(high_y, room.y)
	min_x = low_x - margin - 1
	min_y = low_y - margin - 1
	width = high_x - low_x + 2 * margin + 3
	height = high_y - low_y + 2 * margin + 3
	reach = new /list(width * height)
	var/list/wave = list()
	for(var/turf/room as anything in footprint)
		var/index = (room.x - min_x) + (room.y - min_y) * width + 1
		if(isnull(reach[index]))
			reach[index] = 0
			wave += index
	var/cursor = 1
	while(cursor <= length(wave))
		var/index = wave[cursor++]
		var/distance = reach[index]
		if(distance >= margin)
			continue
		var/cell_x = (index - 1) % width
		var/cell_y = round((index - 1) / width)
		for(var/near_x in max(0, cell_x - 1) to min(width - 1, cell_x + 1))
			for(var/near_y in max(0, cell_y - 1) to min(height - 1, cell_y + 1))
				var/near = near_x + near_y * width + 1
				if(isnull(reach[near]))
					reach[near] = distance + 1
					wave += near
	refresh_floors()

/datum/horde_building/proc/flood_building(turf/objective, limit)
	if(!roofed(objective))
		return null
	var/list/footprint = list(objective)
	var/list/seen = list()
	seen[objective] = TRUE
	var/cursor = 1
	while(cursor <= length(footprint))
		if(length(footprint) > limit)
			return null
		var/turf/room = footprint[cursor++]
		if(room.density)
			continue
		for(var/direction in GLOB.cardinals_multiz)
			var/turf/next = get_step_multiz(room, direction)
			if(!next || seen[next])
				continue
			if((direction == UP && !isopenspace(next)) || (direction == DOWN && !isopenspace(room)))
				continue
			seen[next] = TRUE
			if(next.density || roofed(next))
				footprint += next
	return footprint

/datum/horde_building/proc/roofed(turf/spot)
	var/turf/above = GET_TURF_ABOVE(spot)
	while(isopenspace(above))
		above = GET_TURF_ABOVE(above)
	return !!above

/datum/horde_building/proc/refresh_floors()
	floors = storeys.Copy()
	for(var/turf/stair_turf as anything in SSnav.stair_turfs)
		if(reach_of(stair_turf) == 0)
			floors |= stair_turf.z

/datum/horde_building/proc/reach_of(atom/spot)
	var/cell_x = spot.x - min_x
	var/cell_y = spot.y - min_y
	if(cell_x < 0 || cell_y < 0 || cell_x >= width || cell_y >= height)
		return INFINITY
	var/distance = reach[cell_x + cell_y * width + 1]
	return isnull(distance) ? INFINITY : distance

/datum/horde_building/proc/cell_turf(index, z)
	return locate(min_x + (index - 1) % width, min_y + round((index - 1) / width), z)

/datum/horde_building/proc/balcony()
	if(balcony_turfs)
		return balcony_turfs
	balcony_turfs = list()
	for(var/index in 1 to length(reach))
		if(reach[index] != 0)
			continue
		for(var/z in storeys)
			if(z <= ground_z)
				continue
			var/turf/open/floor/deck = cell_turf(index, z)
			if(istype(deck) && !roofed(deck))
				balcony_turfs[deck] = TRUE
	return balcony_turfs

/datum/horde_building/proc/ring(distance)
	. = list()
	for(var/index in 1 to length(reach))
		if(reach[index] != distance)
			continue
		var/turf/open/floor/spot = cell_turf(index, ground_z)
		if(istype(spot) && !spot.is_flooded())
			. += spot

/datum/horde_building/proc/door_stations()
	. = list()
	for(var/turf/room as anything in rooms)
		if(room.z != ground_z)
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/doorway = get_step(room, direction)
			if(!doorway || !(locate(/obj/structure/mineral_door) in doorway) || reach_of(get_step(doorway, direction)) < 1)
				continue
			var/found = FALSE
			for(var/turf/open/floor/beside in list(get_step(room, turn(direction, 90)), get_step(room, turn(direction, -90))))
				if(reach_of(beside) == 0 && !beside.is_blocked_turf(TRUE))
					. |= beside
					found = TRUE
			if(!found)
				var/turf/open/floor/behind = get_step(room, REVERSE_DIR(direction))
				if(istype(behind) && !behind.is_blocked_turf(TRUE))
					. |= behind

/datum/horde_march/New(mob/living/new_marcher, turf/new_objective)
	marcher = new_marcher
	objective = new_objective
	still_since = world.time
	SShorde.RegisterSignal(marcher, COMSIG_LIVING_DEATH, TYPE_PROC_REF(/datum/controller/subsystem/horde, claim_bounty))

/datum/horde_march/proc/fights()
	return !QDELETED(marcher) && marcher.stat == CONSCIOUS && !marcher.resting

/datum/horde_march/proc/raids(datum/horde_building/building, margin = 0)
	return !exit && fights() && (marcher.z in building.floors) && building.reach_of(marcher) <= margin

/datum/horde_night
	var/number
	var/players
	var/budget
	var/spent = 0
	var/cap
	var/tier_cap
	var/tier_bias
	var/tier_floor = 0
	var/cost_mult = 1
	var/group_min
	var/group_max
	var/kinship
	var/spawn_gap = 0
	var/gap_mult = 1
	var/relax_mult = 1
	var/ranks = FALSE
	var/one_front = FALSE
	var/encircles = FALSE
	var/front
	var/list/turf/front_turfs
	var/flavor
	var/datum/horde_theme/theme
	var/datum/horde_mutator/mutator
	var/list/roster
	var/list/weights
	var/warband
	var/list/overrides = list()
	var/list/pending
	var/pending_cost = 0
	var/stage = HORDE_BUILD
	var/stage_ends = 0
	var/wave = 1
	var/total_spent = 0
	var/next_group_at = 0
	var/list/stragglers

/datum/horde_night/proc/cost_of(unit_type)
	return max(1, round(SShorde.unit_cost(unit_type) * cost_mult))

/datum/horde_night/proc/build_weights()
	weights = list()
	var/top_cost = 0
	var/cheapest
	for(var/unit in roster)
		var/cost = SShorde.unit_cost(unit)
		if(!cheapest || cost < SShorde.unit_cost(cheapest))
			cheapest = unit
		if(cost <= tier_cap)
			top_cost = max(top_cost, cost)
	for(var/unit in roster)
		var/cost = SShorde.unit_cost(unit)
		if(cost > tier_cap || cost < top_cost * tier_floor)
			continue
		weights[unit] = max(1, round(roster[unit] * ((cost / tier_cap) ** tier_bias) * 100))
	if(!length(weights))
		weights[cheapest] = 1

/datum/horde_night/proc/advance_stage(foes)
	var/pressure = SShorde.mean_intensity()
	switch(stage)
		if(HORDE_BUILD)
			if(spent >= budget || pressure >= SShorde.intensity_high)
				enter_stage(HORDE_PEAK)
		if(HORDE_PEAK)
			if(world.time >= stage_ends || (foes <= cap * SShorde.remnant_fraction && pressure <= SShorde.intensity_low))
				enter_stage(HORDE_RELAX)
		if(HORDE_RELAX)
			if(world.time >= stage_ends)
				enter_stage(HORDE_BUILD)

/datum/horde_night/proc/enter_stage(new_stage)
	stage = new_stage
	switch(new_stage)
		if(HORDE_BUILD)
			wave++
			spent = 0
			stage_ends = 0
			forget_pending()
		if(HORDE_PEAK)
			stage_ends = world.time + SShorde.peak_max
		if(HORDE_RELAX)
			stage_ends = world.time + rand(SShorde.relax_min, SShorde.relax_max) * relax_mult

/datum/horde_night/proc/forget_pending()
	pending = null
	pending_cost = 0

/datum/horde_night/proc/apply_overrides()
	for(var/knob in overrides)
		vars[knob] = overrides[knob]

/datum/horde_night/proc/omens()
	. = list(span_danger(flavor || theme.announcement))
	if(mutator)
		. += span_danger(mutator.omen(src))

/datum/horde_night/proc/suits(datum/horde_mutator/option)
	return option.compatible(roster, SShorde.tier_cap_for(number), SShorde.history)

/datum/horde_night/proc/front_side()
	if(!front)
		var/list/sides = SShorde.edge_sides()
		var/list/sizes = list()
		for(var/side in sides)
			sizes[side] = length(sides[side])
		var/chosen = length(sizes) ? pickweight(sizes) : null
		if(chosen)
			front = text2num(chosen)
			front_turfs = sides[chosen]
	return front

/datum/horde_night/proc/muster_turfs()
	if(one_front && front_side())
		return front_turfs
	return SShorde.edge_turfs

/datum/horde_night/proc/build_group(headroom, remaining = budget - spent)
	var/lead = pickweight(weights)
	if(cost_of(lead) > remaining)
		lead = null
		for(var/unit in weights)
			if(cost_of(unit) <= remaining && (!lead || cost_of(unit) < cost_of(lead)))
				lead = unit
		if(!lead)
			return null
	var/size = rand(group_min, group_max)
	if(SShorde.unit_cost(lead) >= THREAT_DEADLY)
		size = max(1, round(size / 2))
	var/list/members = list()
	var/total = 0
	for(var/i in 1 to min(size, headroom))
		var/recruit = (i == 1 || prob(kinship)) ? lead : pickweight(weights)
		var/cost = cost_of(recruit)
		if(total + cost > remaining)
			break
		members += recruit
		total += cost
	pending_cost = total
	return members

/datum/controller/subsystem/horde/Initialize(timeofday)
	if(!enabled)
		can_fire = FALSE
		return ..()
	SSmigrants.can_fire = FALSE
	for(var/theme_type in subtypesof(/datum/horde_theme))
		themes += new theme_type
	for(var/mutator_type in subtypesof(/datum/horde_mutator))
		mutators += new mutator_type
	validate_costs()
	for(var/turf/objective as anything in objectives)
		building_of(objective)
	for(var/client/admin as anything in GLOB.admins)
		admin.add_horde_verbs()
	RegisterSignal(SSdcs, COMSIG_GLOB_MOB_DEATH, PROC_REF(train_fighters))
	lobby = new
	return ..()

/datum/controller/subsystem/horde/proc/validate_costs()
	var/list/checked = list()
	for(var/datum/horde_theme/theme as anything in themes)
		checked |= theme.all_units()
	for(var/unit in checked)
		if(unit_cost(unit) <= 0)
			stack_trace("Horde unit [unit] has no threat cost")

/datum/controller/subsystem/horde/proc/unit_cost(unit_type)
	return cost_overrides[unit_type] || get_threat_point(unit_type)

/datum/controller/subsystem/horde/proc/unit_name(unit_type)
	var/static/list/names = list()
	. = names[unit_type]
	if(.)
		return
	var/mob/living/carbon/human/sample = unit_type
	if(ispath(unit_type, /mob/living/carbon/human))
		var/datum/npc_archetype/archetype = GLOB.npc_parts[initial(sample.npc_archetype)]
		if(archetype && archetype.name != "NPC")
			. = archetype.name
	. ||= initial(sample.name)
	var/list/words = splittext(., " ")
	if(!. || . == "Unknown")
		words = splittext("[unit_type]", "/")
		words = splittext(words[length(words)], "_")
	for(var/i in 1 to length(words))
		words[i] = capitalize(words[i])
	. = jointext(words, " ")
	names[unit_type] = .

/datum/controller/subsystem/horde/stat_entry(msg)
	if(enabled)
		if(night)
			msg += "Night [night.number] [night.theme.name][night.mutator ? " / [night.mutator.name]" : ""] | [night.spent]/[night.budget] TP | [length(marches)]/[night.cap] | Wave [night.wave] [night.stage], intensity [round(mean_intensity())]"
		else
			msg += "[GLOB.tod] | Nights [nights][quiet_nights ? " | Quiet nights [quiet_nights]" : ""] | Marching [length(marches)]"
		if(ai_paused)
			msg += " | AI PAUSED"
		if(spawning_paused_at)
			msg += " | SPAWNING PAUSED"
	return ..()

/datum/controller/subsystem/horde/fire(resumed)
	if(!SSticker.round_start_time)
		return
	check_tod()
	check_overrun()
	if(night && spawning_paused_at)
		gauge_intensity()
	else if(night)
		feed_night()
		feed_ambushes()
	direct_marches()
	direct_herds()
	rouse_fallen()

/datum/controller/subsystem/horde/proc/check_tod()
	var/tod = GLOB.tod
	if(tod == last_tod)
		return
	var/previous = last_tod
	last_tod = tod
	if(tod == "dawn")
		roll_herds()
	else if(tod != "day")
		dismiss_herds()
	if(tod == "night")
		if(quiet_nights > 0)
			quiet_nights--
			log_game("Horde quiet night passed, [quiet_nights] left")
			return
		begin_night()
		return
	var/horde_night_ended = !!night
	if(night)
		end_night()
	if(previous == "night")
		reward_survivors()
	if(horde_night_ended && nights >= nights_to_win && !overrun)
		survived = TRUE
		log_game("Horde night [nights] survived, the round is won")
		to_chat(world, span_boldnotice("The lodge has stood for [nights] nights. The vigil is over."))
		SSticker.force_ending = TRUE
	if(tod == "dusk" && previous && !quiet_nights)
		tell_living(span_userdanger("Dusk settles over the wood. Return to the lodge before nightfall or be claimed by the dark."))

/datum/controller/subsystem/horde/proc/count_living_players()
	. = 0
	for(var/mob/living/carbon/human/player in GLOB.player_list)
		if(player.stat != DEAD && player.mind)
			.++

/datum/controller/subsystem/horde/proc/defender_alive()
	for(var/mob/living/carbon/human/defender in GLOB.human_list)
		if(defender.stat != DEAD && defender.mind?.key && !HAS_TRAIT(defender, TRAIT_DEADITE))
			return TRUE
	return FALSE

/datum/controller/subsystem/horde/proc/check_overrun()
	if(overrun || survived || (defended && !night))
		return
	if(defender_alive())
		defended = TRUE
		return
	if(!defended || !night)
		return
	overrun = TRUE
	log_game("Horde night [night.number]: the last defender died and the round is lost")
	to_chat(world, span_userdanger("The last defender has fallen. The lodge is lost."))
	SSticker.force_ending = TRUE

/datum/controller/subsystem/horde/proc/begin_night()
	if(night)
		return
	if(!length(objectives))
		CRASH("Horde night began but the map has no /obj/effect/landmark/horde_objective")
	nights++
	var/datum/horde_night/tonight = forecast(nights)
	upcoming = null
	var/datum/horde_mutator/mutator = tonight.mutator
	night = tonight
	for(var/turf/objective as anything in objectives)
		var/datum/horde_building/building = building_of(objective)
		building.refresh_floors()
	for(var/datum/horde_march/march as anything in marches)
		if(march.exit && !QDELETED(march.marcher) && march.marcher.stat != DEAD)
			rally(march)
	if(!forest_z)
		find_forest(objectives[1].z)
	var/list/lines = list(span_userdanger("Night [nights] falls. The horde wakes.")) + tonight.omens()
	tell_living(lines.Join("\n"))
	mark_stragglers()
	to_chat(world, span_notice("No soul may join the vigil until dawn."))
	log_game("Horde night [nights]: [tonight.theme.name][mutator ? " / [mutator.name]" : ""], [tonight.players] players, budget [tonight.budget], cap [tonight.cap], tier cap [tonight.tier_cap]")

/datum/controller/subsystem/horde/proc/plan_night(number, players)
	var/datum/horde_night/tonight = new
	tonight.number = number
	tonight.players = players
	reroll_night(tonight)
	return tonight

/datum/controller/subsystem/horde/proc/reroll_night(datum/horde_night/tonight)
	tonight.theme = roll_theme(tier_cap_for(tonight.number))
	tonight.warband = null
	tonight.tier_cap = tier_cap_for(tonight.number)
	tonight.roster = tonight.theme.roll_units(tonight)
	tonight.mutator = roll_mutator(tonight)
	compose_night(tonight)

/datum/controller/subsystem/horde/proc/tier_cap_for(number)
	return tier_by_night[min(number, length(tier_by_night))]

/datum/controller/subsystem/horde/proc/forecast(number = nights + 1)
	RETURN_TYPE(/datum/horde_night)
	var/players = max(1, count_living_players())
	if(upcoming?.number != number)
		upcoming = plan_night(number, players)
	else if(upcoming.players != players)
		upcoming.players = players
		scale_night(upcoming)
	return upcoming

/datum/controller/subsystem/horde/proc/scale_night(datum/horde_night/tonight)
	var/datum/horde_mutator/mutator = tonight.mutator
	var/number = tonight.number
	var/growth = 1 + budget_growth * (number - 1)
	tonight.budget = round((budget_base + budget_per_player * tonight.players) * growth * (mutator ? mutator.budget_mult : 1))
	tonight.cap = max(2, round(min(cap_max, cap_base + cap_per_player * tonight.players + cap_growth * (number - 1)) * (mutator ? mutator.cap_mult : 1)))
	tonight.apply_overrides()

/datum/controller/subsystem/horde/proc/compose_night(datum/horde_night/tonight)
	var/datum/horde_mutator/mutator = tonight.mutator
	tonight.forget_pending()
	tonight.flavor = null
	tonight.tier_cap = tier_cap_for(tonight.number)
	tonight.tier_bias = min(tier_bias_max, tier_bias_growth * (tonight.number - 1)) + (mutator ? mutator.tier_bias : 0)
	tonight.tier_floor = mutator ? mutator.tier_floor : 0
	tonight.cost_mult = mutator ? mutator.cost_mult : 1
	var/group_mult = mutator ? mutator.group_mult : 1
	tonight.group_min = max(1, round(tonight.theme.group_min * group_mult, 1))
	tonight.group_max = max(1, round(tonight.theme.group_max * group_mult, 1))
	tonight.kinship = isnull(mutator?.kinship) ? tonight.theme.kinship : mutator.kinship
	tonight.spawn_gap = mutator ? mutator.spawn_gap : 0
	tonight.gap_mult = mutator ? mutator.gap_mult : 1
	tonight.relax_mult = mutator ? mutator.relax_mult : 1
	tonight.ranks = mutator ? mutator.ranks : FALSE
	tonight.one_front = mutator ? mutator.one_front : FALSE
	tonight.encircles = mutator ? mutator.encircles : FALSE
	tonight.roster = tonight.theme.roll_units(tonight)
	if(mutator)
		tonight.tier_cap = max(tonight.tier_cap * mutator.tier_cap_mult, min(tonight.tier_cap, lowest_cost(tonight.roster)))
	scale_night(tonight)
	tonight.build_weights()

/datum/controller/subsystem/horde/proc/lowest_cost(list/units)
	. = INFINITY
	for(var/unit in units)
		. = min(., unit_cost(unit))

/datum/controller/subsystem/horde/proc/roll_theme(tier_cap)
	var/list/choices = list()
	var/list/fitting = list()
	var/list/allowed = list()
	var/datum/horde_night/previous = length(history) ? history[length(history)] : null
	for(var/datum/horde_theme/theme as anything in themes)
		if(barred_themes[theme])
			continue
		allowed[theme] = theme.weight
		if(!theme.ready(history) || !fits_tier(theme.all_units(), tier_cap))
			continue
		fitting[theme] = theme.weight
		if(previous?.theme != theme)
			choices[theme] = theme.weight
	if(length(choices))
		return pickweight(choices)
	return pickweight(length(fitting) ? fitting : allowed)

/datum/controller/subsystem/horde/proc/fits_tier(list/units, tier_cap)
	for(var/unit in units)
		if(unit_cost(unit) <= tier_cap)
			return TRUE
	return FALSE

/datum/controller/subsystem/horde/proc/pick_warband(list/warbands, tier_cap)
	var/list/choices = list()
	for(var/name in warbands)
		if(fits_tier(warbands[name], tier_cap))
			choices += name
	return pick(length(choices) ? choices : warbands)

/datum/controller/subsystem/horde/proc/roll_mutator(datum/horde_night/tonight)
	if(tonight.number == 1 || !prob(mutator_chance))
		return null
	var/list/choices = list()
	for(var/datum/horde_mutator/mutator as anything in mutators)
		if(!barred_mutators[mutator] && tonight.suits(mutator))
			choices[mutator] = mutator.weight
	if(!length(choices))
		return null
	return pickweight(choices)

/datum/controller/subsystem/horde/proc/end_night()
	night.stragglers = null
	history += night
	log_game("Horde night [night.number] ended after [night.wave] waves having spent [night.total_spent] TP")
	night = null
	intensity.Cut()
	last_damage.Cut()
	last_alerts.Cut()
	shut_out_since.Cut()
	breach_leads.Cut()
	breach_sites.Cut()
	GLOB.job_respawn_delays.Cut()
	for(var/datum/horde_march/march as anything in marches)
		begin_retreat(march)
	tell_living(span_userdanger("Dawn breaks. The horde returns to its slumber."))
	for(var/mob/ghost in GLOB.player_list)
		if(isobserver(ghost) || (isliving(ghost) && ghost.stat == DEAD))
			to_chat(ghost, span_boldnotice("Dawn has come. The fallen may return to the lobby and rejoin as new souls."))

/datum/controller/subsystem/horde/proc/reward_survivors()
	for(var/mob/living/carbon/human/survivor in GLOB.human_list)
		if(survivor.stat != DEAD && !survivor.has_ai_brain())
			survivor.handle_sleep_triumphs()
			survivor.grow_tired()

/datum/controller/subsystem/horde/proc/joins_closed()
	return enabled && night

/datum/controller/subsystem/horde/proc/tell_living(message)
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat != DEAD)
			to_chat(player, message)

/datum/controller/subsystem/horde/proc/feed_night()
	var/datum/horde_night/tonight = night
	var/foes = count_foes()
	gauge_intensity()
	tonight.advance_stage(foes)
	if(tonight.stage != HORDE_BUILD || tonight.spent >= tonight.budget || world.time < tonight.next_group_at)
		return
	var/headroom = tonight.cap - foes
	if(headroom <= 0)
		return
	if(!tonight.pending)
		tonight.pending = tonight.build_group(max(1, round(tonight.cap * (1 - remnant_fraction))))
		if(!length(tonight.pending))
			tonight.pending = null
			tonight.spent = tonight.budget
			return
	if(length(tonight.pending) > headroom || !spawn_group(tonight.pending, pick_target(), tonight.ranks))
		return
	tonight.spent += tonight.pending_cost
	tonight.total_spent += tonight.pending_cost
	tonight.pending = null
	tonight.pending_cost = 0
	tonight.next_group_at = world.time + max(tonight.spawn_gap, rand(gap_min, gap_max) * tonight.gap_mult)

/datum/controller/subsystem/horde/proc/gauge_intensity()
	var/list/gauged = list()
	var/list/wounds = list()
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat == DEAD)
			continue
		var/damage = player.getBruteLoss() + player.getFireLoss()
		var/hurt = max(0, damage - (isnull(last_damage[player]) ? damage : last_damage[player]))
		wounds[player] = damage
		if(player.stat != CONSCIOUS && !player.IsSleeping())
			gauged[player] = 100
			continue
		var/foes = 0
		var/mob/living/prowler
		for(var/datum/horde_march/march as anything in marches)
			var/mob/living/marcher = march.marcher
			if(!march.fights() || marcher.z != player.z)
				continue
			var/distance = get_dist(marcher, player)
			if(distance <= foe_range)
				foes++
			if(distance <= alert_range)
				prowler = marcher
		if(prowler)
			warn_player(player, ishuman(prowler))
		var/level = intensity[player] + hurt * intensity_per_damage + foes * intensity_per_foe
		if(!hurt && !foes)
			level -= intensity_decay
		gauged[player] = clamp(level, 0, 100)
	intensity = gauged
	last_damage = wounds

/datum/controller/subsystem/horde/proc/mean_intensity()
	if(!length(intensity))
		return 0
	. = 0
	for(var/player in intensity)
		. += intensity[player]
	. /= length(intensity)

/datum/controller/subsystem/horde/proc/near_haven(atom/place)
	var/turf/here = get_turf(place)
	if(!here)
		return TRUE
	for(var/turf/objective as anything in objectives)
		var/datum/horde_building/building = building_of(objective)
		if(here.z >= building.lowest_z && building.reach_of(here) <= haven_margin)
			return TRUE
	return FALSE

/datum/controller/subsystem/horde/proc/count_foes()
	. = 0
	for(var/datum/horde_march/march as anything in marches)
		if(!march.ambusher && march.fights())
			.++

/datum/controller/subsystem/horde/proc/count_ambushers()
	. = 0
	for(var/datum/horde_march/march as anything in marches)
		if(march.ambusher)
			.++

/datum/controller/subsystem/horde/proc/mark_stragglers()
	night.stragglers = list()
	var/pack = min(ambush_max, ambush_base + ambush_growth * (night.number - 1))
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat == DEAD || near_haven(player))
			continue
		night.stragglers[player] = pack
		to_chat(player, span_userdanger("You are too far from the lodge. Eyes open in the dark all around you."))
		log_game("Horde ambush: [key_name(player)] caught out at [AREACOORD(player)], [pack] hunters")

/datum/controller/subsystem/horde/proc/feed_ambushes()
	if(!length(night.stragglers))
		return
	var/headroom = ambush_alive_max - count_ambushers()
	for(var/mob/living/straggler as anything in night.stragglers)
		if(QDELETED(straggler) || straggler.stat == DEAD || near_haven(straggler) || night.stragglers[straggler] <= 0)
			night.stragglers -= straggler
			continue
		if(headroom <= 0)
			continue
		var/sprung = spring_ambush(straggler, min(ambush_wave, headroom, night.stragglers[straggler]))
		night.stragglers[straggler] -= sprung
		headroom -= sprung

/datum/controller/subsystem/horde/proc/spring_ambush(mob/living/straggler, amount)
	var/list/members = list()
	for(var/i in 1 to amount)
		members += pickweight(night.weights)
	return spawn_group(members, straggler, night.ranks, TRUE) ? amount : 0

/datum/controller/subsystem/horde/proc/find_forest(z)
	forest_z = z
	forest_min_x = world.maxx
	forest_min_y = world.maxy
	forest_max_x = 1
	forest_max_y = 1
	var/list/forest_floor = list()
	for(var/area/rogue/outdoors/woods/procedural/forest in world)
		for(var/turf/open/floor/ground in forest)
			if(ground.z != z)
				continue
			if(!forest.cut_off[ground])
				forest_floor += ground
			forest_min_x = min(forest_min_x, ground.x)
			forest_min_y = min(forest_min_y, ground.y)
			forest_max_x = max(forest_max_x, ground.x)
			forest_max_y = max(forest_max_y, ground.y)
	edge_turfs = list()
	for(var/turf/open/floor/ground as anything in forest_floor)
		if(ground.x - forest_min_x < edge_band || ground.y - forest_min_y < edge_band || forest_max_x - ground.x < edge_band || forest_max_y - ground.y < edge_band)
			edge_turfs += ground

/datum/controller/subsystem/horde/proc/edge_sides()
	if(!forest_z)
		find_forest(objectives[1].z)
	. = list()
	for(var/turf/ground as anything in edge_turfs)
		if(ground.x - forest_min_x < edge_band)
			LAZYADD(.["[WEST]"], ground)
		if(forest_max_x - ground.x < edge_band)
			LAZYADD(.["[EAST]"], ground)
		if(ground.y - forest_min_y < edge_band)
			LAZYADD(.["[SOUTH]"], ground)
		if(forest_max_y - ground.y < edge_band)
			LAZYADD(.["[NORTH]"], ground)

/datum/controller/subsystem/horde/proc/edge_spots()
	if(!forest_z)
		find_forest(objectives[1].z)
	var/list/turf/muster_turfs = night ? night.muster_turfs() : edge_turfs
	if(!length(muster_turfs))
		return null
	for(var/attempt in 1 to 20)
		var/turf/origin = pick(muster_turfs)
		if(origin.is_blocked_turf(TRUE) || origin.is_flooded() || player_near(origin, spawn_distance))
			continue
		. = list()
		for(var/turf/open/floor/spot in range(3, origin))
			if(!spot.is_blocked_turf(TRUE) && !spot.is_flooded())
				. += spot
		return
	return null

/datum/controller/subsystem/horde/proc/player_near(turf/spot, distance)
	for(var/mob/living/player in GLOB.player_list)
		var/turf/here = get_turf(player)
		if(player.stat != DEAD && here?.z == spot.z && get_dist(here, spot) <= distance)
			return TRUE
	return FALSE

/datum/controller/subsystem/horde/proc/pick_target()
	var/list/candidates = list()
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat != DEAD && get_turf(player))
			candidates += player
	return length(candidates) ? pick(candidates) : null

/datum/controller/subsystem/horde/proc/seen_turfs(turf/center, radius)
	. = list()
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat == DEAD)
			continue
		var/turf/eye = get_turf(player)
		if(!eye || abs(eye.z - center.z) > 1 || max(abs(eye.x - center.x), abs(eye.y - center.y)) > sight_reach + radius)
			continue
		if(eye.z >= center.z)
			for(var/turf/visible in view(sight_reach, eye))
				if(eye.z == center.z)
					.[visible] = TRUE
				else if(isopenspace(visible))
					.[GET_TURF_BELOW(visible)] = TRUE
		for(var/turf/close in range(spawn_distance - 1, locate(eye.x, eye.y, center.z)))
			.[close] = TRUE

/datum/controller/subsystem/horde/proc/hidden_spots(turf/center, radius, list/within)
	. = list()
	var/list/seen = seen_turfs(center, radius)
	for(var/turf/open/floor/spot in range(radius, center))
		if(!seen[spot] && (!within || !isnull(within[spot])) && !off_limits(spot) && !spot.is_flooded() && !IS_SCORCHING(spot) && !spot.is_blocked_turf(TRUE))
			.[spot] = TRUE

/datum/controller/subsystem/horde/proc/walkable_from(turf/center, reach)
	. = list()
	.[center] = 0
	var/list/frontier = list(center)
	var/cursor = 1
	while(cursor <= length(frontier))
		var/turf/here = frontier[cursor++]
		var/taken = .[here]
		if(taken >= reach)
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/open/floor/next = get_step(here, direction)
			if(!istype(next) || !isnull(.[next]) || next.is_flooded() || IS_SCORCHING(next) || next.is_blocked_turf(TRUE))
				continue
			.[next] = taken + 1
			frontier += next

/datum/controller/subsystem/horde/proc/off_limits(turf/spot)
	if(istype(spot.loc, /area/rogue/indoors))
		return TRUE
	if(spot.z != objectives[1].z)
		return FALSE
	if(!isopenspace(GET_TURF_ABOVE(spot)))
		return TRUE
	for(var/turf/objective as anything in objectives)
		if(within_building(spot, objective, spawn_clearance))
			return TRUE
	return FALSE

/datum/controller/subsystem/horde/proc/bars_spawning(atom/spot)
	return enabled && istype(get_area(spot), /area/rogue/indoors/horde_lodge)

/datum/controller/subsystem/horde/proc/building_of(turf/objective) as /datum/horde_building
	. = buildings[objective]
	if(!.)
		. = new /datum/horde_building(objective, max(yard, haven_margin, spawn_clearance), building_limit)
		buildings[objective] = .

/datum/controller/subsystem/horde/proc/patrol_rooms()
	if(!enabled)
		return null
	if(!patrol_turfs)
		patrol_turfs = list()
		for(var/turf/objective as anything in objectives)
			var/datum/horde_building/building = building_of(objective)
			patrol_turfs += building.rooms
	return patrol_turfs

/datum/controller/subsystem/horde/proc/within_building(atom/spot, turf/objective, margin = 0)
	var/datum/horde_building/building = building_of(objective)
	return building.reach_of(spot) <= margin

/datum/controller/subsystem/horde/proc/scatter_spots(turf/center, reach)
	for(var/attempt in 1 to 30)
		var/distance = rand(spawn_distance, reach)
		var/angle = rand(0, 359)
		var/turf/open/floor/spot = locate(round(center.x + cos(angle) * distance, 1), round(center.y + sin(angle) * distance, 1), center.z)
		if(!istype(spot) || off_limits(spot))
			continue
		var/list/spots = hidden_spots(spot, 3)
		if(length(spots))
			return spots

/datum/controller/subsystem/horde/proc/tunnel_spots(turf/center, list/within)
	. = list()
	var/furthest = 2
	for(var/turf/open/floor/spot in range(ambush_reach, center))
		var/distance = get_dist(spot, center)
		if(distance < furthest || isnull(within[spot]) || off_limits(spot) || spot.is_flooded() || IS_SCORCHING(spot) || spot.is_blocked_turf(TRUE))
			continue
		if(distance > furthest)
			furthest = distance
			. = list()
		.[spot] = TRUE

/datum/controller/subsystem/horde/proc/rank_spots(turf/origin, turf/center, list/reachable, behind)
	var/start = get_dist_euclidian(origin, center)
	var/list/posts = list()
	for(var/turf/post as anything in reachable)
		if(get_dist(origin, post) > rank_depth + 2)
			continue
		var/gain = get_dist_euclidian(post, center) - start
		if((behind ? gain : -gain) >= rank_depth)
			posts += post
	for(var/attempt in 1 to min(5, length(posts)))
		. = hidden_spots(pick(posts), 1, reachable)
		if(length(.))
			return

/datum/controller/subsystem/horde/proc/spawn_group(list/members, mob/living/target, ranks = FALSE, ambush = FALSE)
	var/turf/center
	var/list/spots
	if(!l4d_spawning && !night?.encircles && !ambush)
		target = null
		center = pick(objectives)
		spots = edge_spots()
	else
		center = get_turf(target)
		if(!center)
			return FALSE
		var/turf/surface = locate(center.x, center.y, objectives[1].z)
		if(center.z > surface.z || (!ambush && center.z < surface.z))
			center = surface
		if(center.z < surface.z)
			var/list/reachable = walkable_from(center, ambush_reach * 2)
			spots = hidden_spots(center, ambush_reach, reachable)
			if(!length(spots))
				spots = tunnel_spots(center, reachable)
		else
			spots = scatter_spots(center, ambush ? ambush_reach : spawn_reach)
	if(!length(spots))
		return FALSE
	var/turf/origin = pick(spots)
	var/list/front_spots = list()
	for(var/turf/spot as anything in spots)
		if(get_dist(spot, origin) <= 2)
			front_spots += spot
	var/list/rear_spots = front_spots
	if(ranks)
		var/list/reachable = walkable_from(origin, rank_depth * 3)
		var/list/behind = rank_spots(origin, center, reachable, TRUE)
		if(length(behind))
			rear_spots = behind
		else
			var/list/ahead = rank_spots(origin, center, reachable, FALSE)
			if(length(ahead))
				front_spots = ahead
	var/mob/living/prey = (target && !near_haven(target)) ? target : null
	for(var/recruit_type in members)
		muster(new recruit_type(pick((ranks && ranged_units[recruit_type]) ? rear_spots : front_spots)), ambush, prey)
	return TRUE

/datum/controller/subsystem/horde/proc/muster(mob/living/recruit, ambush = FALSE, mob/living/prey)
	RETURN_TYPE(/datum/horde_march)
	var/datum/horde_march/march = new(recruit, pick(objectives))
	march.ambusher = ambush
	march.prey = prey
	marches += march
	enlist(recruit)
	return march

/datum/controller/subsystem/horde/proc/is_horde(mob/living/suspect)
	return enabled && suspect && HAS_TRAIT_FROM(suspect, TRAIT_BASHDOORS, HORDE_TRAIT)

/datum/controller/subsystem/horde/proc/adopt(mob/living/offspring)
	if(QDELETED(offspring))
		return
	var/datum/horde_march/march = muster(offspring)
	if(!night)
		begin_retreat(march)

/datum/controller/subsystem/horde/proc/warn_player(mob/living/player, human)
	if(player.cmode || (player.in_combat_until && world.time < player.in_combat_until + alert_quiet))
		return
	if(last_alerts[player] && world.time < last_alerts[player] + alert_quiet)
		return
	last_alerts[player] = world.time
	to_chat(player, span_userdanger(human ? "Footsteps in the dark. Someone is closing in on you!" : "Something is moving in the dark, and it is close!"))
	if(human)
		player.playsound_local(player, pick('sound/misc/jumphumans (1).ogg', 'sound/misc/jumphumans (2).ogg', 'sound/misc/jumphumans (3).ogg'), 100)
	else
		player.playsound_local(player, pick('sound/misc/jumpscare (1).ogg', 'sound/misc/jumpscare (2).ogg', 'sound/misc/jumpscare (3).ogg', 'sound/misc/jumpscare (4).ogg'), 100)
	shake_camera(player, 2, 2)

/datum/controller/subsystem/horde/proc/enlist(mob/living/recruit)
	recruit.faction -= FACTION_NEUTRAL
	recruit.faction -= FACTION_STATION
	if(!(HORDE_FACTION in recruit.faction))
		recruit.faction += HORDE_FACTION
	if(!HAS_TRAIT_FROM(recruit, TRAIT_BASHDOORS, HORDE_TRAIT))
		ADD_TRAIT(recruit, TRAIT_BASHDOORS, HORDE_TRAIT)
	var/datum/behavior_tree/node/parallel/root/brain = recruit.ai_root
	if(!brain)
		return
	brain.short_sighted = TRUE
	if(ai_paused && !(brain.pause_sources & AI_PAUSE_HORDE))
		brain.pause(AI_PAUSE_HORDE)
	if(brain.can_idle)
		brain.can_idle = FALSE
		recruit.ai_reset_status()

/datum/controller/subsystem/horde/proc/begin_retreat(datum/horde_march/march)
	var/mob/living/fleer = march.marcher
	if(QDELETED(fleer) || fleer.stat == DEAD)
		return
	march.exit = nearest_exit(get_turf(fleer))
	march.waypoint = null
	march.quarry = null
	march.prey = null
	if(fleer.ai_root?.order)
		return
	pacify(fleer)
	march.waypoint = leg_toward(get_turf(fleer), march.exit)
	send_to(fleer, march.waypoint)
	march.still_since = world.time

/datum/controller/subsystem/horde/proc/rally(datum/horde_march/march)
	var/mob/living/marcher = march.marcher
	march.exit = null
	march.waypoint = null
	march.ambusher = FALSE
	marcher.pet_passive = FALSE
	marcher.ai_bb_clear(AIBLK_BASIC_MOB_FLEEING)
	enlist(marcher)
	marcher.ai_cancel_actions()

/datum/controller/subsystem/horde/proc/pacify(mob/living/fleer)
	fleer.pet_passive = TRUE
	fleer.faction |= FACTION_NEUTRAL
	fleer.ai_calm_down()
	fleer.ai_bb_set(AIBLK_BASIC_MOB_FLEEING, TRUE)
	fleer.ai_bb_clear(AIBLK_PURSUIT_LAST_KNOWN_LOC)
	fleer.ai_bb_clear(AIBLK_PURSUIT_SEEN_TARGET)
	if(fleer.ai_root)
		fleer.ai_root.scavenge_barred = TRUE

/datum/controller/subsystem/horde/proc/nearest_exit(turf/here)
	if(!forest_z)
		find_forest(objectives[1].z)
	var/x = here.x
	var/y = here.y
	var/west = here.x - forest_min_x
	var/east = forest_max_x - here.x
	var/south = here.y - forest_min_y
	var/north = forest_max_y - here.y
	var/closest = min(west, east, south, north)
	if(closest == west)
		x = forest_min_x
	else if(closest == east)
		x = forest_max_x
	else if(closest == south)
		y = forest_min_y
	else
		y = forest_max_y
	var/turf/edge = locate(x, y, forest_z)
	return open_turf_near(edge) || open_turf_near(edge, shore_reach) || edge

/datum/controller/subsystem/horde/proc/watched(mob/living/fleer)
	var/turf/here = get_turf(fleer)
	if(!here)
		return FALSE
	for(var/mob/living/player in GLOB.player_list)
		if(player.stat == DEAD)
			continue
		var/turf/eye = get_turf(player)
		if(!eye || max(abs(eye.x - here.x), abs(eye.y - here.y)) > sight_range)
			continue
		if(eye.z == here.z + 1)
			return TRUE
		if(eye.z == here.z && (fleer in view(sight_range, player)))
			return TRUE
	return FALSE

/datum/controller/subsystem/horde/proc/direct_marches()
	occupants_by_objective.Cut()
	var/list/shut_out = list()
	var/list/inside = list()
	var/list/diggers = list()
	var/list/sites = list()
	for(var/datum/horde_march/march as anything in marches)
		var/mob/living/marcher = march.marcher
		if(QDELETED(marcher) || marcher.stat == DEAD)
			marches -= march
			continue
		if(QDELETED(march.prey))
			march.prey = null
		if(QDELETED(march.quarry))
			march.quarry = null
		if(marcher.ai_root?.pause_sources)
			continue
		if(marcher.ai_root?.order)
			march.waypoint = null
			continue
		if(march.exit)
			direct_retreat(march)
			continue
		enlist(marcher)
		var/datum/behavior_tree/node/parallel/root/brain = marcher.ai_root
		if(!brain)
			continue
		brain.scavenge_barred = is_hunting(march)
		var/turf/here = get_turf(marcher)
		if(!here)
			continue
		var/turf/rally = null
		if(marcher.rock_digger())
			diggers[march.objective] = marcher
		var/reach = building_of(march.objective).reach_of(here)
		if(reach <= 0)
			inside[march.objective] = TRUE
		else if(march.waypoint && within_building(march.waypoint, march.objective, yard) && brain.blackboard[AIBLK_FAILED_PATH_TIME] && world.time - brain.blackboard[AIBLK_FAILED_PATH_TIME] < breach_notice)
			shut_out[march.objective] = TRUE
			var/turf/site = sites[march.objective]
			if(!site || get_dist(here, march.objective) < get_dist(site, march.objective))
				sites[march.objective] = here
			var/mob/living/lead = breach_leads[march.objective]
			if(lead != marcher && !QDELETED(lead) && lead.stat != DEAD && get_dist(lead, march.objective) < get_dist(here, march.objective))
				rally = open_turf_near(locate(lead.x, lead.y, here.z))
		if(brain.blackboard[AIBLK_BASIC_MOB_CURRENT_TARGET] || brain.blackboard[AIBLK_PURSUIT_LAST_KNOWN_LOC])
			march.waypoint = null
			continue
		if(here != march.last_turf || world.time < marcher.next_door_bash)
			march.last_turf = here
			march.still_since = world.time
		if(march.waypoint && (here.z != march.waypoint.z || get_dist(here, march.waypoint) > 1) && world.time - march.still_since < stuck_grace)
			continue
		var/turf/next = rally || next_waypoint(march, here)
		if(!next)
			continue
		march.waypoint = next
		march.still_since = world.time
		send_to(marcher, next)
	breach_leads = diggers
	breach_sites = sites
	for(var/turf/objective as anything in objectives)
		if(!night || spawning_paused_at || !shut_out[objective] || inside[objective])
			shut_out_since -= objective
			continue
		if(!shut_out_since[objective])
			shut_out_since[objective] = world.time
		if(diggers[objective] || world.time - shut_out_since[objective] < breach_delay)
			continue
		send_breacher(objective)
		shut_out_since[objective] = world.time

/datum/controller/subsystem/horde/proc/covered(mob/living/worker)
	for(var/datum/horde_march/march as anything in marches)
		var/mob/living/ally = march.marcher
		if(ally == worker || QDELETED(ally) || ally.stat != CONSCIOUS || abs(ally.z - worker.z) > 1)
			continue
		if(max(abs(ally.x - worker.x), abs(ally.y - worker.y)) <= cover_range && ally.npc_aggroed())
			return TRUE
	return FALSE

/datum/controller/subsystem/horde/proc/send_breacher(turf/objective)
	var/list/choices = night.theme.breacher_units(night)
	var/list/turf/spots = length(choices) ? edge_spots() : null
	if(!length(spots))
		return
	var/breacher_type = pickweight(choices)
	var/datum/horde_march/march = muster(new breacher_type(pick(spots)))
	march.objective = objective
	log_game("Horde breacher [breacher_type] sent against [AREACOORD(objective)]")

/datum/controller/subsystem/horde/proc/is_hunting(datum/horde_march/march)
	if(march.prey && !QDELETED(march.prey) && march.prey.stat != DEAD)
		return TRUE
	return length(building_occupants(march.objective)) > 0

/datum/controller/subsystem/horde/proc/direct_retreat(datum/horde_march/march)
	var/mob/living/fleer = march.marcher
	if(!watched(fleer))
		marches -= march
		qdel(fleer)
		return
	if(!fleer.pet_passive)
		begin_retreat(march)
		return
	var/turf/here = get_turf(fleer)
	if(here != march.last_turf)
		march.last_turf = here
		march.still_since = world.time
	if(!fleer.ai_bb_get(AIBLK_BASIC_MOB_FLEEING))
		fleer.ai_bb_set(AIBLK_BASIC_MOB_FLEEING, TRUE)
	if(get_dist(here, march.exit) <= 1)
		return
	var/distracted = fleer.ai_bb_get(AIBLK_BASIC_MOB_CURRENT_TARGET) || fleer.ai_bb_get(AIBLK_HIGHEST_THREAT_MOB) || fleer.ai_bb_get(AIBLK_PURSUIT_LAST_KNOWN_LOC)
	if(distracted)
		pacify(fleer)
	else if(march.waypoint && get_dist(here, march.waypoint) > 1 && world.time - march.still_since < stuck_grace)
		return
	march.waypoint = leg_toward(here, march.exit)
	march.still_since = world.time
	send_to(fleer, march.waypoint)

/datum/controller/subsystem/horde/proc/send_to(mob/living/marcher, turf/destination)
	marcher.ai_cancel_actions()
	marcher.ai_bb_set(AIBLK_WANDER_POINT, destination)
	marcher.ai_append_tail(BT_TAIL_WANDER)
	marcher.ai_bb_set(AIBLK_AI_ALERT_MODE_UNTIL, world.time + 30 SECONDS)
	marcher.ai_wake_for_combat()

/datum/controller/subsystem/horde/proc/next_waypoint(datum/horde_march/march, turf/here)
	if(march.prey)
		if(!QDELETED(march.prey) && march.prey.stat != DEAD && !near_haven(march.prey))
			return leg_toward(here, get_turf(march.prey))
		march.prey = null
	var/turf/objective = march.objective
	if(here.z != objective.z || within_building(here, objective, yard))
		return search_waypoint(march)
	if(shut_out_since[objective] && march.marcher.rock_digger())
		var/turf/site = breach_sites[objective]
		if(!site || get_dist(here, site) <= yard || get_dist(here, objective) <= get_dist(site, objective))
			return search_waypoint(march)
		return leg_toward(here, site)
	return leg_toward(here, objective)

/datum/controller/subsystem/horde/proc/leg_toward(turf/here, turf/goal)
	var/distance = max(abs(here.x - goal.x), abs(here.y - goal.y))
	if(distance <= march_leg)
		return open_turf_near(goal) || open_turf_near(goal, shore_reach) || goal
	var/ratio = march_leg / distance
	var/turf/leg = locate(here.x + round((goal.x - here.x) * ratio), here.y + round((goal.y - here.y) * ratio), here.z)
	return open_turf_near(leg) || open_turf_near(leg, shore_reach) || goal

/datum/controller/subsystem/horde/proc/search_waypoint(datum/horde_march/march)
	var/turf/objective = march.objective
	if(!in_building(march.quarry, objective))
		var/list/quarries = building_occupants(objective)
		march.quarry = length(quarries) ? pick(quarries) : null
	if(march.quarry)
		var/turf/hunted = get_turf(march.quarry)
		return open_turf_near(locate(hunted.x + rand(-search_spread, search_spread), hunted.y + rand(-search_spread, search_spread), hunted.z))
	var/datum/horde_building/building = building_of(objective)
	if(!length(building.rooms))
		return null
	for(var/attempt in 1 to 5)
		var/turf/spot = pick(building.rooms)
		if(!spot.is_flooded() && !spot.is_blocked_turf(TRUE))
			return spot
	return open_turf_near(pick(building.rooms))

/datum/controller/subsystem/horde/proc/in_building(mob/living/player, turf/objective)
	if(QDELETED(player) || player.stat == DEAD || !isturf(player.loc))
		return FALSE
	var/datum/horde_building/building = building_of(objective)
	return (player.z in building.floors) && building.reach_of(player) <= yard

/datum/controller/subsystem/horde/proc/building_occupants(turf/objective)
	var/list/occupants = occupants_by_objective[objective]
	if(occupants)
		return occupants
	occupants = list()
	for(var/mob/living/player in GLOB.player_list)
		if(in_building(player, objective))
			occupants += player
	occupants_by_objective[objective] = occupants
	return occupants

/datum/controller/subsystem/horde/proc/open_turf_near(turf/center, radius = 2)
	if(!center)
		return null
	for(var/turf/open/floor/spot in spiral_range_turfs(radius, center))
		if(!spot.is_flooded() && !spot.is_blocked_turf(TRUE))
			return spot
	return null

#undef HORDE_L4D_SPAWNING
#undef HORDE_TRAIT
#undef HORDE_FACTION
