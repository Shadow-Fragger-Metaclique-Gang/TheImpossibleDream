/datum/admins/var/datum/horde_menu/horde_menu

/client/proc/add_horde_verbs()
	if(SShorde?.enabled && check_rights_for(src, HORDE_MENU_RIGHTS))
		add_verb(src, /client/proc/horde_menu)
		add_verb(src, /client/proc/horde_vote)

/client/proc/horde_vote()
	set name = "Horde Vote"
	set category = "Debug"
	set desc = "Open the horde lobby vote."

	if(!check_rights(HORDE_MENU_RIGHTS))
		return
	SShorde.show_lobby(mob)

/client/proc/horde_menu()
	set name = "Horde Menu"
	set category = "Debug"
	set desc = "Watch, command and tune the horde."

	if(!check_rights(HORDE_MENU_RIGHTS))
		return
	if(!SShorde.enabled)
		to_chat(src, span_warning("Horde mode is not active."))
		return
	if(!holder.horde_menu)
		holder.horde_menu = new /datum/horde_menu(src)
	holder.horde_menu.viewer = src
	holder.horde_menu.ui_interact(mob)
	SSblackbox.record_feedback("tally", "admin_verb", 1, "Horde Menu")

/datum/horde_menu
	var/client/viewer
	var/list/mob/living/selected = list()
	var/mob/living/focus
	var/click_mode
	var/datum/former_intercept
	var/hold_on_arrival = TRUE
	var/spawn_path
	var/spawn_amount = 1
	var/map_z = 0
	var/map_sent = 0
	var/list/map_levels

/datum/horde_menu/New(client/new_viewer)
	viewer = new_viewer

/datum/horde_menu/Destroy()
	disarm()
	clear_selection()
	viewer = null
	return ..()

/datum/horde_menu/ui_state(mob/user)
	return ADMIN_STATE(HORDE_MENU_RIGHTS)

/datum/horde_menu/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "HordeMenu", "Horde Menu")
		ui.open()

/datum/horde_menu/ui_close(mob/user)
	. = ..()
	disarm()
	clear_selection()
	map_z = 0

/datum/horde_menu/proc/levels()
	if(map_levels)
		return map_levels
	map_levels = list()
	var/turf/ground = length(SShorde.objectives) ? SShorde.objectives[1] : locate(1, 1, 1)
	for(var/turf/lower = ground; lower; lower = get_step_multiz(lower, DOWN))
		map_levels.Insert(1, lower.z)
	for(var/turf/upper = get_step_multiz(ground, UP); upper; upper = get_step_multiz(upper, UP))
		map_levels += upper.z
	return map_levels

/datum/horde_menu/proc/chart_data()
	if(!map_z)
		return null
	var/stamp = SSnav.map_stamp(map_z)
	if(!stamp || stamp == map_sent)
		return null
	var/changes = SSnav.map_changes(map_z, map_sent)
	var/cells = changes ? null : SSnav.map_picture(map_z)
	if(!changes && !cells)
		return null
	. = list("z" = map_z, "stamp" = stamp, "since" = map_sent, "changes" = changes, "cells" = cells)
	map_sent = stamp

/datum/horde_menu/proc/announce_act(text, loud = TRUE)
	log_admin("[key_name(viewer)] [text] (horde menu)")
	if(loud)
		message_admins("[key_name_admin(viewer)] [text] (horde menu)")

/datum/horde_menu/proc/tell(text)
	to_chat(viewer, span_notice(text))

/datum/horde_menu/proc/warn(text)
	to_chat(viewer, span_warning(text))

/datum/horde_menu/proc/select(mob/living/marcher)
	if(selected[marcher])
		return
	var/image/mark = image(null, marcher)
	mark.plane = ABOVE_LIGHTING_PLANE
	mark.maptext = "<span style='font-size:9pt;color:#ff9b3d;-dm-text-outline:1px black;text-align:center'>&#9660;</span>"
	mark.maptext_width = 32
	mark.maptext_height = 16
	mark.maptext_y = 32
	mark.appearance_flags = RESET_COLOR|RESET_TRANSFORM|RESET_ALPHA
	mark.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	selected[marcher] = mark
	if(viewer)
		viewer.images += mark
	RegisterSignal(marcher, COMSIG_PARENT_QDELETING, PROC_REF(deselect))

/datum/horde_menu/proc/deselect(mob/living/marcher)
	SIGNAL_HANDLER
	if(!selected[marcher])
		return
	if(viewer)
		viewer.images -= selected[marcher]
	selected -= marcher
	UnregisterSignal(marcher, COMSIG_PARENT_QDELETING)
	if(focus == marcher)
		focus = length(selected) ? selected[length(selected)] : null

/datum/horde_menu/proc/clear_selection()
	for(var/mob/living/marcher as anything in selected.Copy())
		deselect(marcher)

/datum/horde_menu/proc/arm(new_mode)
	if(!viewer)
		return
	if(viewer.click_intercept != src)
		former_intercept = viewer.click_intercept
		viewer.click_intercept = src
	click_mode = new_mode
	viewer.mouse_pointer_icon = 'icons/effects/supplypod_target.dmi'

/datum/horde_menu/proc/disarm()
	click_mode = null
	if(viewer?.click_intercept == src)
		viewer.click_intercept = QDELETED(former_intercept) ? null : former_intercept
		viewer.mouse_pointer_icon = null
		viewer.mob?.update_mouse_pointer()
	former_intercept = null

/datum/horde_menu/proc/InterceptClickOn(mob/user, params, atom/clicked)
	if(!check_rights_for(user.client, HORDE_MENU_RIGHTS))
		disarm()
		return FALSE
	var/list/modifiers = params2list(params)
	if(modifiers["right"])
		disarm()
		SStgui.update_uis(src)
		return TRUE
	if(!modifiers["left"] || istype(clicked, /atom/movable/screen))
		return FALSE
	switch(click_mode)
		if(HORDE_CLICK_ORDER)
			order_at(clicked)
		if(HORDE_CLICK_SPAWN)
			spawn_at(get_turf(clicked))
		if(HORDE_CLICK_PICK)
			pick_at(clicked)
		if(HORDE_CLICK_ENLIST)
			enlist_at(clicked)
	if(!modifiers["shift"])
		disarm()
	SStgui.update_uis(src)
	return TRUE

/datum/horde_menu/proc/mark_spot(turf/spot, colour)
	if(!viewer)
		return
	var/image/mark = image(null, spot)
	mark.plane = ABOVE_LIGHTING_PLANE
	mark.maptext = "<span style='font-size:14pt;color:[colour];-dm-text-outline:1px black;text-align:center;vertical-align:middle'>&#10010;</span>"
	mark.maptext_width = 32
	mark.maptext_height = 32
	mark.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	flick_overlay(mark, list(viewer), 1.5 SECONDS)

/datum/horde_menu/proc/living_under(atom/clicked)
	if(isliving(clicked))
		return clicked
	return locate(/mob/living) in get_turf(clicked)

/datum/horde_menu/proc/order_at(atom/clicked)
	if(!length(selected))
		warn("Nobody is selected.")
		return
	var/mob/living/quarry = clicked
	if(isliving(quarry) && quarry.stat != DEAD && !(selected[quarry] && length(selected) == 1))
		order_attack(quarry)
		return
	order_move(get_turf(clicked))

/datum/horde_menu/proc/order_move(turf/destination)
	if(!destination)
		return
	var/sent = SShorde.command_move(selected, destination, viewer?.ckey, hold_on_arrival)
	if(!sent)
		warn("Nobody can be sent there.")
		return
	mark_spot(destination, "#5fd35f")
	tell("Sent [sent] to [AREACOORD(destination)].")
	announce_act("ordered [sent] horde mobs to [AREACOORD(destination)]", FALSE)

/datum/horde_menu/proc/order_attack(mob/living/quarry, list/mob/living/hunters = selected)
	var/sent = SShorde.command_attack(hunters, quarry, viewer?.ckey)
	if(!sent)
		warn("Nobody can attack [quarry].")
		return
	mark_spot(get_turf(quarry), "#ff5040")
	tell("Set [sent] on [quarry].")
	announce_act("ordered [sent] horde mobs to attack [key_name(quarry)]", !!quarry.ckey)

/datum/horde_menu/proc/spawn_at(turf/spot)
	if(!valid_unit(spawn_path) || !spot)
		return
	var/list/turf/places = SShorde.formation(spot, spawn_amount)
	if(!length(places))
		warn("There is no open ground there.")
		return
	for(var/i in 1 to spawn_amount)
		SShorde.muster(new spawn_path(places[min(i, length(places))]))
	announce_act("spawned [spawn_amount] [spawn_path] at [AREACOORD(spot)]")

/datum/horde_menu/proc/pick_at(atom/clicked)
	var/mob/living/found = living_under(clicked)
	if(!SShorde.march_of(found))
		warn("That is not a horde mob.")
		return
	clear_selection()
	select(found)
	focus = found

/datum/horde_menu/proc/enlist_at(atom/clicked)
	var/mob/living/found = living_under(clicked)
	if(!found || found.stat == DEAD || found.ckey || !found.has_ai_brain())
		warn("Only living mobs with AI can join the horde.")
		return
	if(SShorde.march_of(found))
		warn("[found] already marches with the horde.")
		return
	SShorde.muster(found)
	announce_act("enlisted [found] ([found.type]) into the horde at [AREACOORD(found)]")

/datum/horde_menu/proc/spawn_chosen(mob/living/target, ambush)
	if(!valid_unit(spawn_path))
		warn("Pick a unit first.")
		return
	var/list/members = list()
	for(var/i in 1 to spawn_amount)
		members += spawn_path
	if(!SShorde.spawn_group(members, target, null, ambush))
		warn("No hidden spawn ground was free. Try again.")
		return
	announce_act("spawned [spawn_amount] [spawn_path] [ambush ? "around [key_name(target)]" : "for the march"]")

/datum/horde_menu/proc/valid_unit(path)
	return path && (path in unit_costs())

/datum/horde_menu/proc/unit_costs()
	var/static/list/costs
	if(costs)
		return costs
	costs = list()
	for(var/datum/horde_theme/theme as anything in SShorde.themes)
		for(var/unit in theme.all_units())
			costs[unit] = SShorde.unit_cost(unit)
	for(var/datum/horde_mutator/mutator as anything in SShorde.mutators)
		for(var/unit in mutator.units)
			costs[unit] = SShorde.unit_cost(unit)
	return costs

/datum/horde_menu/proc/unit_label(path)
	var/static/list/labels = list()
	if(labels[path])
		return labels[path]
	var/static/list/filler = list("", "mob", "living", "carbon", "human", "species", "northern", "npc", "ambush", "simple_animal", "hostile", "retaliate", "rogue", "dark")
	var/list/words = list()
	for(var/word in splittext("[path]", "/"))
		if(!(word in filler))
			words += word
	labels[path] = replacetext(jointext(words, " "), "_", " ")
	return labels[path]

/datum/horde_menu/proc/resolve_marcher(reference)
	var/mob/living/marcher = locate(reference)
	return istype(marcher) && SShorde.march_of(marcher) ? marcher : null

/datum/horde_menu/proc/resolve_player(reference)
	var/mob/living/player = locate(reference)
	return istype(player) && (player in GLOB.player_list) ? player : null

/datum/horde_menu/proc/subjects(scope)
	if(scope != "all")
		return selected.Copy()
	. = list()
	for(var/datum/horde_march/march as anything in SShorde.marches)
		if(!QDELETED(march.marcher) && march.marcher.stat != DEAD)
			. += march.marcher

/datum/horde_menu/proc/ghost_to(atom/movable/target)
	if(!viewer || QDELETED(target))
		return
	if(!isobserver(viewer.mob))
		viewer.admin_ghost()
	var/mob/dead/observer/ghost = viewer.mob
	if(istype(ghost))
		ghost.ManualFollow(target)
