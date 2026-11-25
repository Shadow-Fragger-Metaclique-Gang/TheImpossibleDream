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

/turf/open/floor/rogue/naturalstone/aquifer
	name = "damp stone floor"
	desc = "Water trickles up steadily from cracks in the rock."

/turf/open/floor/rogue/naturalstone/aquifer/Initialize(mapload)
	. = ..()
	make_liquid_source(LIQUID_AQUIFER_RATE, WATER)

/turf/closed/mineral/rogue/aquifer
	name = "damp rock"
	desc = "Water seeps through veins in this stone."
	turf_type = /turf/open/floor/rogue/naturalstone/aquifer
	baseturfs = /turf/open/floor/rogue/naturalstone/aquifer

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

/turf/open/floor/rogue/water_bed/Initialize(mapload)
	. = ..()
	set_liquid(WATER, MAX_FLUID_VOLUME)
	make_liquid_source(LIQUID_BED_SOURCE_RATE, WATER)
	if(flows)
		set_liquid_flow(dir)

/turf/open/floor/rogue/water_bed/setDir(newdir)
	. = ..()
	if(flows)
		set_liquid_flow(dir)

/turf/open/floor/rogue/water_bed/river
	name = "river bottom"
	desc = "The rocky bed of a flowing river."
	flows = TRUE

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
	var/flow = dir
	var/turf/below = GET_TURF_BELOW(src)
	if(!below || !impossible_rust_load())
		var/turf/surface = ChangeTurf(surface_type, null, CHANGETURF_IGNORE_AIR)
		surface?.setDir(flow)
		return
	var/turf/bed = below.ChangeTurf(bed_type, null, CHANGETURF_IGNORE_AIR)
	bed?.setDir(flow)
	ChangeTurf(/turf/open/transparent/openspace, null, CHANGETURF_IGNORE_AIR)

/turf/proc/current_dir()
	var/turf/bed = isopenspace(src) ? GET_TURF_BELOW(src) : src
	if(!bed?.liquid_cell?.flow_dir || istype(bed, /turf/open/water) || LIQUID_DEPTH(bed) < SUBMERSION_FLUID_THRESHOLD)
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
		if(direction && !T.holds_up_swimmers())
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
