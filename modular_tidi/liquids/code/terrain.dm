/turf/proc/liquid_terrain()
	var/code = 0
	if(density)
		code |= LIQUID_TERRAIN_BLOCKS
	if(isopenspace(src))
		code |= LIQUID_TERRAIN_OPENSPACE
	if(SSliquid.breaches[src] && (liquid_cell?.basin_level || is_liquid_bed()))
		code |= LIQUID_TERRAIN_BREACHED
	for(var/obj/O in contents)
		if(!O.density)
			continue
		if(istype(O, /obj/structure/roguewindow))
			var/obj/structure/roguewindow/W = O
			if(W.climbable)
				continue
			code |= LIQUID_TERRAIN_BLOCKS
		else if(istype(O, /obj/structure/mineral_door))
			code |= LIQUID_TERRAIN_BLOCKS
		else if((O.flags_1 & ON_BORDER_1) || istype(O, /obj/structure/fluff/railing))
			if(!ISDIAGONALDIR(O.dir))
				code |= O.dir
	return code

/proc/liquid_terrain_changed(turf/T)
	if(!SSliquid.live || !isturf(T))
		return
	var/code = T.liquid_terrain()
	liquid_edit(LIQUID_OP_SET_TERRAIN, T, code)
	fire_queue(FIRE_OP_SET_TERRAIN, T, code)

/turf/ChangeTurf(path, list/new_baseturfs, flags)
	var/datum/liquid_cell/carried = liquid_cell
	var/obj/effect/liquid/old_overlay = liquid_overlay
	var/was_dense = density
	var/was_aquifer = istype(src, /turf/closed/mineral/rogue/aquifer)
	var/heat = radiant_heat
	. = ..()
	var/turf/changed = .
	if(!changed)
		return
	changed.radiant_heat = heat
	if(old_overlay && changed.liquid_overlay != old_overlay)
		qdel(old_overlay)
	if(carried && changed.liquid_cell != carried)
		changed.adopt_liquid_cell(carried)
	liquid_terrain_changed(changed)
	if(changed.outdoor_effect && !changed.outdoor_effect.rain_listed)
		changed.list_for_rain()
	if(was_dense != changed.density)
		var/turf/above = GET_TURF_ABOVE(changed)
		above?.set_floor_breach(!changed.density)
	if(was_dense != changed.density)
		changed.update_seep()
	if(was_aquifer || istype(changed, /turf/closed/mineral/rogue/aquifer))
		changed.update_seep_around()
	changed.refresh_submersion()
	changed.refresh_liquid_surface()
	SSliquid.update_glow(changed)
	var/turf/bed = GET_TURF_BELOW(changed)
	if(bed)
		SSliquid.update_glow(bed)
		if(isopenspace(changed))
			bed.refresh_liquid_surface()

/turf/proc/adopt_liquid_cell(datum/liquid_cell/carried)
	var/datum/liquid_cell/cell = get_liquid_cell()
	cell.reported_depth = carried.reported_depth
	cell.band = carried.band
	cell.band_mat = carried.band_mat
	cell.band_rgb = carried.band_rgb
	cell.band_color = carried.band_color
	cell.seep_ticks = carried.seep_ticks
	if(carried.source_rate && !cell.source_rate)
		SSliquid.sources -= src
		liquid_edit(LIQUID_OP_CLEAR_SOURCE, src)
	if(carried.sink_rate && !cell.sink_rate)
		SSliquid.sinks -= src
		liquid_edit(LIQUID_OP_CLEAR_SINK, src)
	if(carried.flow_dir && !cell.flow_dir)
		liquid_edit(LIQUID_OP_SET_FLOW_DIR, src, 0)
	if(carried.basin_level && !cell.basin_level)
		liquid_edit(LIQUID_OP_SET_BASIN, src, 0, 0)
		liquid_edit(LIQUID_OP_CLEAR, src)
		cell.reported_depth = 0
		if(DEPTH_REACHES(carried.reported_depth, MIN_FLUID_VOLUME))
			SSliquid.wet_count--
	else if(carried.basin_type && cell.basin_type && carried.basin_type != cell.basin_type)
		liquid_edit(LIQUID_OP_CLEAR, src)
	cell.puddle_index ||= carried.puddle_index
	if(!DEPTH_REACHES(cell.reported_depth, MIN_FLUID_VOLUME))
		SSliquid.remove_puddle(cell)
		return
	if(liquid_art)
		SSliquid.remove_puddle(cell)
	else
		SSliquid.add_puddle(src, cell)
	SSliquid.update_cell_image(src)

/obj/structure/Initialize(mapload)
	. = ..()
	if(density)
		liquid_terrain_changed(loc)
	if(!mapload && isturf(loc))
		var/turf/T = loc
		T.refresh_submersion()

/obj/structure/Destroy()
	var/turf/old_turf = isturf(loc) ? loc : null
	. = ..()
	if(density)
		liquid_terrain_changed(old_turf)
	old_turf?.refresh_submersion()

/obj/structure/Moved(atom/OldLoc, Dir)
	. = ..()
	if(obj_flags & BLOCK_Z_OUT_DOWN)
		var/turf/old_turf = OldLoc
		if(isturf(old_turf))
			old_turf.refresh_submersion()
		var/turf/new_turf = loc
		if(isturf(new_turf))
			new_turf.refresh_submersion()
	if(density)
		liquid_terrain_changed(OldLoc)
		liquid_terrain_changed(loc)

/obj/structure/set_climbable(new_climbable)
	. = ..()
	if(istype(src, /obj/structure/roguewindow))
		liquid_terrain_changed(loc)

/obj/structure/mineral_door/Open(silent = FALSE)
	. = ..()
	liquid_terrain_changed(loc)

/obj/structure/mineral_door/Close(silent = FALSE, autobump = FALSE)
	. = ..()
	liquid_terrain_changed(loc)

/obj/structure/mineral_door/obj_break(damage_flag, mapload)
	. = ..()
	liquid_terrain_changed(loc)
