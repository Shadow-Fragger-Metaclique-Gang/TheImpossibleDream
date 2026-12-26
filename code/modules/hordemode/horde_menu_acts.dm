/datum/horde_menu/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	viewer = ui.user.client
	return act_clock(action, params) || act_night(action, params) || act_tuning(action, params) || act_selection(action, params) || act_orders(action, params) || act_fates(action, params) || act_spawning(action, params)

/datum/horde_menu/proc/knob_value(list/knob, value)
	if(!knob || !isnum(value))
		return null
	return clamp(value, knob["min"], knob["max"]) * knob["scale"]

/datum/horde_menu/proc/act_clock(action, list/params)
	if(!(action in list("hold_clock", "skip_phase", "jump_phase", "set_rate")))
		return FALSE
	if(!SSticker.HasRoundStarted())
		warn("The round has not started.")
		return TRUE
	switch(action)
		if("hold_clock")
			if(SSticker.station_clock_held_at)
				SSticker.release_station_clock()
			else
				SSticker.hold_station_clock()
			announce_act("[SSticker.station_clock_held_at ? "paused" : "resumed"] the day-night cycle")
		if("skip_phase")
			jump_to_phase(SSnightshift.next_phase())
		if("jump_phase")
			if(params["phase"] in SSnightshift.phase_starts())
				jump_to_phase(params["phase"])
		if("set_rate")
			if(isnum(params["rate"]))
				SSticker.set_station_clock_rate(clamp(round(params["rate"]), 1, 1000))
				announce_act("set the day-night speed to [SSticker.station_time_rate_multiplier]")
	return TRUE

/datum/horde_menu/proc/jump_to_phase(phase)
	SSnightshift.jump_to_phase(phase)
	SShorde.check_tod()
	announce_act("moved the day-night cycle to [phase]")

/datum/horde_menu/proc/act_night(action, list/params)
	if(!length(SShorde.objectives))
		return FALSE
	var/datum/horde_night/tonight = SShorde.night || SShorde.forecast()
	var/label = SShorde.night ? "night [tonight.number]" : "the forecast for night [tonight.number]"
	switch(action)
		if("set_theme")
			for(var/datum/horde_theme/theme as anything in SShorde.themes)
				if(theme.name == params["theme"])
					SShorde.retheme(tonight, theme)
					announce_act("set the theme of [label] to [theme.name]")
		if("set_warband")
			SShorde.set_warband(tonight, params["warband"])
			announce_act("set the warband of [label] to [tonight.warband]")
		if("set_mutator")
			var/datum/horde_mutator/chosen
			for(var/datum/horde_mutator/mutator as anything in SShorde.mutators)
				if(mutator.name == params["mutator"])
					chosen = mutator
			SShorde.set_mutator(tonight, chosen)
			announce_act("set the mutator of [label] to [chosen ? chosen.name : "none"]")
		if("reroll")
			SShorde.reroll_night(tonight)
			announce_act("rerolled [label] into [tonight.theme.name][tonight.mutator ? " / [tonight.mutator.name]" : ""]")
		if("set_number")
			if(!SShorde.night && isnum(params["number"]))
				SShorde.set_next_number(clamp(round(params["number"]), 1, 100))
				announce_act("set the next night to number [tonight.number]")
		if("set_knob")
			var/list/knob = istext(params["key"]) ? horde_night_knobs()[params["key"]] : null
			var/value = knob && knob_value(knob, params["value"])
			if(!isnull(value))
				SShorde.set_override(tonight, knob["key"], value)
				announce_act("set [knob["name"]] of [label] to [params["value"]]")
		if("reset_knob")
			if(params["key"] in tonight.overrides)
				SShorde.set_override(tonight, params["key"], null)
				announce_act("reset [params["key"]] of [label]")
		if("announce")
			SShorde.tell_living(jointext(tonight.omens(), "\n"))
			announce_act("announced the omens of [label]")
		if("set_stage")
			if(SShorde.night && (params["stage"] in list(HORDE_BUILD, HORDE_PEAK, HORDE_RELAX)))
				tonight.enter_stage(params["stage"])
				tonight.next_group_at = world.time
				if(SShorde.spawning_paused_at)
					SShorde.spawning_paused_at = world.time
				announce_act("moved [label] to wave [tonight.wave], [tonight.stage]")
		else
			return FALSE
	return TRUE

/datum/horde_menu/proc/act_tuning(action, list/params)
	if(action != "tune" && action != "untune")
		return FALSE
	var/key = params["key"]
	var/list/tuning = horde_tuning()
	for(var/group in tuning)
		for(var/list/knob as anything in tuning[group])
			if(key && key != knob["key"])
				continue
			if(action == "untune")
				SShorde.vars[knob["key"]] = initial(SShorde.vars[knob["key"]])
				continue
			var/value = knob_value(knob, params["value"])
			if(key && !isnull(value))
				SShorde.vars[key] = value
	if(SShorde.upcoming)
		SShorde.compose_night(SShorde.upcoming)
	announce_act(action == "tune" ? "tuned [key] to [params["value"]]" : "reset [key || "every horde tuning value"]")
	return TRUE

/datum/horde_menu/proc/act_selection(action, list/params)
	switch(action)
		if("select")
			var/mob/living/marcher = resolve_marcher(params["ref"])
			if(!marcher)
				return TRUE
			if(params["add"] && selected[marcher])
				deselect(marcher)
				return TRUE
			if(!params["add"])
				clear_selection()
			select(marcher)
			focus = marcher
		if("select_many")
			clear_selection()
			for(var/reference in params["refs"])
				var/mob/living/marcher = resolve_marcher(reference)
				if(marcher)
					select(marcher)
					focus ||= marcher
		if("clear_selection")
			clear_selection()
		if("arm")
			var/mode = params["mode"]
			if(click_mode == mode)
				disarm()
			else if(mode == HORDE_CLICK_SPAWN ? valid_unit(spawn_path) : (mode in list(HORDE_CLICK_ORDER, HORDE_CLICK_PICK, HORDE_CLICK_ENLIST)))
				arm(mode)
		if("follow")
			ghost_to(resolve_marcher(params["ref"]) || resolve_player(params["ref"]))
		if("inspect")
			var/mob/living/subject = resolve_marcher(params["ref"]) || resolve_player(params["ref"])
			if(subject)
				viewer.debug_variables(subject)
		if("debug_tree")
			if(focus && check_rights_for(viewer, R_DEBUG))
				var/datum/behavior_tree_view/view = new(viewer)
				view.set_target(focus)
				view.ui_interact(viewer.mob)
		else
			return FALSE
	return TRUE

/datum/horde_menu/proc/act_orders(action, list/params)
	switch(action)
		if("pause_ai")
			SShorde.set_ai_paused(!SShorde.ai_paused)
			announce_act("[SShorde.ai_paused ? "paused" : "resumed"] the horde's AI")
		if("toggle_hold")
			hold_on_arrival = !hold_on_arrival
		if("order_spot")
			if(length(selected) && length(SShorde.objectives) && isnum(params["x"]) && isnum(params["y"]))
				var/z = (params["z"] in levels()) ? params["z"] : SShorde.objectives[1].z
				order_move(locate(clamp(round(params["x"]), 1, world.maxx), clamp(round(params["y"]), 1, world.maxy), z))
				disarm()
		if("map_view")
			map_z = (params["z"] in levels()) ? params["z"] : 0
			map_sent = 0
		if("order_player")
			var/mob/living/quarry = resolve_player(params["ref"])
			if(quarry)
				order_attack(quarry, subjects(params["scope"]))
		if("release")
			tell("Released [SShorde.release(subjects(params["scope"]))] from their orders.")
		if("rout")
			announce_act("routed [SShorde.route(subjects(params["scope"]))] horde mobs")
		if("recall")
			announce_act("rallied [SShorde.recall(subjects(params["scope"]))] fleeing horde mobs")
		if("freeze")
			for(var/mob/living/marcher as anything in selected)
				if(params["on"])
					marcher.ai_root?.pause(AI_PAUSE_ALONE)
				else
					marcher.ai_root?.unpause(AI_PAUSE_ALONE)
		else
			return FALSE
	return TRUE

/datum/horde_menu/proc/act_fates(action, list/params)
	switch(action)
		if("heal")
			for(var/mob/living/marcher as anything in selected)
				marcher.fully_heal(admin_revive = TRUE)
			announce_act("healed [length(selected)] horde mobs")
		if("slay")
			announce_act("slew [SShorde.slay(subjects(params["scope"]))] horde mobs")
		if("remove")
			var/list/doomed = subjects(params["scope"])
			for(var/mob/living/marcher as anything in doomed)
				if(!marcher.ckey)
					qdel(marcher)
			announce_act("removed [length(doomed)] horde mobs")
		if("bring")
			var/turf/spot = get_turf(viewer.mob)
			var/list/turf/places = spot ? SShorde.formation(spot, length(selected)) : null
			if(!length(places))
				return TRUE
			var/index = 0
			for(var/mob/living/marcher as anything in selected)
				marcher.forceMove(places[min(++index, length(places))])
			announce_act("brought [length(selected)] horde mobs to [AREACOORD(spot)]")
		else
			return FALSE
	return TRUE

/datum/horde_menu/proc/act_spawning(action, list/params)
	switch(action)
		if("pause_spawning")
			SShorde.set_spawning_paused(!SShorde.spawning_paused_at)
			announce_act("[SShorde.spawning_paused_at ? "paused" : "resumed"] horde spawning")
		if("toggle_near_spawns")
			SShorde.l4d_spawning = !SShorde.l4d_spawning
			announce_act("set the horde to spawn [SShorde.l4d_spawning ? "around players" : "at the forest's edge"]")
		if("send_group")
			var/sent = SShorde.send_group()
			if(sent)
				announce_act("sent a group of [sent] from the roster")
			else
				warn("No spawn ground was free. Try again.")
		if("set_spawn")
			var/path = text2path(params["path"])
			if(valid_unit(path))
				spawn_path = path
		if("set_spawn_amount")
			if(isnum(params["amount"]))
				spawn_amount = clamp(round(params["amount"]), 1, HORDE_SPAWN_LIMIT)
		if("spawn_edge")
			spawn_chosen(SShorde.pick_target(), FALSE)
		if("spawn_ambush")
			var/mob/living/prey = resolve_player(params["ref"])
			if(prey)
				spawn_chosen(prey, TRUE)
		else
			return FALSE
	return TRUE
