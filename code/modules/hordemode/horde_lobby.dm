/datum/horde_ballot
	var/datum/horde_theme/theme
	var/mutator
	var/list/datum/horde_theme/barred_themes = list()
	var/list/datum/horde_mutator/barred_mutators = list()
	var/nights
	var/provisions

/datum/horde_ballot/proc/blank()
	return !theme && !mutator && !length(barred_themes) && !length(barred_mutators) && isnull(nights) && !provisions

/datum/horde_lobby
	var/list/datum/horde_ballot/ballots = list()
	var/closed = FALSE
	var/datum/horde_theme/theme
	var/datum/horde_mutator/mutator
	var/list/mutator_ranking = list()
	var/nights = 0
	var/provisions = HORDE_PROVISIONS_FULL
	var/list/datum/horde_theme/barred_themes = list()
	var/list/datum/horde_mutator/barred_mutators = list()
	var/list/datum/horde_mutator/first_mutators
	var/datum/horde_theme/forced_theme
	var/forced_mutator
	var/forced_nights
	var/forced_provisions
	var/list/datum/horde_theme/forced_barred_themes = list()
	var/list/datum/horde_mutator/forced_barred_mutators = list()

/proc/horde_provision_levels()
	var/static/list/levels = list(HORDE_PROVISIONS_SPARSE, HORDE_PROVISIONS_MODERATE, HORDE_PROVISIONS_FULL)
	return levels

/proc/horde_ranking(list/votes)
	var/list/options = list()
	for(var/option in votes)
		options += option
	shuffle_inplace(options)
	var/list/ranked = list()
	for(var/option in options)
		var/spot = length(ranked) + 1
		for(var/place in 1 to length(ranked))
			if(votes[option] > votes[ranked[place]])
				spot = place
				break
		ranked.Insert(spot, option)
	return ranked

/datum/horde_lobby/proc/first_night_mutators()
	if(first_mutators)
		return first_mutators
	first_mutators = list()
	var/list/no_history = list()
	for(var/datum/horde_mutator/option as anything in SShorde.mutators)
		for(var/datum/horde_theme/candidate as anything in SShorde.themes)
			if(candidate.ready(no_history) && candidate.suits(option, SShorde.tier_cap_for(1), no_history))
				first_mutators += option
				break
	return first_mutators

/datum/horde_lobby/proc/ballot_for(ckey)
	if(closed || !ckey)
		return null
	var/datum/horde_ballot/ballot = ballots[ckey]
	if(!ballot)
		ballot = new
		ballots[ckey] = ballot
	return ballot

/datum/horde_lobby/proc/file_ballot(ckey)
	var/datum/horde_ballot/ballot = ballots[ckey]
	if(ballot?.blank())
		ballots -= ckey
	SStgui.update_uis(src)

/datum/horde_lobby/proc/first_night_theme(datum/horde_theme/choice)
	return (choice in SShorde.themes) && choice.ready(SShorde.history)

/datum/horde_lobby/proc/choose_theme(ckey, datum/horde_theme/choice)
	if(choice && !first_night_theme(choice))
		return FALSE
	var/datum/horde_ballot/ballot = ballot_for(ckey)
	if(!ballot)
		return FALSE
	ballot.theme = choice
	file_ballot(ckey)
	return TRUE

/datum/horde_lobby/proc/choose_mutator(ckey, choice)
	if(choice && choice != HORDE_NO_MUTATOR && !(choice in first_night_mutators()))
		return FALSE
	var/datum/horde_ballot/ballot = ballot_for(ckey)
	if(!ballot)
		return FALSE
	ballot.mutator = choice
	file_ballot(ckey)
	return TRUE

/datum/horde_lobby/proc/choose_nights(ckey, count)
	if(!isnull(count) && (!isnum(count) || count != round(count) || count < 0 || count > HORDE_MAX_QUIET_NIGHTS))
		return FALSE
	var/datum/horde_ballot/ballot = ballot_for(ckey)
	if(!ballot)
		return FALSE
	ballot.nights = isnull(count) ? null : "[count]"
	file_ballot(ckey)
	return TRUE

/datum/horde_lobby/proc/choose_provisions(ckey, level)
	if(level && !(level in horde_provision_levels()))
		return FALSE
	var/datum/horde_ballot/ballot = ballot_for(ckey)
	if(!ballot)
		return FALSE
	ballot.provisions = level
	file_ballot(ckey)
	return TRUE

/datum/horde_lobby/proc/bar_theme(ckey, datum/horde_theme/choice)
	if(!(choice in SShorde.themes))
		return FALSE
	var/datum/horde_ballot/ballot = ballot_for(ckey)
	if(!ballot)
		return FALSE
	if(choice in ballot.barred_themes)
		ballot.barred_themes -= choice
	else
		ballot.barred_themes += choice
	file_ballot(ckey)
	return TRUE

/datum/horde_lobby/proc/bar_mutator(ckey, datum/horde_mutator/choice)
	if(!(choice in SShorde.mutators))
		return FALSE
	var/datum/horde_ballot/ballot = ballot_for(ckey)
	if(!ballot)
		return FALSE
	if(choice in ballot.barred_mutators)
		ballot.barred_mutators -= choice
	else
		ballot.barred_mutators += choice
	file_ballot(ckey)
	return TRUE

/datum/horde_lobby/proc/counts(field)
	. = list()
	for(var/ckey in ballots)
		var/datum/horde_ballot/ballot = ballots[ckey]
		var/choice = ballot.vars[field]
		if(islist(choice))
			for(var/option in choice)
				.[option] += 1
		else if(!isnull(choice))
			.[choice] += 1

/datum/horde_lobby/proc/bars(list/options, field, keep_one, list/forced)
	. = list()
	var/cast = length(ballots)
	var/list/ticks = counts(field)
	var/fewest = INFINITY
	for(var/option in options)
		if(forced[option])
			.[option] = TRUE
			continue
		var/count = ticks[option] || 0
		fewest = min(fewest, count)
		if(count * 2 > cast)
			.[option] = TRUE
	if(!keep_one || length(.) < length(options))
		return
	for(var/option in options)
		if(!forced[option] && (ticks[option] || 0) == fewest)
			. -= option

/datum/horde_lobby/proc/theme_bars()
	. = bars(SShorde.themes, "barred_themes", TRUE, forced_barred_themes)
	if(forced_theme)
		. -= forced_theme

/datum/horde_lobby/proc/mutator_bars()
	. = bars(SShorde.mutators, "barred_mutators", FALSE, forced_barred_mutators)
	if(istype(forced_mutator, /datum/horde_mutator))
		. -= forced_mutator

/datum/horde_lobby/proc/tally()
	barred_themes = theme_bars()
	barred_mutators = mutator_bars()
	var/list/theme_votes = counts("theme")
	for(var/datum/horde_theme/barred as anything in barred_themes)
		theme_votes -= barred
	var/list/ranked = horde_ranking(theme_votes)
	theme = forced_theme || (length(ranked) ? ranked[1] : null)
	var/list/mutator_votes = counts("mutator")
	for(var/datum/horde_mutator/barred as anything in barred_mutators)
		mutator_votes -= barred
	mutator_ranking = forced_mutator ? list(forced_mutator) : horde_ranking(mutator_votes)
	ranked = horde_ranking(counts("nights"))
	nights = isnull(forced_nights) ? (length(ranked) ? text2num(ranked[1]) : 0) : forced_nights
	ranked = horde_ranking(counts("provisions"))
	provisions = forced_provisions || (length(ranked) ? ranked[1] : HORDE_PROVISIONS_FULL)

/datum/horde_lobby/proc/can_force(mob/user)
	return !closed && user?.client && check_rights_for(user.client, HORDE_MENU_RIGHTS)

/datum/horde_lobby/proc/force(field, choice)
	if(closed)
		return FALSE
	switch(field)
		if("theme")
			if(choice && !first_night_theme(choice))
				return FALSE
			forced_theme = choice
			if(choice)
				forced_barred_themes -= choice
		if("mutator")
			if(choice && choice != HORDE_NO_MUTATOR && !(choice in first_night_mutators()))
				return FALSE
			forced_mutator = choice
			if(choice)
				forced_barred_mutators -= choice
		if("bar_theme")
			if(!(choice in SShorde.themes))
				return FALSE
			if(forced_barred_themes[choice])
				forced_barred_themes -= choice
			else
				if(length(forced_barred_themes) >= length(SShorde.themes) - 1)
					return FALSE
				forced_barred_themes[choice] = TRUE
				if(forced_theme == choice)
					forced_theme = null
		if("bar_mutator")
			if(!(choice in SShorde.mutators))
				return FALSE
			if(forced_barred_mutators[choice])
				forced_barred_mutators -= choice
			else
				forced_barred_mutators[choice] = TRUE
				if(forced_mutator == choice)
					forced_mutator = null
		if("nights")
			if(!isnull(choice) && (!isnum(choice) || choice != round(choice) || choice < 0 || choice > HORDE_MAX_QUIET_NIGHTS))
				return FALSE
			forced_nights = choice
		if("provisions")
			if(choice && !(choice in horde_provision_levels()))
				return FALSE
			forced_provisions = choice
		else
			return FALSE
	SStgui.update_uis(src)
	return TRUE

/datum/horde_lobby/proc/pick_mutator(datum/horde_night/first)
	for(var/choice in mutator_ranking)
		if(choice == HORDE_NO_MUTATOR)
			return null
		var/datum/horde_mutator/option = choice
		if(first.suits(option))
			return option
	return null

/datum/horde_lobby/proc/names_of(list/datums)
	. = list()
	for(var/datum/horde_theme/named as anything in datums)
		. += named.name

/datum/horde_lobby/proc/can_vote(mob/user)
	return !closed && isnewplayer(user) && user.client && SSticker.current_state <= GAME_STATE_PREGAME

/datum/horde_lobby/ui_state(mob/user)
	return GLOB.always_state

/datum/horde_lobby/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "HordeLobby", "Horde Vote")
		ui.open()

/datum/horde_lobby/ui_static_data(mob/user)
	var/list/themes = list()
	for(var/datum/horde_theme/option as anything in SShorde.themes)
		themes += list(list("id" = "[option.type]", "name" = option.name, "first" = first_night_theme(option), "groups" = option.vote_groups()))
	var/list/first = first_night_mutators()
	var/list/mutators = list()
	for(var/datum/horde_mutator/option as anything in SShorde.mutators)
		var/list/needs = list()
		var/fits_all = TRUE
		if(option in first)
			for(var/datum/horde_theme/candidate as anything in SShorde.themes)
				if(!first_night_theme(candidate))
					continue
				if(candidate.suits(option, SShorde.tier_cap_for(1), SShorde.history))
					needs += candidate.name
				else
					fits_all = FALSE
		if(fits_all)
			needs.Cut()
		mutators += list(list("id" = "[option.type]", "name" = option.name, "first" = (option in first), "needs" = needs, "effects" = option.effects()))
	var/list/level_effects = list()
	for(var/level in horde_provision_levels())
		level_effects[level] = horde_provision_effects(level)
	return list(
		"themes" = themes,
		"mutators" = mutators,
		"no_mutator" = HORDE_NO_MUTATOR,
		"max_nights" = HORDE_MAX_QUIET_NIGHTS,
		"levels" = horde_provision_levels(),
		"level_effects" = level_effects,
	)

/datum/horde_lobby/ui_data(mob/user)
	var/datum/horde_ballot/mine = user.ckey ? ballots[user.ckey] : null
	var/list/theme_votes = counts("theme")
	var/list/theme_ticks = counts("barred_themes")
	var/list/themes_barred = closed ? barred_themes : theme_bars()
	var/list/themes = list()
	for(var/datum/horde_theme/option as anything in SShorde.themes)
		themes["[option.type]"] = list(
			"votes" = theme_votes[option] || 0,
			"bars" = theme_ticks[option] || 0,
			"barred" = !!themes_barred[option],
			"bar_mine" = !!(mine && (option in mine.barred_themes)),
			"bar_forced" = !!forced_barred_themes[option],
		)
	var/list/mutator_votes = counts("mutator")
	var/list/mutator_ticks = counts("barred_mutators")
	var/list/mutators_barred = closed ? barred_mutators : mutator_bars()
	var/list/mutators = list()
	for(var/datum/horde_mutator/option as anything in SShorde.mutators)
		mutators["[option.type]"] = list(
			"votes" = mutator_votes[option] || 0,
			"bars" = mutator_ticks[option] || 0,
			"barred" = !!mutators_barred[option],
			"bar_mine" = !!(mine && (option in mine.barred_mutators)),
			"bar_forced" = !!forced_barred_mutators[option],
		)
	var/datum/horde_mutator/mine_mutator = mine?.mutator
	var/datum/horde_mutator/forced_pick = forced_mutator
	var/list/night_votes = counts("nights")
	var/list/nights_tally = list()
	for(var/count in 0 to HORDE_MAX_QUIET_NIGHTS)
		nights_tally += night_votes["[count]"] || 0
	var/list/provision_votes = counts("provisions")
	var/list/provisions_tally = list()
	for(var/level in horde_provision_levels())
		provisions_tally[level] = provision_votes[level] || 0
	var/list/data = list(
		"closed" = closed,
		"can_vote" = can_vote(user),
		"starts_in" = round(SSticker.GetTimeLeft() / 10),
		"waiting" = SShorde.holds_start(),
		"can_force" = can_force(user),
		"forced" = list(
			"theme" = forced_theme ? "[forced_theme.type]" : null,
			"mutator" = istype(forced_pick) ? "[forced_pick.type]" : forced_mutator,
			"nights" = forced_nights,
			"provisions" = forced_provisions,
		),
		"ballots" = length(ballots),
		"theme_votes" = themes,
		"mutator_votes" = mutators,
		"no_mutator_votes" = mutator_votes[HORDE_NO_MUTATOR] || 0,
		"night_votes" = nights_tally,
		"provision_votes" = provisions_tally,
		"mine" = list(
			"theme" = mine?.theme ? "[mine.theme.type]" : null,
			"mutator" = istype(mine_mutator, /datum/horde_mutator) ? "[mine_mutator.type]" : mine?.mutator,
			"nights" = mine?.nights ? text2num(mine.nights) : null,
			"provisions" = mine?.provisions,
		),
	)
	if(closed)
		data["outcome"] = list(
			"theme" = theme?.name,
			"mutator" = length(mutator_ranking) ? (mutator ? mutator.name : "None") : null,
			"nights" = nights,
			"provisions" = provisions,
			"barred_themes" = names_of(barred_themes),
			"barred_mutators" = names_of(barred_mutators),
		)
	return data

/datum/horde_lobby/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	var/mob/user = ui.user
	var/id = params["id"]
	if(action == "force")
		if(!can_force(user))
			return FALSE
		var/field = params["field"]
		var/choice
		switch(field)
			if("theme", "bar_theme")
				choice = theme_by_id(id)
			if("mutator", "bar_mutator")
				choice = id == HORDE_NO_MUTATOR ? HORDE_NO_MUTATOR : mutator_by_id(id)
			if("nights")
				choice = params["count"]
			if("provisions")
				choice = params["level"]
		if((id && !choice) || !force(field, choice))
			return FALSE
		var/datum/horde_theme/named = choice
		var/shown = isnull(choice) ? "nothing" : (isdatum(choice) ? named.name : "[choice]")
		log_admin("[key_name(user)] forced the horde vote: [field] [shown].")
		message_admins("[key_name_admin(user)] forced the horde vote: [field] [shown].")
		return TRUE
	if(!can_vote(user))
		return FALSE
	var/ckey = user.ckey
	switch(action)
		if("theme")
			var/datum/horde_theme/choice = theme_by_id(id)
			if(id && !choice)
				return FALSE
			return choose_theme(ckey, choice)
		if("mutator")
			var/choice = id == HORDE_NO_MUTATOR ? HORDE_NO_MUTATOR : mutator_by_id(id)
			if(id && !choice)
				return FALSE
			return choose_mutator(ckey, choice)
		if("bar_theme")
			return bar_theme(ckey, theme_by_id(id))
		if("bar_mutator")
			return bar_mutator(ckey, mutator_by_id(id))
		if("nights")
			return choose_nights(ckey, params["count"])
		if("provisions")
			return choose_provisions(ckey, params["level"])
	return FALSE

/datum/horde_lobby/proc/theme_by_id(id)
	for(var/datum/horde_theme/option as anything in SShorde.themes)
		if("[option.type]" == id)
			return option

/datum/horde_lobby/proc/mutator_by_id(id)
	for(var/datum/horde_mutator/option as anything in SShorde.mutators)
		if("[option.type]" == id)
			return option

/datum/controller/subsystem/horde/proc/greet_lobby(mob/dead/new_player/player)
	if(lobby && player?.client && SSticker.current_state == GAME_STATE_PREGAME)
		lobby.ui_interact(player)

/datum/controller/subsystem/horde/proc/open_lobby()
	if(!lobby)
		return
	SSticker.start_at = world.time + lobby_wait
	SSticker.timeLeft = null
	for(var/mob/dead/new_player/player in GLOB.new_player_list)
		greet_lobby(player)

/datum/controller/subsystem/horde/proc/holds_start()
	return lobby && !lobby.closed && !SSticker.start_immediately && !SSticker.totalPlayersReady

/datum/controller/subsystem/horde/proc/show_lobby(mob/user)
	lobby?.ui_interact(user)

/datum/controller/subsystem/horde/proc/suit_theme(datum/horde_night/first, datum/horde_mutator/wanted)
	if(!istype(wanted) || first.suits(wanted))
		return
	var/list/choices = list()
	var/tier_cap = tier_cap_for(first.number)
	for(var/datum/horde_theme/theme as anything in themes)
		if(!barred_themes[theme] && theme.ready(history) && fits_tier(theme.all_units(), tier_cap) && theme.suits(wanted, tier_cap, history))
			choices[theme] = theme.weight
	if(length(choices))
		retheme(first, pickweight(choices))

/datum/controller/subsystem/horde/proc/close_lobby()
	if(!lobby || lobby.closed)
		return
	lobby.closed = TRUE
	lobby.tally()
	barred_themes = lobby.barred_themes.Copy()
	barred_mutators = lobby.barred_mutators.Copy()
	quiet_nights = lobby.nights
	var/datum/horde_night/first = forecast()
	if(barred_themes[first.theme] || (first.mutator && barred_mutators[first.mutator]))
		reroll_night(first)
	if(lobby.theme && first.theme != lobby.theme)
		retheme(first, lobby.theme)
	if(length(lobby.mutator_ranking))
		if(!lobby.theme)
			suit_theme(first, lobby.mutator_ranking[1])
		lobby.mutator = istype(lobby.forced_mutator, /datum/horde_mutator) ? lobby.forced_mutator : lobby.pick_mutator(first)
		set_mutator(first, lobby.mutator)
	ration_lodge(lobby.provisions)
	log_game("Horde lobby: [length(lobby.ballots)] ballots, night [first.number] [first.theme.name][first.mutator ? " / [first.mutator.name]" : ""], [quiet_nights] quiet nights, [lobby.provisions] provisions, barred [jointext(lobby.names_of(barred_themes) + lobby.names_of(barred_mutators), ", ") || "nothing"]")
	SStgui.update_uis(lobby)
