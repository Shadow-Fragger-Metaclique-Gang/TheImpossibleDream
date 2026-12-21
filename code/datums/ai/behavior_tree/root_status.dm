/datum/behavior_tree/node/parallel/root
	var/ai_status
	var/datum/cell_tracker/our_cells
	var/list/datum/cell_tracker/cells_below
	var/can_idle = TRUE
	interesting_dist = AI_DEFAULT_INTERESTING_DIST

/datum/behavior_tree/node/parallel/root/proc/start_brain()
	if(ai_status || QDELETED(pawn))
		return
	if(!continue_processing_when_client && pawn.client)
		set_ai_status(AI_STATUS_OFF)
	else
		set_ai_status(AI_STATUS_ON)

	RegisterSignal(pawn, COMSIG_MOVABLE_Z_CHANGED, PROC_REF(on_changed_z_level))
	if(pawn.client)
		RegisterSignal(pawn, COMSIG_MOB_LOGOUT, PROC_REF(on_sentience_lost))
	else
		RegisterSignal(pawn, COMSIG_MOB_LOGIN, PROC_REF(on_sentience_gained))
	RegisterSignal(pawn, COMSIG_MOB_STATCHANGE, PROC_REF(on_stat_changed))

	our_cells = new(interesting_dist, interesting_dist, 1)
	set_new_cells()

	RegisterSignal(pawn, COMSIG_MOVABLE_MOVED, PROC_REF(update_grid))

/datum/behavior_tree/node/parallel/root/proc/stop_brain()
	if(pawn)
		UnregisterSignal(pawn, list(COMSIG_MOVABLE_Z_CHANGED, COMSIG_MOB_LOGIN, COMSIG_MOB_LOGOUT, COMSIG_MOB_STATCHANGE, COMSIG_MOVABLE_MOVED))
	if(ai_status)
		ai_status = null
	our_cells = null
	cells_below = null
	STOP_PROCESSING(SSai_idle, src)

/datum/behavior_tree/node/parallel/root/proc/set_ai_status(new_ai_status)
	if(pause_sources)
		new_ai_status = AI_STATUS_OFF
	if(ai_status == new_ai_status)
		return FALSE
	ai_status = new_ai_status
	SSai.status_changed(pawn, new_ai_status)
	if(ai_status == AI_STATUS_IDLE && idle_walk_chance)
		START_PROCESSING(SSai_idle, src)
	else
		STOP_PROCESSING(SSai_idle, src)
	return TRUE

/datum/behavior_tree/node/parallel/root/proc/reset_ai_status()
	set_ai_status(get_expected_ai_status())

/datum/behavior_tree/node/parallel/root/proc/get_expected_ai_status()
	if(!continue_processing_when_client && pawn.client)
		return AI_STATUS_OFF
	if(pawn.stat >= UNCONSCIOUS)
		return AI_STATUS_OFF
	var/turf/pawn_turf = get_turf(pawn)
	if(!("[pawn_turf?.z]" in GLOB.weatherproof_z_levels))
		if(SSmapping.level_has_any_trait(pawn_turf?.z, list(ZTRAIT_IGNORE_WEATHER_TRAIT)))
			GLOB.weatherproof_z_levels |= "[pawn_turf?.z]"
	if("[pawn_turf?.z]" in GLOB.weatherproof_z_levels)
		if(!has_clients_on_watched_levels(pawn_turf))
			return AI_STATUS_OFF
	if(should_idle())
		return AI_STATUS_IDLE
	return AI_STATUS_ON

/datum/behavior_tree/node/parallel/root/proc/has_clients_on_watched_levels(turf/level)
	while(level)
		if(length(SSmobs.clients_by_zlevel[level.z]))
			return TRUE
		if(!possessed_tree?.watches_below)
			return FALSE
		level = GET_TURF_BELOW(level)
	return FALSE

/datum/behavior_tree/node/parallel/root/proc/should_idle()
	if(!can_idle || order)
		return FALSE
	var/alert_until = blackboard[AIBLK_AI_ALERT_MODE_UNTIL] || 0
	if(alert_until > world.time)
		return FALSE
	var/list/aggro_table = blackboard?[AIBLK_MOB_AGGRO_TABLE]
	if(length(aggro_table))
		return FALSE
	for(var/datum/spatial_grid_cell/grid as anything in our_cells?.member_cells)
		if(length(grid.client_contents))
			return FALSE
	for(var/datum/cell_tracker/tracker as anything in cells_below)
		for(var/datum/spatial_grid_cell/grid as anything in tracker.member_cells)
			if(length(grid.client_contents))
				return FALSE
	return TRUE

/datum/behavior_tree/node/parallel/root/proc/recalculate_idle()
	if(ai_status == AI_STATUS_OFF)
		return
	if(should_idle())
		set_ai_status(AI_STATUS_IDLE)

/datum/behavior_tree/node/parallel/root/proc/wake_for_combat()
	if(!ai_status || ai_status == AI_STATUS_ON)
		return
	if(pawn.stat >= UNCONSCIOUS)
		return
	if(pawn.client && !continue_processing_when_client)
		return
	blackboard[AIBLK_AI_ALERT_MODE_UNTIL] = world.time + 30 SECONDS
	set_ai_status(AI_STATUS_ON)

/datum/behavior_tree/node/parallel/root/proc/set_new_cells()
	var/turf/our_turf = get_turf(pawn)
	if(isnull(our_turf))
		return
	var/list/left_cells = track_cells(our_cells, our_turf)
	if(possessed_tree?.watches_below)
		left_cells += track_levels_below(our_turf)
	for(var/datum/old_grid as anything in left_cells)
		if(!tracks_cell(old_grid))
			UnregisterSignal(old_grid, list(SPATIAL_GRID_CELL_ENTERED(SPATIAL_GRID_CONTENTS_TYPE_CLIENTS), SPATIAL_GRID_CELL_EXITED(SPATIAL_GRID_CONTENTS_TYPE_CLIENTS)))
	recalculate_idle()

/datum/behavior_tree/node/parallel/root/proc/track_cells(datum/cell_tracker/tracker, turf/center)
	var/list/cell_collections = tracker.recalculate_cells(center)
	for(var/datum/spatial_grid_cell/new_grid as anything in cell_collections[1])
		RegisterSignal(new_grid, SPATIAL_GRID_CELL_ENTERED(SPATIAL_GRID_CONTENTS_TYPE_CLIENTS), PROC_REF(on_client_enter), override = TRUE)
		RegisterSignal(new_grid, SPATIAL_GRID_CELL_EXITED(SPATIAL_GRID_CONTENTS_TYPE_CLIENTS), PROC_REF(on_client_exit), override = TRUE)
	return cell_collections[2]

/datum/behavior_tree/node/parallel/root/proc/track_levels_below(turf/our_turf)
	. = list()
	var/depth = 0
	var/turf/level = GET_TURF_BELOW(our_turf)
	while(level)
		depth++
		if(depth > length(cells_below))
			LAZYADD(cells_below, new /datum/cell_tracker(interesting_dist, interesting_dist, 1))
		. += track_cells(cells_below[depth], level)
		level = GET_TURF_BELOW(level)
	while(length(cells_below) > depth)
		var/datum/cell_tracker/spare = cells_below[length(cells_below)]
		. += spare.member_cells
		cells_below.len--

/datum/behavior_tree/node/parallel/root/proc/tracks_cell(datum/spatial_grid_cell/cell)
	if(cell in our_cells.member_cells)
		return TRUE
	for(var/datum/cell_tracker/tracker as anything in cells_below)
		if(cell in tracker.member_cells)
			return TRUE
	return FALSE

/datum/behavior_tree/node/parallel/root/proc/update_grid(datum/source, datum/spatial_grid_cell/new_cell)
	SIGNAL_HANDLER
	set_new_cells()

/datum/behavior_tree/node/parallel/root/proc/on_client_enter(datum/source, atom/target)
	SIGNAL_HANDLER
	blackboard[AIBLK_AI_ALERT_MODE_UNTIL] = world.time + 30 SECONDS
	if(ai_status == AI_STATUS_IDLE)
		if(pawn.stat >= UNCONSCIOUS)
			return
		set_ai_status(AI_STATUS_ON)
		return
	if(ai_status == AI_STATUS_OFF)
		if(pawn.stat < UNCONSCIOUS && (continue_processing_when_client || !pawn.client))
			reset_ai_status()

/datum/behavior_tree/node/parallel/root/proc/on_client_exit(datum/source, datum/exited)
	SIGNAL_HANDLER
	recalculate_idle()

/datum/behavior_tree/node/parallel/root/proc/on_changed_z_level(atom/source, old_z, new_z, same_z_layer, notify_contents)
	SIGNAL_HANDLER
	if(pawn?.client && !continue_processing_when_client)
		return
	if(new_z)
		reset_ai_status()

/datum/behavior_tree/node/parallel/root/proc/on_stat_changed(mob/living/source, new_stat)
	SIGNAL_HANDLER
	reset_ai_status()

/datum/behavior_tree/node/parallel/root/proc/on_sentience_gained()
	SIGNAL_HANDLER
	UnregisterSignal(pawn, COMSIG_MOB_LOGIN)
	if(!continue_processing_when_client)
		set_ai_status(AI_STATUS_OFF)
	RegisterSignal(pawn, COMSIG_MOB_LOGOUT, PROC_REF(on_sentience_lost))

/datum/behavior_tree/node/parallel/root/proc/on_sentience_lost()
	SIGNAL_HANDLER
	UnregisterSignal(pawn, COMSIG_MOB_LOGOUT)
	reset_ai_status()
	RegisterSignal(pawn, COMSIG_MOB_LOGIN, PROC_REF(on_sentience_gained))
