/turf/closed/mineral/rogue/aquifer
	name = "damp rock"
	desc = "Cold water beads and runs down this stone."
	color = "#a9bac4"
	var/seep_ticks = LIQUID_SEEP_LIGHT_TICKS

/turf/closed/mineral/rogue/aquifer/heavy
	name = "weeping rock"
	desc = "Water strains at every crack in this rock."
	color = "#86a3b5"
	seep_ticks = LIQUID_SEEP_HEAVY_TICKS

/turf/closed/mineral/rogue/aquifer/Initialize(mapload)
	. = ..()
	update_seep_around()

/turf/proc/update_seep_around()
	for(var/direction in GLOB.cardinals)
		var/turf/beside = get_step(src, direction)
		beside?.update_seep()
	var/turf/below = GET_TURF_BELOW(src)
	below?.update_seep()

/turf/proc/seep_ticks_here()
	. = 0
	if(density)
		return
	for(var/direction in GLOB.cardinals)
		var/turf/closed/mineral/rogue/aquifer/rock = get_step(src, direction)
		if(istype(rock) && (!. || rock.seep_ticks < .))
			. = rock.seep_ticks
	var/turf/closed/mineral/rogue/aquifer/above = GET_TURF_ABOVE(src)
	if(istype(above) && (!. || above.seep_ticks < .))
		. = above.seep_ticks

/turf/proc/update_seep()
	var/ticks = seep_ticks_here()
	if(ticks == (liquid_cell ? liquid_cell.seep_ticks : 0))
		return
	get_liquid_cell().seep_ticks = ticks
	liquid_edit(LIQUID_OP_SET_AQUIFER, src, ticks ? GLOB.liquid_mat_ids[WATER] : 0, ticks)
