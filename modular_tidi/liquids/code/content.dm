/turf/open/floor/rogue/volcanic/obsidian
	name = "obsidian"
	desc = "Molten stone quenched in an instant, left behind as a sheet of glassy black obsidian."
	color = "#2a2a33"

/turf/closed/mineral/rogue/obsidian
	name = "obsidian"
	desc = "Molten stone quenched in an instant, left behind as a jagged wall of glassy black obsidian."
	color = "#1c1c22"
	turf_type = /turf/open/floor/rogue/volcanic/obsidian
	baseturfs = /turf/open/floor/rogue/volcanic/obsidian

/turf/open/floor/rogue/pool
	icon = 'icons/turf/roguefloor.dmi'
	var/pool_liquid

/turf/open/floor/rogue/pool/Initialize(mapload)
	. = ..()
	if(pool_liquid)
		set_liquid_basin(pool_liquid, MAX_FLUID_VOLUME)

/turf/open/floor/rogue/pool/lava
	name = "molten pool"
	icon_state = "lava"
	light_outer_range = 4
	light_power = 0.75
	light_color = LIGHT_COLOR_LAVA
	pool_liquid = /datum/liquid/lava

/turf/open/floor/rogue/pool/acid
	name = "acid pool"
	icon_state = "acid"
	light_outer_range = 4
	light_power = 1
	light_color = "#56ff0d"
	pool_liquid = /datum/liquid/acid

/turf/open/floor/rogue/pool/blood
	name = "pool of blood"
	icon_state = "dirtW2"
	pool_liquid = /datum/liquid/blood

/turf/open/floor/rogue/pool/murk
	name = "murky pool"
	icon_state = "dirtW2"
	pool_liquid = /datum/liquid/murk

/turf/open/floor/rogue/water_bed
	name = "lake bottom"
	desc = "The silty bed of deep water."
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "grimshart"
	footstep = FOOTSTEP_WATER
	barefootstep = FOOTSTEP_WATER
	clawfootstep = FOOTSTEP_WATER
	heavyfootstep = FOOTSTEP_WATER
	var/flows = FALSE
	var/bed_liquid = WATER
	var/bed_rate = LIQUID_BED_SOURCE_RATE

/turf/open/floor/rogue/water_bed/Initialize(mapload)
	. = ..()
	set_liquid(bed_liquid, MAX_FLUID_VOLUME)
	make_liquid_source(bed_rate, bed_liquid)
	if(bed_liquid != WATER)
		SSliquid.reactive_turfs -= src
	if(flows)
		set_liquid_flow(dir)

/turf/open/floor/rogue/water_bed/is_liquid_bed()
	return TRUE

/turf/open/floor/rogue/water_bed/setDir(newdir)
	. = ..()
	if(flows)
		set_liquid_flow(dir)

/turf/open/floor/rogue/water_bed/lava
	name = "lava bed"
	desc = "Scorched rock under molten stone."
	light_outer_range = 4
	light_power = 0.75
	light_color = LIGHT_COLOR_LAVA
	bed_liquid = /datum/liquid/lava
	bed_rate = LIQUID_HAZARD_SOURCE_RATE

/turf/open/floor/rogue/water_bed/lava/Initialize(mapload)
	. = ..()
	SSliquid.lava_beds[src] = TRUE

/turf/open/floor/rogue/water_bed/lava/Destroy()
	SSliquid.lava_beds -= src
	return ..()

/turf/open/floor/rogue/water_bed/acid
	name = "acid bed"
	desc = "Pitted rock under a pool of acid."
	light_outer_range = 4
	light_power = 1
	light_color = "#56ff0d"
	bed_liquid = /datum/liquid/acid
	bed_rate = LIQUID_HAZARD_SOURCE_RATE

/turf/open/floor/rogue/water_bed/river
	name = "river bottom"
	desc = "The rocky bed of a flowing river."
	flows = TRUE

/turf/open/floor/rogue/water_bed/river/Initialize(mapload)
	. = ..()
	var/turf/surface = GET_TURF_ABOVE(src)
	var/area/surface_area = surface?.loc
	if(surface_area?.river_ambience)
		SSpoint_ambience.river_fill.tile_added(surface)

/turf/open/floor/rogue/water_bed/river/Destroy()
	var/turf/surface = GET_TURF_ABOVE(src)
	if(surface)
		SSpoint_ambience.river_fill.tile_removed(surface)
	return ..()

/turf/open/carved_water
	name = "carved water"
	icon = 'icons/turf/roguefloor.dmi'
	icon_state = "rockwd"
	var/bed_type = /turf/open/floor/rogue/water_bed
	var/surface_type = /turf/open/water/cleanshallow/deep

/turf/open/carved_water/river
	name = "carved river"
	bed_type = /turf/open/floor/rogue/water_bed/river
	surface_type = /turf/open/water/river/flow/deep

/turf/open/carved_water/Initialize(mapload)
	. = ..()
	return INITIALIZE_HINT_LATELOAD

/turf/open/carved_water/LateInitialize()
	carve_water(bed_type, surface_type, dir)

/turf/proc/carve_water(bed_type, surface_type, flow = SOUTH)
	if(!carve_water_bed(bed_type, flow))
		return flood_surface(surface_type, flow)
	return ChangeTurf(/turf/open/transparent/openspace, null, CHANGETURF_IGNORE_AIR)

/turf/proc/flood_surface(surface_type, flow = SOUTH)
	var/turf/surface = ChangeTurf(surface_type, null, CHANGETURF_IGNORE_AIR)
	surface?.setDir(flow)
	return surface

/turf/proc/carve_water_bed(bed_type, flow = SOUTH)
	var/turf/below = GET_TURF_BELOW(src)
	if(!below || !impossible_rust_load())
		return null
	var/turf/bed = below.ChangeTurf(bed_type, null, CHANGETURF_IGNORE_AIR)
	bed?.setDir(flow)
	return bed

/turf/proc/is_flooded()
	return LIQUID_REACHES(src, LIQUID_TIER_2_DEPTH + 1) || is_liquid_bed()

/turf/proc/current_dir()
	var/turf/bed = isopenspace(src) ? liquid_bed_below() : src
	if(!bed?.liquid_cell?.flow_dir || istype(bed, /turf/open/water) || !LIQUID_REACHES(bed, SUBMERSION_FLUID_THRESHOLD))
		return 0
	return bed.liquid_cell.flow_dir

/datum/controller/subsystem/liquid
	var/list/currents = list()
	var/next_current = 0

/datum/controller/subsystem/liquid/proc/push_currents()
	next_current = world.time + LIQUID_CURRENT_INTERVAL
	var/list/carried
	var/list/still
	for(var/turf/T as anything in currents)
		var/direction = T.current_dir()
		var/pushed = FALSE
		if(direction && !T.platform_atom_count)
			for(var/atom/movable/AM as anything in T)
				if(AM.anchored || iseffect(AM) || AM.throwing)
					continue
				pushed = TRUE
				LAZYSET(carried, AM, direction)
		if(!pushed)
			LAZYADD(still, T)
	for(var/turf/T as anything in still)
		currents -= T
	for(var/atom/movable/AM as anything in carried)
		if(!QDELETED(AM))
			AM.ConveyorMove(carried[AM])
