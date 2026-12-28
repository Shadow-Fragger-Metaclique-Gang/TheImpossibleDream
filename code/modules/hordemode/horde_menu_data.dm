/proc/horde_knob(key, name, low, high, step, hint, scale = 1, unit = "")
	return list("key" = key, "name" = name, "min" = low, "max" = high, "step" = step, "hint" = hint, "scale" = scale, "unit" = unit)

/proc/horde_night_knobs()
	var/static/list/knobs = list(
		"budget" = horde_knob("budget", "Wave budget", 0, 5000, 5, "Threat points each wave may spend", 1, "TP"),
		"cap" = horde_knob("cap", "Alive cap", 1, 150, 1, "Most marchers alive at once, ambushers aside"),
		"tier_cap" = horde_knob("tier_cap", "Tier cap", 1, 200, 1, "Costliest unit allowed on the roster", 1, "TP"),
		"tier_bias" = horde_knob("tier_bias", "Tier bias", -4, 4, 0.1, "Above zero favours costly units, below zero cheap ones"),
		"tier_floor" = horde_knob("tier_floor", "Tier floor", 0, 1, 0.05, "Drops units cheaper than this share of the costliest one"),
		"cost_mult" = horde_knob("cost_mult", "Cost multiplier", 0.1, 5, 0.1, "Scales what every unit costs the budget"),
		"group_min" = horde_knob("group_min", "Smallest group", 1, 20, 1, "Fewest units sent at once"),
		"group_max" = horde_knob("group_max", "Largest group", 1, 20, 1, "Most units sent at once"),
		"kinship" = horde_knob("kinship", "Kinship", 0, 100, 5, "Chance each member matches the group's lead", 1, "%"),
		"spawn_gap" = horde_knob("spawn_gap", "Least group gap", 0, 300, 5, "Overrides shorter pacing gaps", 10, "s"),
	)
	return knobs

/proc/horde_tuning()
	var/static/list/tuning = list(
		"Budget" = list(
			horde_knob("budget_base", "Base budget", 0, 1000, 5, "Wave budget before players and nights", 1, "TP"),
			horde_knob("budget_per_player", "Budget per player", 0, 500, 5, "Added for each living player at nightfall", 1, "TP"),
			horde_knob("budget_growth", "Growth per night", 0, 3, 0.05, "Budget growth for each night past the first"),
		),
		"Crowd" = list(
			horde_knob("cap_base", "Base cap", 0, 100, 1, "Alive cap before players and nights"),
			horde_knob("cap_per_player", "Cap per player", 0, 30, 1, "Added for each living player at nightfall"),
			horde_knob("cap_growth", "Cap growth per night", 0, 20, 1, "Added for each night past the first"),
			horde_knob("cap_max", "Cap ceiling", 1, 150, 1, "The cap never passes this before mutators"),
		),
		"Pacing" = list(
			horde_knob("gap_min", "Shortest group gap", 0, 300, 1, "Least time between groups", 10, "s"),
			horde_knob("gap_max", "Longest group gap", 0, 300, 1, "Most time between groups", 10, "s"),
			horde_knob("peak_max", "Longest peak", 0, 900, 5, "A peak ends after this even with foes alive", 10, "s"),
			horde_knob("relax_min", "Shortest breather", 0, 900, 5, "Least rest between waves", 10, "s"),
			horde_knob("relax_max", "Longest breather", 0, 900, 5, "Most rest between waves", 10, "s"),
			horde_knob("stuck_grace", "Stuck grace", 1, 120, 1, "Idle time before a marcher picks a new waypoint", 10, "s"),
			horde_knob("breach_delay", "Breach delay", 1, 600, 5, "Time marchers stay shut out before a breacher is sent", 10, "s"),
		),
		"Intensity" = list(
			horde_knob("intensity_high", "Peak pressure", 1, 100, 5, "Mean pressure that stops the build-up"),
			horde_knob("intensity_low", "Calm pressure", 0, 100, 5, "Pressure that lets a peak end early"),
			horde_knob("intensity_per_damage", "Per damage", 0, 10, 0.1, "Pressure for each point of damage taken"),
			horde_knob("intensity_per_foe", "Per close foe", 0, 20, 0.5, "Pressure for each foe in reach"),
			horde_knob("intensity_decay", "Decay", 0, 50, 1, "Pressure lost each beat out of danger"),
			horde_knob("remnant_fraction", "Remnant share", 0, 1, 0.05, "Share of the cap that counts as mopped up"),
		),
		"Ambushes" = list(
			horde_knob("ambush_base", "Pack size", 0, 100, 1, "Hunters sent after each straggler on night one"),
			horde_knob("ambush_growth", "Growth per night", 0, 20, 1, "Hunters added each later night"),
			horde_knob("ambush_max", "Largest pack", 0, 100, 1, "Packs never pass this"),
			horde_knob("ambush_wave", "Hunters at once", 1, 20, 1, "Hunters sprung together"),
			horde_knob("ambush_alive_max", "Ambushers alive", 0, 150, 1, "Most ambushers alive at once"),
		),
		"Rolls and pay" = list(
			horde_knob("mutator_chance", "Mutator chance", 0, 100, 5, "Chance a night after the first rolls a mutator", 1, "%"),
			horde_knob("tier_bias_growth", "Tier bias growth", 0, 2, 0.05, "Tier bias added each night"),
			horde_knob("tier_bias_max", "Tier bias ceiling", 0, 5, 0.1, "Tier bias stops growing here"),
			horde_knob("mammon_per_tier", "Mammon per tier", 0, 10, 0.1, "Kill pay for each point of the night's tier cap", 1, "m"),
			horde_knob("assist_share", "Assist share", 0, 1, 0.05, "Share of the kill pay each helper gets"),
		),
	)
	return tuning

/datum/horde_menu/ui_static_data(mob/user)
	var/list/data = list()
	var/list/costs = unit_costs()
	var/list/homes = list()
	var/list/themes = list()
	for(var/datum/horde_theme/theme as anything in SShorde.themes)
		var/list/warbands = list()
		for(var/warband in theme.warbands)
			warbands += warband
		themes += list(list("name" = theme.name, "weight" = theme.weight, "warbands" = warbands))
		for(var/unit in theme.all_units())
			homes[unit] ||= theme.name
	var/list/units = list()
	for(var/unit in costs)
		units += list(list("path" = "[unit]", "name" = unit_label(unit), "cost" = costs[unit], "theme" = homes[unit]))
	var/list/mutators = list()
	for(var/datum/horde_mutator/mutator as anything in SShorde.mutators)
		mutators += list(list(
			"name" = mutator.name,
			"omen" = mutator.announcement,
			"budget_mult" = mutator.budget_mult,
			"cap_mult" = mutator.cap_mult,
			"tier_cap_mult" = mutator.tier_cap_mult,
		))
	var/list/knobs = horde_night_knobs()
	var/list/night_knobs = list()
	for(var/key in knobs)
		night_knobs += list(knobs[key])
	var/list/lodges = list()
	for(var/turf/objective as anything in SShorde.objectives)
		lodges += list(lodge_bounds(SShorde.building_of(objective)))
	data["units"] = units
	data["themes"] = themes
	data["mutators"] = mutators
	data["night_knobs"] = night_knobs
	data["tuning"] = horde_tuning()
	data["phases"] = SSnightshift.phase_starts()
	data["lodges"] = lodges
	data["world_size"] = list(world.maxx, world.maxy)
	data["levels"] = levels()
	data["ground_z"] = length(SShorde.objectives) ? SShorde.objectives[1].z : 1
	return data

/datum/horde_menu/proc/lodge_bounds(datum/horde_building/building)
	var/low_x = world.maxx
	var/low_y = world.maxy
	var/high_x = 1
	var/high_y = 1
	for(var/turf/room as anything in building.rooms)
		low_x = min(low_x, room.x)
		low_y = min(low_y, room.y)
		high_x = max(high_x, room.x)
		high_y = max(high_y, room.y)
	return list("x" = low_x, "y" = low_y, "w" = max(1, high_x - low_x + 1), "h" = max(1, high_y - low_y + 1))

/datum/horde_menu/ui_data(mob/user)
	var/list/data = list()
	for(var/mob/living/marcher as anything in selected.Copy())
		if(!SShorde.march_of(marcher))
			deselect(marcher)
	data["clock"] = clock_data()
	data["night"] = length(SShorde.objectives) ? night_data(SShorde.night || SShorde.forecast()) : null
	data["director"] = list(
		"ai_paused" = SShorde.ai_paused,
		"spawning_paused" = !!SShorde.spawning_paused_at,
		"near_spawns" = SShorde.l4d_spawning,
		"pressure" = round(SShorde.mean_intensity()),
		"quiet_nights" = SShorde.quiet_nights,
	)
	data["tuned"] = tuned_data()
	data["mobs"] = mobs_data()
	data["detail"] = focus ? detail_data(focus) : null
	data["players"] = players_data()
	data["history"] = history_data()
	data["click_mode"] = click_mode
	data["hold_on_arrival"] = hold_on_arrival
	data["spawn_path"] = spawn_path ? "[spawn_path]" : null
	data["spawn_amount"] = spawn_amount
	var/list/chart = chart_data()
	if(chart)
		data["chart"] = chart
	return data

/datum/horde_menu/proc/clock_data()
	var/next = SSnightshift.next_phase()
	var/now = station_time()
	return list(
		"started" = SSticker.HasRoundStarted(),
		"now" = now,
		"phase" = GLOB.tod,
		"next" = next,
		"left" = round(daytimeDiff(now, SSnightshift.phase_starts()[next]) / 10),
		"held" = !!SSticker.station_clock_held_at,
		"rate" = SSticker.station_time_rate_multiplier,
		"usual_rate" = initial(SSticker.station_time_rate_multiplier),
		"override" = GLOB.todoverride || null,
	)

/datum/horde_menu/proc/night_data(datum/horde_night/tonight)
	var/live = tonight == SShorde.night
	var/now = SShorde.spawning_paused_at || world.time
	var/ambushers = SShorde.count_ambushers()
	var/total = 0
	for(var/unit in tonight.weights)
		total += tonight.weights[unit]
	var/list/roster = list()
	for(var/unit in tonight.roster)
		roster += list(list(
			"path" = "[unit]",
			"name" = unit_label(unit),
			"cost" = tonight.cost_of(unit),
			"share" = total ? round(100 * (tonight.weights[unit] || 0) / total, 0.1) : 0,
		))
	var/list/knobs = horde_night_knobs()
	var/list/values = list()
	for(var/key in knobs)
		values[key] = round(tonight.vars[key] / knobs[key]["scale"], 0.01)
	var/list/overridden = list()
	for(var/key in tonight.overrides)
		overridden += key
	var/list/pending = list()
	for(var/unit in tonight.pending)
		pending += unit_label(unit)
	return list(
		"live" = live,
		"number" = tonight.number,
		"theme" = tonight.theme.name,
		"warband" = tonight.warband,
		"mutator" = tonight.mutator?.name,
		"odd_pairing" = tonight.mutator && !tonight.suits(tonight.mutator),
		"omen" = tonight.flavor || tonight.theme.announcement,
		"mutator_omen" = tonight.mutator?.omen(tonight),
		"players" = tonight.players,
		"wave" = tonight.wave,
		"stage" = tonight.stage,
		"stage_left" = live && tonight.stage_ends ? max(0, round((tonight.stage_ends - now) / 10)) : null,
		"next_group" = live ? max(0, round((tonight.next_group_at - now) / 10)) : null,
		"spent" = tonight.spent,
		"total_spent" = tonight.total_spent,
		"alive" = length(SShorde.marches) - ambushers,
		"ambushers" = ambushers,
		"pending" = pending,
		"pending_cost" = tonight.pending_cost,
		"roster" = roster,
		"knobs" = values,
		"overrides" = overridden,
		"bounty" = SShorde.tier_cap_for(tonight.number) * SShorde.mammon_per_tier,
	)

/datum/horde_menu/proc/tuned_data()
	var/list/tuned = list()
	var/list/tuning = horde_tuning()
	for(var/group in tuning)
		for(var/list/knob as anything in tuning[group])
			var/key = knob["key"]
			tuned[key] = list(
				round(SShorde.vars[key] / knob["scale"], 0.01),
				round(initial(SShorde.vars[key]) / knob["scale"], 0.01),
			)
	return tuned

/datum/horde_menu/proc/mobs_data()
	var/list/rows = list()
	for(var/datum/horde_march/march as anything in SShorde.marches)
		var/mob/living/marcher = march.marcher
		if(QDELETED(marcher) || marcher.stat == DEAD)
			continue
		var/turf/here = get_turf(marcher)
		rows += list(list(
			"ref" = REF(marcher),
			"name" = marcher.name,
			"kind" = unit_label(marcher.type),
			"health" = round(marcher.body_condition(), 0.1),
			"task" = march.describe(),
			"mood" = march.mood(),
			"ordered" = !!marcher.ai_root?.order,
			"ambusher" = march.ambusher,
			"selected" = !!selected[marcher],
			"x" = here?.x,
			"y" = here?.y,
			"z" = here?.z,
		))
	return rows

/datum/horde_menu/proc/players_data()
	var/list/rows = list()
	for(var/mob/living/player in GLOB.player_list)
		var/turf/here = get_turf(player)
		rows += list(list(
			"ref" = REF(player),
			"name" = player.real_name || player.name,
			"ckey" = player.ckey,
			"health" = round(player.body_condition(), 0.1),
			"stat" = player.stat,
			"pressure" = round(SShorde.intensity[player] || 0),
			"haven" = length(SShorde.objectives) && SShorde.near_haven(player),
			"hunters" = SShorde.night?.stragglers?[player] || 0,
			"x" = here?.x,
			"y" = here?.y,
			"z" = here?.z,
		))
	return rows

/datum/horde_menu/proc/history_data()
	var/list/rows = list()
	for(var/datum/horde_night/past as anything in SShorde.history)
		rows += list(list(
			"number" = past.number,
			"theme" = past.theme?.name,
			"warband" = past.warband,
			"mutator" = past.mutator?.name,
			"players" = past.players,
			"waves" = past.wave,
			"spent" = past.total_spent,
		))
	return rows

/datum/horde_menu/proc/detail_data(mob/living/marcher)
	var/datum/horde_march/march = SShorde.march_of(marcher)
	var/datum/behavior_tree/node/parallel/root/brain = marcher.ai_root
	var/list/blackboard = brain?.blackboard
	var/atom/target = blackboard?[AIBLK_BASIC_MOB_CURRENT_TARGET]
	var/obj/item/held = marcher.get_active_held_item()
	var/list/detail = list(
		"ref" = REF(marcher),
		"name" = marcher.name,
		"path" = "[marcher.type]",
		"health" = round(marcher.body_condition(), 0.1),
		"stat" = marcher.stat,
		"task" = march?.describe(),
		"mood" = march?.mood(),
		"ordered" = !!brain?.order,
		"issuer" = brain?.order?.issuer,
		"frozen" = !!(brain?.pause_sources & AI_PAUSE_ALONE),
		"area" = get_area_name(marcher),
		"target" = QDELETED(target) ? null : target.name,
		"target_distance" = QDELETED(target) ? null : get_dist(marcher, target),
		"thought" = brain?.active_node_text,
		"held" = isitem(held) ? held.name : null,
		"path_left" = length(brain?.path),
		"cost" = SShorde.unit_cost(marcher.type),
		"blood_lost" = marcher.blood_lost(),
		"bleed_rate" = round(marcher.get_bleed_rate() || 0, 0.01),
		"threats" = threat_rows(blackboard?[AIBLK_MOB_AGGRO_TABLE]),
	)
	if(iscarbon(marcher))
		fill_body_data(detail, marcher)
		return detail
	detail["hp"] = round(marcher.health, 0.1)
	detail["max_hp"] = marcher.maxHealth
	detail["wounds"] = wound_rows(marcher.simple_wounds)
	return detail

/datum/horde_menu/proc/fill_body_data(list/detail, mob/living/carbon/body)
	var/list/limbs = list()
	for(var/obj/item/bodypart/limb in body.bodyparts)
		if(QDELETED(limb))
			continue
		limbs += list(list(
			"zone" = limb.body_zone,
			"name" = parse_zone(limb.body_zone),
			"brute" = round(limb.brute_dam, 0.1),
			"burn" = round(limb.burn_dam, 0.1),
			"max" = round(limb.max_damage),
			"disabled" = !!limb.disabled,
			"wounds" = wound_rows(limb.wounds),
		))
	var/list/missing = list()
	for(var/zone in body.get_missing_limbs())
		missing += zone
	detail["limbs"] = limbs
	detail["missing"] = missing
	detail["pain"] = round(body.get_complex_pain(), 0.1)
	detail["pain_limit"] = body.STAWIL * 10

/datum/horde_menu/proc/wound_rows(list/datum/wound/wounds)
	var/list/rows = list()
	for(var/datum/wound/wound in wounds)
		if(QDELETED(wound))
			continue
		rows += list(list(
			"name" = wound.name,
			"count" = wound.amount,
			"critical" = wound.critical || wound.severity >= WOUND_SEVERITY_CRITICAL,
			"mortal" = wound.mortal,
			"bleed" = round(wound.bleed_rate || 0, 0.01),
			"internal" = wound.internal_bleeding,
		))
	return rows

/datum/horde_menu/proc/threat_rows(list/table)
	var/list/rows = list()
	for(var/mob/foe in table)
		if(!QDELETED(foe))
			rows += list(list("name" = foe.name, "threat" = round(table[foe], 0.1)))
	return rows

/mob/living/proc/body_condition()
	return clamp(100 * health / max(1, maxHealth), 0, 100)

/mob/living/carbon/body_condition()
	var/whole = 0
	var/lost = 0
	for(var/obj/item/bodypart/limb in bodyparts)
		if(QDELETED(limb))
			continue
		whole += limb.max_damage
		lost += min(limb.get_damage(), limb.max_damage)
	var/severed = length(get_missing_limbs()) * BODYPART_MAX_DAMAGE_LIMB * STACON / 10
	whole += severed
	lost += severed
	return whole ? clamp(100 * (whole - lost) / whole, 0, 100) : 0

/mob/living/proc/blood_lost()
	if(!initial(blood_volume))
		return null
	return round(clamp(100 * (1 - blood_volume / BLOOD_VOLUME_NORMAL), 0, 100), 0.1)

/mob/living/carbon/blood_lost()
	if(NOBLOOD in dna?.species?.species_traits)
		return null
	return round(clamp(100 * (1 - blood_volume / BLOOD_VOLUME_NORMAL), 0, 100), 0.1)
