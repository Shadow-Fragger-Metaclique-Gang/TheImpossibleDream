/datum/controller/subsystem/liquid
	var/list/wet_ground = list()
	var/next_wetness = 0
	var/drying_cursor = 0

/datum/controller/subsystem/liquid/proc/dry_ground()
	if(drying_cursor <= 0)
		drying_cursor = length(wet_ground)
	drying_cursor = min(drying_cursor, length(wet_ground))
	while(drying_cursor > 0)
		var/turf/open/T = wet_ground[drying_cursor]
		if(!istype(T) || T.dry_out())
			wet_ground.Cut(drying_cursor, drying_cursor + 1)
		drying_cursor--
		if(MC_TICK_CHECK)
			return
	next_wetness = world.time + LIQUID_WETNESS_INTERVAL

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

/turf/open/water/proc/copy_edges_to_overlays()
	water_overlay?.cut_overlays(TRUE)
	water_top_overlay?.cut_overlays(TRUE)
	if(!water_overlay || !length(neighborlay_list))
		return
	var/list/edges = list()
	for(var/image/edge as anything in neighborlay_list)
		var/image/blended = image(water_overlay.icon, edge.icon_state)
		blended.alpha = LIQUID_TRIM_ALPHA
		blended.layer = LIQUID_TRIM_LAYER
		blended.appearance_flags = RESET_COLOR
		edges += blended
	var/obj/effect/overlay/water/holder = water_top_overlay || water_overlay
	holder.add_overlay(edges)

/turf/open/water/proc/sync_water_tier()
	var/tier = LIQUID_TIER_FOR(liquid_cell.reported_depth)
	if(tier == drawn_tier)
		return FALSE
	var/sheet_changed = !tier != !drawn_tier
	drawn_tier = tier
	update_icon()
	if(water_overlay)
		water_overlay.alpha = tier ? 255 : 0
	if(water_top_overlay)
		water_top_overlay.alpha = tier ? 255 : 0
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
