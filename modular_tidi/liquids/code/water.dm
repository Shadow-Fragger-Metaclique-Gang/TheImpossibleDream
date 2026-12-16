/datum/controller/subsystem/liquid
	var/list/wet_ground = list()
	var/next_wetness = 0

/datum/controller/subsystem/liquid/proc/dry_ground()
	next_wetness = world.time + LIQUID_WETNESS_INTERVAL
	var/list/dried
	for(var/turf/open/T as anything in wet_ground)
		if(!istype(T) || T.dry_out())
			LAZYADD(dried, T)
	for(var/turf/T as anything in dried)
		wet_ground -= T

/turf/open/proc/dry_out()
	wetness = max(wetness - LIQUID_WETNESS_DRY_STEP, 0)
	update_water()
	return wetness <= 0

/turf/proc/swimmable_depth()
	var/depth = LIQUID_DEPTH(src)
	if(!depth)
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
		edges += blended
	var/obj/effect/overlay/water/holder = water_top_overlay || water_overlay
	holder.add_overlay(edges)

/// Returns whether the tier moved, which is the only thing that changes how deep this water reads.
/turf/open/water/proc/sync_water_tier()
	var/tier = LIQUID_TIER_FOR(liquid_cell.depth)
	if(tier == drawn_tier)
		return FALSE
	drawn_tier = tier
	update_icon()
	if(water_overlay)
		water_overlay.alpha = tier ? 255 : 0
	if(water_top_overlay)
		water_top_overlay.alpha = tier ? 255 : 0
	return TRUE

/turf/proc/is_basin_rim()
	if(!liquid_cell?.basin_level)
		return FALSE
	for(var/direction in GLOB.cardinals)
		var/turf/neighbor = get_step(src, direction)
		if(neighbor && neighbor.liquid_cell?.basin_level != liquid_cell.basin_level)
			return TRUE
	return FALSE

/turf/proc/release_basin()
	var/level = liquid_cell?.basin_level
	if(!level)
		return
	var/list/queue = list(src)
	var/list/seen = list()
	seen[src] = TRUE
	var/i = 1
	while(i <= length(queue))
		var/turf/T = queue[i++]
		T.clear_liquid_basin()
		for(var/direction in GLOB.cardinals)
			var/turf/neighbor = get_step(T, direction)
			if(neighbor && !seen[neighbor] && neighbor.liquid_cell?.basin_level == level)
				seen[neighbor] = TRUE
				queue += neighbor

/turf/proc/check_rim_breach()
	var/turf/above = GET_TURF_ABOVE(src)
	if(above?.is_basin_rim())
		above.release_basin()
