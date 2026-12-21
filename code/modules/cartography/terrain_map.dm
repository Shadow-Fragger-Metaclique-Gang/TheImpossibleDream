/obj/item/terrain_map
	name = "hand-drawn map"
	desc = "A sheet of parchment for charting the land."
	icon = 'icons/roguetown/items/books.dmi'
	icon_state = "hunt_map"
	w_class = WEIGHT_CLASS_TINY
	throwforce = 0
	resistance_flags = FLAMMABLE
	drop_sound = 'sound/foley/dropsound/paper_drop.ogg'
	var/chart = 0
	var/list/levels
	var/shown_z = 0
	var/shown_stamp = 0
	var/list/picked
	var/turf/drawn_from
	var/seen_view
	var/view_width = 0
	var/view_height = 0
	var/update_due = FALSE
	var/next_update = 0

/obj/item/terrain_map/Initialize(mapload)
	. = ..()
	START_PROCESSING(SSfastprocess, src)

/obj/item/terrain_map/get_mechanics_examine(mob/user)
	. = ..()
	. += span_info("Use the map in your hand to read it. While a Cartographer carries it, it shows their position and records the land they see.")
	. += span_info("To copy another map, hold this one in one hand and a feather or thorn in the other, then left-click the other map.")

/obj/item/terrain_map/Destroy()
	STOP_PROCESSING(SSfastprocess, src)
	if(chart)
		SSnav.chart_drop(chart)
		chart = 0
	drawn_from = null
	return ..()

/obj/item/terrain_map/dropped(mob/user, silent = FALSE)
	. = ..()
	SStgui.close_uis(src)

/obj/item/terrain_map/process()
	var/mob/living/holder = carrier()
	if(!holder)
		return
	if(survey(holder))
		update_due = TRUE
	if(update_due && shown_z && world.time >= next_update)
		update_due = FALSE
		next_update = world.time + 0.4 SECONDS
		SStgui.update_uis(src)

/obj/item/terrain_map/proc/carrier()
	var/atom/holder = loc
	while(holder && !isturf(holder))
		if(isliving(holder))
			return holder
		holder = holder.loc

/obj/item/terrain_map/proc/ready_chart()
	if(!chart)
		chart = SSnav.chart_new()
	return chart

/obj/item/terrain_map/proc/survey(mob/living/holder)
	var/client/viewer = holder.client
	if(!viewer || !HAS_TRAIT(holder, TRAIT_CARTOGRAPHER) || holder.stat != CONSCIOUS || holder.eyesclosed || is_blind(holder) || !ready_chart())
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
	var/turf/here = get_turf(holder)
	if(here != drawn_from)
		drawn_from = here
		return TRUE

/obj/item/terrain_map/attack_self(mob/user)
	. = ..()
	if(is_blind(user))
		to_chat(user, span_warning("I can't see the map."))
		return
	if(isliving(user))
		survey(user)
	ui_interact(user)

/obj/item/terrain_map/proc/is_quill(obj/item/tool)
	return istype(tool, /obj/item/natural/feather) || istype(tool, /obj/item/natural/thorn)

/obj/item/terrain_map/attackby(obj/item/tool, mob/living/user, params)
	var/obj/item/other = user.get_inactive_held_item()
	var/obj/item/terrain_map/copy = tool
	var/obj/item/quill = other
	if(is_quill(tool))
		copy = other
		quill = tool
	if(!istype(copy))
		return ..()
	if(copy == src)
		to_chat(user, span_warning("I need another map to copy from."))
		return TRUE
	if(!is_quill(quill))
		to_chat(user, span_warning("I need a feather or thorn in my other hand to copy the map."))
		return TRUE
	if(is_blind(user))
		to_chat(user, span_warning("I can't see the map."))
		return TRUE
	copy.copy_from(src, user)
	return TRUE

/obj/item/terrain_map/proc/copy_from(obj/item/terrain_map/source, mob/user)
	if(!source.chart || !ready_chart() || !SSnav.chart_copy(chart, source.chart))
		to_chat(user, span_notice("There is nothing new to copy from [source]."))
		return
	to_chat(user, span_notice("I copy [source] onto my map."))
	update_due = TRUE

/obj/item/terrain_map/proc/surface_turf()
	return length(SShorde.objectives) ? SShorde.objectives[1] : get_turf(src)

/obj/item/terrain_map/ui_state(mob/user)
	return GLOB.hands_state

/obj/item/terrain_map/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		var/turf/start = HAS_TRAIT(user, TRAIT_CARTOGRAPHER) ? get_turf(user) : surface_turf()
		shown_z = start?.z
		shown_stamp = 0
		picked = null
		ui = new(user, src, "TerrainMap", name)
		ui.set_autoupdate(FALSE)
		ui.open()

/obj/item/terrain_map/ui_close(mob/user)
	. = ..()
	shown_z = 0
	picked = null

/obj/item/terrain_map/ui_static_data(mob/user)
	return list("world_size" = list(world.maxx, world.maxy))

/obj/item/terrain_map/ui_data(mob/user)
	var/list/data = list()
	var/turf/here = get_turf(user)
	var/cartographer = HAS_TRAIT(user, TRAIT_CARTOGRAPHER)
	if(here && !(here.z in levels))
		levels = stacked_levels(here)
	data["levels"] = levels
	data["here"] = here && cartographer ? list(here.x, here.y, here.z) : null
	data["shown_z"] = shown_z
	data["sight"] = cartographer && chart && shown_z ? SSnav.chart_sight(chart, shown_z) : null
	data["picked"] = picked ? list("x" = picked[1], "y" = picked[2], "z" = picked[3], "name" = format_text(SSnav.chart_name(chart, picked[1], picked[2], picked[3]))) : null
	var/list/drawn = chart && shown_z ? SSnav.map_delta(shown_z, shown_stamp, chart) : null
	if(drawn)
		shown_stamp = drawn["stamp"]
		data["chart"] = drawn
	return data

/obj/item/terrain_map/ui_act(action, list/params)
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

/obj/item/terrain_map/topographic
	name = "topographic map"
	desc = "A surveyor's map of the surrounding land. Nothing underground is marked."

/obj/item/terrain_map/topographic/Initialize(mapload)
	. = ..()
	SSticker.OnRoundstart(CALLBACK(src, PROC_REF(await_terrain)))

/obj/item/terrain_map/topographic/proc/await_terrain()
	SSnav.when_loaded(CALLBACK(src, PROC_REF(draw_surface)))

/obj/item/terrain_map/topographic/proc/draw_surface()
	if(QDELETED(src) || !ready_chart())
		return
	var/turf/level = surface_turf()
	while(level)
		SSnav.chart_reveal(chart, level.z)
		level = get_step_multiz(level, UP)
