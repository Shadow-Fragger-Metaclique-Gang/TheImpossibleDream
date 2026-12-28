/datum/terrain_chart
	var/title = "map"
	var/chart = 0
	var/list/levels
	var/shown_z = 0
	var/shown_stamp = 0
	var/list/picked

/datum/terrain_chart/Destroy()
	SStgui.close_uis(src)
	if(chart)
		SSnav.chart_drop(chart)
		chart = 0
	return ..()

/datum/terrain_chart/proc/ready_chart()
	if(!chart)
		chart = SSnav.chart_new()
	return chart

/datum/terrain_chart/proc/copy_from(datum/terrain_chart/source)
	if(!source?.chart || !ready_chart() || !SSnav.chart_copy(chart, source.chart))
		return FALSE
	SStgui.update_uis(src)
	return TRUE

/datum/terrain_chart/proc/reader_turf(mob/user)
	return null

/datum/terrain_chart/proc/surface_turf(mob/user)
	return length(SShorde.objectives) ? SShorde.objectives[1] : get_turf(user)

/datum/terrain_chart/ui_state(mob/user)
	return GLOB.always_state

/datum/terrain_chart/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		var/turf/start = reader_turf(user) || surface_turf(user)
		shown_z = start?.z
		shown_stamp = 0
		picked = null
		ui = new(user, src, "TerrainMap", title)
		ui.set_autoupdate(FALSE)
		ui.open()

/datum/terrain_chart/ui_close(mob/user)
	. = ..()
	shown_z = 0
	picked = null

/datum/terrain_chart/ui_static_data(mob/user)
	return list("world_size" = list(world.maxx, world.maxy))

/datum/terrain_chart/ui_data(mob/user)
	var/list/data = list()
	var/turf/here = reader_turf(user)
	var/turf/start = here || surface_turf(user)
	if(start && !(start.z in levels))
		levels = stacked_levels(start)
	data["levels"] = levels
	data["here"] = here ? list(here.x, here.y, here.z) : null
	data["shown_z"] = shown_z
	data["sight"] = here && chart && shown_z ? SSnav.chart_sight(chart, shown_z) : null
	data["picked"] = picked ? list("x" = picked[1], "y" = picked[2], "z" = picked[3], "name" = format_text(SSnav.chart_name(chart, picked[1], picked[2], picked[3]))) : null
	var/list/drawn = chart && shown_z ? SSnav.map_delta(shown_z, shown_stamp, chart) : null
	if(drawn)
		shown_stamp = drawn["stamp"]
		data["chart"] = drawn
	return data

/datum/terrain_chart/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	switch(action)
		if("view")
			if(!(params["z"] in levels))
				return
			shown_z = params["z"]
			shown_stamp = 0
			return TRUE
		if("pick")
			picked = null
			var/x = params["x"]
			var/y = params["y"]
			var/z = params["z"]
			if(chart && isnum(x) && isnum(y) && (z in levels))
				picked = list(clamp(round(x), 1, world.maxx), clamp(round(y), 1, world.maxy), z)
			return TRUE

/datum/terrain_chart/sheet
	var/obj/item/terrain_map/paper

/datum/terrain_chart/sheet/New(obj/item/terrain_map/new_paper)
	paper = new_paper
	title = paper.name

/datum/terrain_chart/sheet/Destroy()
	paper = null
	return ..()

/datum/terrain_chart/sheet/ui_status(mob/user, datum/ui_state/state)
	if(!user.client || user.stat != CONSCIOUS || is_blind(user) || !user.is_holding(paper))
		return UI_CLOSE
	return UI_INTERACTIVE
