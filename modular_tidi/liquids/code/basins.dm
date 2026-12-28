/turf
	var/liquid_art = FALSE

/turf/open/water
	liquid_art = TRUE

/turf/open/lava
	liquid_art = TRUE
	var/basin_liquid = /datum/liquid/lava

/turf/open/lava/acid
	basin_liquid = /datum/liquid/acid

/turf/open/lava/Initialize(mapload)
	. = ..()
	set_liquid_basin(basin_liquid, LIQUID_TIER_2_DEPTH)
	var/datum/liquid/fluid = GLOB.liquid_types[basin_liquid]
	if(fluid.radiates_heat)
		radiate(GLOB.lava_radiance, 1)

/turf/open/lava/Destroy()
	var/datum/liquid/fluid = GLOB.liquid_types[basin_liquid]
	if(fluid.radiates_heat)
		radiate(GLOB.lava_radiance, -1)
	return ..()

/datum/controller/subsystem/liquid/proc/wake_art_basins(turf/T, datum/liquid_cell/cell, sum)
	if(cell.basin_level)
		if(T.liquid_art && sum > cell.basin_level)
			reactive_turfs[T] = TRUE
		return
	for(var/direction in GLOB.cardinals)
		var/turf/neighbor = get_step(T, direction)
		var/datum/liquid_cell/other = neighbor?.liquid_cell
		if(other?.basin_type == /datum/liquid/lava && neighbor.liquid_art && sum >= other.basin_level)
			reactive_turfs[neighbor] = TRUE

/datum/liquid/spring_water
	name = "Spring Water"
	color = "#9fd3c7"
	fluid_flags = FLUID_CONDUCTIVE

/obj/structure/hotspring/Initialize(mapload)
	. = ..()
	if(edge)
		return
	var/turf/T = get_turf(src)
	T.liquid_art = TRUE
	T.set_liquid_basin(/datum/liquid/spring_water, LIQUID_TIER_2_DEPTH)

/obj/structure/hotspring/Destroy()
	var/turf/T = edge ? null : get_turf(src)
	. = ..()
	if(T)
		T.liquid_art = initial(T.liquid_art)
		T.clear_liquid_basin()
