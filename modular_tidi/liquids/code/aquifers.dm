/turf/closed/mineral/rogue/aquifer
	name = "damp rock"
	desc = "Cold water beads and runs down this stone. Dig beside it or beneath it and it will seep into the gap."
	color = "#a9bac4"
	var/seepage = LIQUID_SEEP_LIGHT

/turf/closed/mineral/rogue/aquifer/heavy
	name = "weeping rock"
	desc = "Water strains at every crack in this stone. Dig beside it or beneath it and it will pour into the gap."
	color = "#86a3b5"
	seepage = LIQUID_SEEP_HEAVY

/turf/closed/mineral/rogue/aquifer/Initialize(mapload)
	. = ..()
	if(mapload || is_exposed())
		SSliquid.seeping[src] = TRUE

/turf/closed/mineral/rogue/aquifer/proc/is_exposed()
	for(var/direction in GLOB.cardinals)
		var/turf/beside = get_step(src, direction)
		if(beside && !beside.density)
			return TRUE
	var/turf/below = GET_TURF_BELOW(src)
	return below && !below.density

/turf/closed/mineral/rogue/aquifer/proc/seep()
	for(var/direction in GLOB.cardinals)
		var/turf/beside = get_step(src, direction)
		beside?.take_seepage(seepage)
	var/turf/below = GET_TURF_BELOW(src)
	below?.take_seepage(seepage)

/turf/proc/take_seepage(amount)
	if(density || liquid_cell?.basin_level || LIQUID_DEPTH(src) >= MAX_FLUID_VOLUME || (liquid_terrain() & LIQUID_TERRAIN_BLOCKS))
		return
	add_liquid(WATER, amount)

/turf/proc/expose_aquifers()
	for(var/direction in GLOB.cardinals)
		var/turf/beside = get_step(src, direction)
		if(istype(beside, /turf/closed/mineral/rogue/aquifer))
			SSliquid.seeping[beside] = TRUE
	var/turf/above = GET_TURF_ABOVE(src)
	if(istype(above, /turf/closed/mineral/rogue/aquifer))
		SSliquid.seeping[above] = TRUE

/datum/controller/subsystem/liquid
	var/list/seeping = list()
	var/next_seep = 0

/datum/controller/subsystem/liquid/proc/seep_aquifers()
	next_seep = world.time + LIQUID_SEEP_INTERVAL
	var/list/sealed
	batching_edits = TRUE
	for(var/turf/closed/mineral/rogue/aquifer/rock as anything in seeping)
		if(!istype(rock) || !rock.is_exposed())
			LAZYADD(sealed, rock)
			continue
		rock.seep()
	batching_edits = FALSE
	for(var/turf/rock as anything in sealed)
		seeping -= rock
	if(length(pending_edits) && !length(pending_mats) && engine_zn >= world.maxz)
		flush_pending_edits("aquifers")
