/mob/living/var/datum/terrain_chart/memory/terrain_memory

/mob/living/proc/watch_cartography()
	RegisterSignal(src, list(SIGNAL_ADDTRAIT(TRAIT_CARTOGRAPHER), SIGNAL_REMOVETRAIT(TRAIT_CARTOGRAPHER)), PROC_REF(on_cartographer_change), override = TRUE)
	update_cartography()

/mob/living/proc/on_cartographer_change(datum/source)
	SIGNAL_HANDLER
	update_cartography()

/mob/living/proc/update_cartography()
	if(HAS_TRAIT(src, TRAIT_CARTOGRAPHER))
		if(!terrain_memory)
			terrain_memory = new(src)
		START_PROCESSING(SSfastprocess, terrain_memory)
		add_verb(src, /mob/living/proc/recall_map)
	else if(terrain_memory)
		STOP_PROCESSING(SSfastprocess, terrain_memory)
		SStgui.close_uis(terrain_memory)
		remove_verb(src, /mob/living/proc/recall_map)

/mob/living/proc/recall_map()
	set name = "Recall Map"
	set category = "IC.Memory"
	set desc = "Picture the land you have seen."

	if(stat != CONSCIOUS || !terrain_memory || !HAS_TRAIT(src, TRAIT_CARTOGRAPHER))
		return
	terrain_memory.survey()
	terrain_memory.ui_interact(src)

/datum/terrain_chart/memory
	title = "remembered map"
	var/mob/living/thinker
	var/turf/last_turf
	var/seen_view
	var/view_width = 0
	var/view_height = 0
	var/update_due = FALSE
	var/next_update = 0

/datum/terrain_chart/memory/New(mob/living/new_thinker)
	thinker = new_thinker

/datum/terrain_chart/memory/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	thinker = null
	last_turf = null
	return ..()

/datum/terrain_chart/memory/reader_turf(mob/user)
	return get_turf(thinker)

/datum/terrain_chart/memory/ui_status(mob/user, datum/ui_state/state)
	if(user != thinker || !user.client || user.stat != CONSCIOUS)
		return UI_CLOSE
	return UI_INTERACTIVE

/datum/terrain_chart/memory/process()
	if(survey())
		update_due = TRUE
	if(update_due && shown_z && world.time >= next_update)
		update_due = FALSE
		next_update = world.time + 0.4 SECONDS
		SStgui.update_uis(src)

/datum/terrain_chart/memory/proc/survey()
	var/client/viewer = thinker.client
	if(!viewer || thinker.stat != CONSCIOUS || thinker.eyesclosed || is_blind(thinker) || !ready_chart())
		return FALSE
	var/turf/eye = get_turf(viewer.eye)
	if(!eye)
		return FALSE
	if(seen_view != viewer.view)
		seen_view = viewer.view
		var/list/extent = getviewsize(seen_view)
		view_width = extent[1]
		view_height = extent[2]
	var/west = eye.x + round(viewer.pixel_x / world.icon_size, 1) - round((view_width - 1) / 2)
	var/south = eye.y + round(viewer.pixel_y / world.icon_size, 1) - round((view_height - 1) / 2)
	. = SSnav.chart_survey(chart, eye, west, south, west + view_width - 1, south + view_height - 1)
	var/turf/here = get_turf(thinker)
	if(here != last_turf)
		last_turf = here
		return TRUE
