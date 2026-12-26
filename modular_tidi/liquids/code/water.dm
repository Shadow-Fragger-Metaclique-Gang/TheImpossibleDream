/datum/controller/subsystem/liquid
	var/list/wet_ground = list()
	var/next_wetness = 0
	var/drying_cursor = 0
	var/drying_began = 0
	var/drying_share = 0

/datum/controller/subsystem/liquid/proc/dry_ground()
	if(drying_cursor <= 0)
		drying_cursor = length(wet_ground)
		drying_began = world.time
		drying_share = max(LIQUID_WETNESS_SHARE, CEILING(drying_cursor / LIQUID_WETNESS_FIRES, 1))
	drying_cursor = min(drying_cursor, length(wet_ground))
	var/left = drying_share
	while(drying_cursor > 0 && left-- > 0)
		var/turf/open/T = wet_ground[drying_cursor]
		if(!istype(T) || T.dry_out())
			wet_ground.Cut(drying_cursor, drying_cursor + 1)
		drying_cursor--
		if(MC_TICK_CHECK)
			return
	if(drying_cursor > 0)
		return
	next_wetness = max(world.time, drying_began + LIQUID_WETNESS_INTERVAL)

/turf/open/proc/dry_out()
	wetness = max(wetness - LIQUID_WETNESS_DRY_STEP, 0)
	update_water()
	return wetness <= 0

/turf/proc/swimmable_depth()
	if(!LIQUID_REACHES(src, MIN_FLUID_VOLUME))
		return 0
	var/swimmable = 0
	var/list/amounts = liquid_amounts()
	for(var/path in amounts)
		var/datum/liquid/fluid = GLOB.liquid_types[path]
		if(fluid?.swimmable)
			swimmable += amounts[path]
	return swimmable

/turf/proc/water_tier()
	if(isopenspace(src))
		var/turf/bed = liquid_bed_below()
		return bed?.water_tier() >= 3 ? 3 : 0
	var/depth = swimmable_depth()
	return depth < LIQUID_WADE_DEPTH ? 0 : LIQUID_TIER_FOR(depth)

/turf/open/water
	var/basin_liquid
	var/drawn_tier

/turf/open/water/water_tier()
	return drawn_tier

/turf/proc/draws_water_sheet()
	return FALSE

/turf/open/water/draws_water_sheet()
	return isnull(drawn_tier) || drawn_tier > 0

/turf/open/water/Initialize(mapload)
	drawn_tier = LIQUID_TIER_FOR(water_depth)
	. = ..()
	var/liquid = basin_liquid || GLOB.liquid_by_reagent[water_reagent] || WATER
	set_liquid_basin(liquid, water_depth)

/obj/effect/overlay/water
	vis_flags = VIS_INHERIT_PLANE

/turf
	var/list/bank_edge_dirs

/turf/proc/set_bank_edge(direction, edge_icon, edge_state, edge_layer)
	return

/turf/proc/clear_bank_edge(direction)
	return

/turf/open/water
	var/list/bank_edges

/turf/open/water/set_bank_edge(direction, edge_icon, edge_state, edge_layer)
	clear_bank_edge(direction)
	var/image/edge = image(icon = edge_icon, icon_state = edge_state, layer = edge_layer)
	edge.appearance_flags = RESET_COLOR
	LAZYSET(bank_edges, "[direction]", edge)
	var/obj/effect/overlay/water/holder = water_top_overlay || water_overlay
	holder?.add_overlay(edge)

/turf/open/water/clear_bank_edge(direction)
	var/image/edge = LAZYACCESS(bank_edges, "[direction]")
	if(!edge)
		return
	LAZYREMOVE(bank_edges, "[direction]")
	var/obj/effect/overlay/water/holder = water_top_overlay || water_overlay
	holder?.cut_overlay(edge)

/turf/open/water/proc/copy_edges_to_overlays()
	water_overlay?.cut_overlays(TRUE)
	water_top_overlay?.cut_overlays(TRUE)
	if(!water_overlay)
		return
	var/list/edges = list()
	for(var/image/edge as anything in neighborlay_list)
		var/image/blended = image(water_overlay.icon, edge.icon_state)
		blended.alpha = LIQUID_TRIM_ALPHA
		blended.layer = LIQUID_TRIM_LAYER
		blended.appearance_flags = RESET_COLOR
		edges += blended
	for(var/direction in bank_edges)
		var/turf/bank = get_step(src, text2num(direction))
		if(!bank || !(text2num(direction) in bank.bank_edge_dirs))
			LAZYREMOVE(bank_edges, direction)
			continue
		edges += bank_edges[direction]
	if(!length(edges))
		return
	var/obj/effect/overlay/water/holder = water_top_overlay || water_overlay
	holder.add_overlay(edges)

/turf/open/water/proc/sync_water_tier()
	var/tier = LIQUID_TIER_FOR(liquid_cell.reported_depth)
	if(tier == drawn_tier)
		return FALSE
	var/sheet_changed = !tier != !drawn_tier
	drawn_tier = tier
	if(water_overlay)
		water_overlay.alpha = tier ? 255 : 0
	if(water_top_overlay)
		water_top_overlay.alpha = tier ? 255 : 0
	update_icon()
	if(sheet_changed)
		QUEUE_SMOOTH_NEIGHBORS(src)
	return TRUE

/datum/controller/subsystem/liquid
	var/list/breaches = list()

/turf/proc/holds_lake()
	return liquid_cell?.basin_level || is_liquid_bed()

/turf/open/floor/rogue/frozen_water/holds_lake()
	return TRUE

/turf/proc/set_floor_breach(open)
	if(open)
		if(SSliquid.breaches[src] || !holds_lake())
			return
		SSliquid.breaches[src] = TRUE
	else
		if(!SSliquid.breaches[src])
			return
		SSliquid.breaches -= src
	liquid_terrain_changed(src)
